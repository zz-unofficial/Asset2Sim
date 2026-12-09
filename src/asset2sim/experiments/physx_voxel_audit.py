"""Audit and optionally revise a frozen PhysX-Omni run using independent 3D surfaces."""

from __future__ import annotations

import argparse
import itertools
import json
import re
import shutil
from pathlib import Path

import numpy as np
import trimesh
from PIL import Image
from scipy.ndimage import (
    binary_dilation,
    binary_fill_holes,
    distance_transform_edt,
    generate_binary_structure,
    label,
)
from scipy.spatial import cKDTree

from asset2sim.evaluation.geometry import (
    align_surfaces,
    load_mesh,
    normalized_mesh,
    transform_points,
)
from asset2sim.evaluation.physx_omni.audit import raw_parts
from asset2sim.experiments.physx_omni import check_stage
from asset2sim.experiments.physx_validation import validate_rle

GRID = 64
DISTANCE = 0.05
AGREEMENT = 0.70
RECALL = 0.65
UNSUPPORTED = 0.60
OVERLAP = 0.85
DEPTH_RATIO = 1.8
IMPROVEMENT = 0.05


def encode_part(indices: np.ndarray) -> tuple[np.ndarray, str]:
    """Return official x-fastest RLE and exactly the coordinate order it decodes."""
    linear = np.unique(indices @ [1, GRID, GRID**2])
    lines, references = [], []
    for z in range(GRID):
        layer = linear[linear // GRID**2 == z] % GRID**2
        if not len(layer):
            continue
        runs = np.split(layer, np.flatnonzero(np.diff(layer) != 1) + 1)
        key = "a" + chr(97 + z // 26) + chr(97 + z % 26)
        lines.append(f"{key}:" + ";".join(f"{run[0]} {len(run)}" for run in runs))
        references.append(f"{z}:layer {key}")
    coords = np.column_stack((linear % GRID, linear // GRID % GRID, linear // GRID**2))
    return coords, "\n".join(lines + references) + "\n"


def _fit(points: np.ndarray, target: np.ndarray) -> np.ndarray:
    return align_surfaces(points, target, 90, 20, 1e-6)[0]


def _score(points: np.ndarray, witness: np.ndarray) -> dict:
    precision = float(np.mean(cKDTree(witness).query(points)[0] < DISTANCE))
    recall = float(np.mean(cKDTree(points).query(witness)[0] < DISTANCE))
    return {
        "precision": precision,
        "recall": recall,
        "fscore": 2 * precision * recall / (precision + recall) if precision + recall else 0.0,
    }


def _same_image(path: Path, source: Path) -> bool:
    with Image.open(path) as image, Image.open(source) as frozen:
        rgba = image.convert("RGBA")
        canvas = Image.new("RGB", rgba.size, (128, 128, 128))
        canvas.paste(rgba, mask=rgba.getchannel("A"))
        return frozen.size == rgba.size and frozen.convert("RGB").tobytes() == canvas.tobytes()


def paired_witness_image(mesh: Path, source: Path, sample: str) -> Path | None:
    """Resolve a witness's original input and verify it against the frozen RGB."""
    for name in ("input.png", "original_input.png"):
        paired = mesh.with_name(name)
        if paired.is_file() and _same_image(paired, source):
            return paired
    # SF3D/SPAR3D save their model-specific crops as input.png. Use the runner's
    # input snapshot to compare the original render feeding those crops.
    snapshot = mesh.parent.parent / "inputs.jsonl"
    if snapshot.is_file() and mesh.parent.name == sample:
        for line in snapshot.read_text().splitlines():
            record = json.loads(line)
            if record["sample_id"] == sample:
                original = Path(record["image"])
                if original.is_file() and _same_image(original, source):
                    return original
    return None


def _consensus(mesh_paths: list[Path], source: Path, sample: str, report: dict) -> list[dict]:
    witnesses = []
    report["witness_input_provenance"] = {}
    for path in dict.fromkeys(p.resolve() for p in mesh_paths):
        paired = paired_witness_image(path, source, sample)
        if paired is None:
            report["excluded_witnesses"][str(path)] = "missing_or_different_input_rgb"
            continue
        report["witness_input_provenance"][str(path)] = str(paired.resolve())
        mesh, _ = normalized_mesh(load_mesh(path), 1.0)
        mesh.merge_vertices(merge_tex=True, merge_norm=True)
        mesh.update_faces(mesh.nondegenerate_faces())
        mesh.update_faces(mesh.unique_faces())
        mesh.remove_unreferenced_vertices()
        cloud, _ = trimesh.sample.sample_surface(mesh, 6000, seed=195)
        oriented, _ = trimesh.bounds.oriented_bounds(mesh)
        bounds = np.quantile(transform_points(cloud, oriented), [0.002, 0.998], axis=0)
        sides = bounds[1] - bounds[0]
        witnesses.append(
            {
                "path": path,
                "mesh": mesh,
                "cloud": cloud,
                "thickness": float(min(sides) / max(sides)),
            }
        )
    pairs = {}
    for i, j in itertools.combinations(range(len(witnesses)), 2):
        a, b = witnesses[i]["cloud"], witnesses[j]["cloud"]
        pairs[i, j] = _score(transform_points(a, _fit(a, b)), b)["fscore"]
    report["witnesses"] = [str(w["path"]) for w in witnesses]
    report["pairwise_fscore_at_5pct"] = {f"{i}:{j}": score for (i, j), score in pairs.items()}
    for size in range(len(witnesses), 1, -1):
        valid = [
            ids
            for ids in itertools.combinations(range(len(witnesses)), size)
            if all(pairs[p] >= AGREEMENT for p in itertools.combinations(ids, 2))
        ]
        if len(valid) != 1:
            continue
        ids = valid[0]
        ranked = sorted(
            ids, key=lambda i: -sum(pairs[tuple(sorted((i, j)))] for j in ids if j != i)
        )
        consensus = [witnesses[i] for i in ranked]
        reference = consensus[0]["cloud"]
        for witness in consensus[1:]:
            transform = _fit(witness["cloud"], reference)
            witness["cloud"] = transform_points(witness["cloud"], transform)
            witness["mesh"].apply_transform(transform)
        thickness = [w["thickness"] for w in consensus]
        all_thickness = [w["thickness"] for w in witnesses]
        report.update(
            effective_witnesses=[str(w["path"]) for w in consensus],
            witness_thickness=thickness,
            all_paired_witness_thickness=all_thickness,
            monocular_depth_uncertainty="high"
            if max(all_thickness) > DEPTH_RATIO * min(all_thickness)
            else "low",
        )
        return consensus
    return []


def _top_cap(part: np.ndarray) -> np.ndarray:
    grid = np.zeros((GRID,) * 3, dtype=bool)
    grid[tuple(part.T)] = True
    highest = int(part[:, 2].max())
    remove = np.zeros(len(part), dtype=bool)
    for layers in (1, 2):
        floor = highest - layers
        if floor < 2:
            continue
        cross = generate_binary_structure(2, 1)
        rim_slice = grid[:, :, floor]
        interior = binary_fill_holes(rim_slice, structure=cross) & ~rim_slice
        if not interior.any():
            continue
        rim = binary_dilation(interior, structure=cross) & ~interior
        # A grid-sampled curved wall may have a narrow seam or shift at the
        # lip. Require sustained empty interior with nearby wall support.
        if any(
            grid[:, :, z][interior].mean() > 0.05
            or binary_dilation(grid[:, :, z], structure=cross, iterations=2)[rim].mean() < 0.95
            for z in (floor - 2, floor - 1)
        ):
            continue
        candidate = (part[:, 2] > floor) & interior[part[:, 0], part[:, 1]]
        if np.count_nonzero(candidate) >= 9:
            remove |= candidate
    return remove


def _recess(mesh: trimesh.Trimesh, points: np.ndarray, up: np.ndarray) -> tuple[np.ndarray, dict]:
    """Require open space above each proposed cap voxel and a recessed surface below."""
    directions = np.broadcast_to(up, points.shape).copy()
    free_above = ~mesh.ray.intersects_any(points - directions / GRID, directions)
    locations, rays, _ = mesh.ray.intersects_location(points, -directions, multiple_hits=False)
    recessed = np.zeros(len(points), dtype=bool)
    recessed[rays] = (points[rays] - locations) @ up > DISTANCE
    supported = free_above & recessed
    return supported, {
        "open_above_fraction": float(free_above.mean()),
        "recess_below_fraction": float(recessed.mean()),
        "joint_fraction": float(supported.mean()),
    }


def _save_cap_slices(part: np.ndarray, path: Path) -> None:
    cap = _top_cap(part)
    if not cap.any():
        return
    top = int(part[cap, 2].max())
    panel = np.full((GRID, 4 * GRID, 3), 245, dtype=np.uint8)
    for i, z in enumerate(range(top - 3, top + 1)):
        layer = part[part[:, 2] == z]
        panel[layer[:, 1], i * GRID + layer[:, 0]] = [45, 64, 79]
        candidate = part[cap & (part[:, 2] == z)]
        panel[candidate[:, 1], i * GRID + candidate[:, 0]] = [224, 88, 30]
    Image.fromarray(panel).resize((1024, 256), Image.Resampling.NEAREST).save(path)


def _exterior(witness: dict, points: np.ndarray) -> np.ndarray:
    mesh = witness["mesh"]
    if not mesh.is_watertight:
        return np.zeros(len(points), dtype=bool)
    occupancy = mesh.voxelized(1 / GRID).fill()
    ijk = occupancy.points_to_indices(points)
    # Pad so a query even outside the bounding box gets a conservative distance.
    matrix = np.pad(occupancy.matrix, 4)
    ijk = np.clip(ijk + 4, 0, np.asarray(matrix.shape) - 1)
    return distance_transform_edt(~matrix)[tuple(ijk.T)] >= 3


def _unsupported_extension(part: np.ndarray, outside: np.ndarray) -> np.ndarray:
    """Allow bounded exterior carving only if the supported part stays connected."""
    if not 0 < outside.mean() <= 0.15:
        return np.zeros(len(part), dtype=bool)
    grid = np.zeros((GRID,) * 3, dtype=bool)
    grid[tuple(part.T)] = True
    if label(grid)[1] == 1:
        grid[tuple(part[outside].T)] = False
        if label(grid)[1] == 1:
            return outside
    return np.zeros(len(part), dtype=bool)


def _voxel_probe(occupied: np.ndarray, xy: np.ndarray, radius: float) -> float | None:
    """Return first center height for a descending sphere and unit voxel cubes."""
    closest_xy = np.maximum(np.abs(occupied[:, :2] - xy) - 0.5, 0)
    height_squared = radius**2 - np.square(closest_xy).sum(axis=1)
    hits = height_squared >= 0
    if not hits.any():
        return None
    return float(np.max(occupied[hits, 2] + 0.5 + np.sqrt(height_squared[hits])))


def _cap_probe(
    parts: list[np.ndarray], index: int, candidate: np.ndarray, supported: np.ndarray, extent: float
) -> dict:
    """Probe CPU-only cap counterfactuals in the native grid without modifying the run."""
    xy = np.median(parts[index][candidate, :2], axis=0)
    # Contact evaluator uses a 15 mm radius and a 0.20 m object extent.
    radius = extent * 0.015 / 0.20
    cases = {
        "original": np.zeros(len(candidate), bool),
        "joint_core": supported,
        "candidate_cap": candidate,
    }
    return {
        "xy_voxel": xy.tolist(),
        "sphere_radius_voxels": radius,
        "first_contact_center_z_voxel": {
            name: _voxel_probe(
                np.concatenate(
                    [part if i != index else part[~removed] for i, part in enumerate(parts)]
                ),
                xy,
                radius,
            )
            for name, removed in cases.items()
        },
    }


def _cap_only_repair(parts, points, witnesses, report):
    """Fit on geometry outside a suspected cap and require held-out local evidence."""
    candidates = [(i, _top_cap(part)) for i, part in enumerate(parts)]
    candidates = [(i, cap) for i, cap in candidates if cap.any()]
    if len(candidates) != 1:
        return None
    index, cap = candidates[0]
    if cap.mean() > 0.15:
        return None
    original = np.unique(np.concatenate(points), axis=0)
    unchanged = np.unique(
        np.concatenate([cloud[~cap] if i == index else cloud for i, cloud in enumerate(points)]),
        axis=0,
    )
    support = np.ones(cap.sum(), dtype=bool)
    fits = []
    transforms = []
    for i, source in enumerate(witnesses):
        transform = _fit(unchanged, source["cloud"])
        transforms.append(transform)
        cap_centers = transform_points(points[index][cap], transform)
        checks = {}
        for j, witness in enumerate(witnesses):
            if j != i:
                mask, stats = _recess(witness["mesh"], cap_centers, transform[:3, 2])
                support &= mask
                checks[j] = stats
        fits.append({"fit_witness": i, "held_out": checks})
    diagnostic = {"part_id": index, "fits": fits, "joint_fraction": float(support.mean())}
    report["cap_excluded_alignment"] = diagnostic
    if support.mean() < 0.95:
        return None
    removed = cap.copy()
    removed[cap] = support
    retained = {i: part[~removed] if i == index else part for i, part in enumerate(parts)}
    edited = np.unique(
        np.concatenate(
            [cloud[~removed] if i == index else cloud for i, cloud in enumerate(points)]
        ),
        axis=0,
    )
    for i, (transform, fit) in enumerate(zip(transforms, fits, strict=True)):
        before, after = (transform_points(cloud, transform) for cloud in (original, edited))
        for j, witness in enumerate(witnesses):
            if j != i:
                fit["held_out"][j].update(
                    before=_score(before, witness["cloud"]), after=_score(after, witness["cloud"])
                )
    if not all(
        record["after"]["recall"] >= record["before"]["recall"] - 0.01
        and record["after"]["fscore"] > record["before"]["fscore"]
        for fit in fits
        for record in fit["held_out"].values()
    ):
        return None
    extent = float(np.ptp(np.concatenate(parts), axis=0).max())
    probe = _cap_probe(parts, index, cap, removed, extent)
    diagnostic["probe"] = probe
    contact = probe["first_contact_center_z_voxel"]
    if (
        contact["original"] is None
        or contact["joint_core"] is None
        or contact["original"] - contact["joint_core"] < probe["sphere_radius_voxels"]
    ):
        return None
    diagnostic["removed_voxels"] = int(removed.sum())
    return retained


def _decision(parts: list[np.ndarray], witnesses: list[dict], report: dict):
    clouds = [w["cloud"] for w in witnesses]
    merged = np.concatenate(parts)
    center = (merged.min(axis=0) + merged.max(axis=0)) / 2
    extent = float(np.ptp(merged, axis=0).max())
    if extent == 0:
        return "ABSTAIN", {}, "degenerate_prediction"
    points = [(part - center) / extent for part in parts]
    union = np.unique(np.concatenate(points), axis=0)
    anchor_id = max(range(len(points)), key=lambda i: len(points[i]))
    anchor = points[anchor_id]
    transforms = [_fit(fit, clouds[0]) for fit in (union, anchor)]
    scores = [
        [_score(transform_points(union, transform), cloud) for cloud in clouds]
        for transform in transforms
    ]
    selected = max(range(2), key=lambda i: np.mean([s["fscore"] for s in scores[i]]))
    transform = transforms[selected]
    indices_to_unit = np.eye(4)
    indices_to_unit[:3, :3] /= extent
    indices_to_unit[:3, 3] = -center / extent
    report.update(
        alignment=["whole", "anchor"][selected],
        voxel_center_indices_to_witness_transform=(transform @ indices_to_unit).tolist(),
        alignment_scores=scores,
        scores_before=scores[selected],
    )
    aligned = [transform_points(part, transform) for part in points]
    all_points = np.concatenate(aligned)
    exterior = np.logical_and.reduce([_exterior(w, all_points) for w in witnesses])
    split = np.split(exterior, np.cumsum([len(part) for part in parts])[:-1])
    trees = [cKDTree(cloud) for cloud in clouds]
    occupied = [set(map(tuple, part)) for part in parts]
    proposed, remaining, parts_only, geometry_only = {}, {}, {}, {}
    for i, (part, part_points, outside) in enumerate(zip(parts, aligned, split, strict=True)):
        others = set().union(*(value for j, value in enumerate(occupied) if j != i))
        overlap = len(occupied[i] & others) / len(occupied[i])
        unsupported = [float(np.mean(tree.query(part_points)[0] > DISTANCE)) for tree in trees]
        exclusive = np.array([tuple(voxel) not in occupied[anchor_id] for voxel in part])
        redundant = (
            i != anchor_id
            and (len(occupied[i] & occupied[anchor_id]) / len(occupied[i]) > OVERLAP)
            and outside[exclusive].all()
        )
        drop = i != anchor_id and (
            (min(unsupported) > UNSUPPORTED and outside.mean() > UNSUPPORTED) or redundant
        )
        cap = _top_cap(part)
        cap_count = int(cap.sum())
        cap_evidence = {}
        cap_probe = None
        if cap.any():
            joint = np.ones(cap_count, dtype=bool)
            for name, fit in zip(("whole", "anchor"), transforms, strict=True):
                cap_points = transform_points(points[i][cap], fit)
                checks = [_recess(w["mesh"], cap_points, fit[:3, 2]) for w in witnesses]
                combined = np.logical_and.reduce([mask for mask, _ in checks])
                cap_evidence[name] = {
                    "witnesses": [record for _, record in checks],
                    "joint_fraction": float(combined.mean()),
                }
                joint &= combined
                if fit is transform:
                    evidence = combined
            supported = cap.copy()
            supported[cap] = joint
            cap_probe = _cap_probe(parts, i, cap, supported, extent)
            cap_probe["supported_by_both_fits"] = int(joint.sum())
            cap[cap] = evidence if evidence.mean() >= 0.95 else False
        extension = (
            _unsupported_extension(part, outside) if not cap.any() else np.zeros(len(part), bool)
        )
        removed = cap | extension
        proposed[i] = {
            "overlap": overlap,
            "unsupported_by_witness": unsupported,
            "outside_all_witness_solids": float(outside.mean()),
            "drop_candidate": bool(drop),
            "cap_candidate_voxels": cap_count,
            "cap_ray_evidence": cap_evidence,
            "cap_probe_counterfactual": cap_probe,
            "cap_voxels": int(cap.sum()),
            "extension_voxels": int(extension.sum()),
            "redundant_with_retained_anchor": bool(redundant),
        }
        if not drop and not removed.all():
            remaining[i] = part[~removed]
        if not drop:
            parts_only[i] = part
        geometry_only[i] = part[~removed] if not drop and not removed.all() else part
    report["part_decisions"] = proposed
    before = scores[selected]
    total = len(merged)
    local_comparisons = {}
    accepted = []
    after = []
    for name, candidate in (
        ("parts_only", parts_only),
        ("geometry_only", geometry_only),
        ("combined", remaining),
    ):
        removed_voxels = total - sum(map(len, candidate.values()))
        if not removed_voxels or not candidate:
            local_comparisons[name] = {"status": "no_candidate"}
            continue
        residual = (np.unique(np.concatenate(list(candidate.values())), axis=0) - center) / extent
        residual = transform_points(residual, transform)
        trial = [_score(residual, cloud) for cloud in clouds]
        passed = all(
            new["recall"] >= RECALL
            and new["recall"] >= old["recall"] - 0.01
            and new["fscore"] >= old["fscore"]
            for new, old in zip(trial, before, strict=True)
        )
        local_comparisons[name] = {
            "status": "eligible" if passed else "rejected_surface_coverage",
            "removed_part_ids": sorted(set(range(len(parts))) - candidate.keys()),
            "removed_voxels": removed_voxels,
            "surface_scores": trial,
        }
        if name == "combined":
            after = trial
        if passed:
            minimum_gain = min(
                new["fscore"] - old["fscore"] for new, old in zip(trial, before, strict=True)
            )
            accepted.append((minimum_gain, -removed_voxels, name, candidate))
    report["scores_after_local_candidate"] = after
    report["local_candidate_comparison"] = local_comparisons
    if accepted:
        _, _, name, candidate = max(accepted, key=lambda item: item[:2])
        report["selected_local_candidate"] = name
        return "REPAIR_PART_VOXELS", candidate, "local_evidence_and_surface_coverage"
    cap_only = _cap_only_repair(parts, points, witnesses, report)
    if cap_only is not None:
        report["selected_local_candidate"] = "cap_excluded_alignment"
        return "REPAIR_PART_VOXELS", cap_only, "cap_excluded_fit_with_held_out_recess_evidence"
    if (
        not any(c["status"] != "no_candidate" for c in local_comparisons.values())
        and all(s["recall"] >= RECALL for s in before)
        and all(
            max(p["unsupported_by_witness"]) <= UNSUPPORTED and p["overlap"] <= OVERLAP
            for p in proposed.values()
        )
    ):
        return "PASS_PRESERVE", {}, "prediction_supported"
    if report["monocular_depth_uncertainty"] == "high":
        return "ABSTAIN", {}, "replacement_thickness_ambiguous"
    if min(s["recall"] for s in (after or before)) >= RECALL:
        return "ABSTAIN", {}, "local_edit_lacks_consistent_support"
    if any(
        i != anchor_id
        and not p["drop_candidate"]
        and min(p["unsupported_by_witness"]) <= UNSUPPORTED
        for i, p in proposed.items()
    ):
        return "ABSTAIN", {}, "single_body_would_discard_a_supported_part"

    # Test each witness's quantized replacement against witnesses excluded from its construction.
    candidates = []
    for i, witness in enumerate(witnesses):
        mesh = witness["mesh"].copy().apply_transform(np.linalg.inv(transform))
        mesh, _ = normalized_mesh(mesh, 60 / GRID)
        surface = mesh.voxelized(1 / GRID).points
        indices = np.unique(np.floor((surface + 0.5) * GRID).astype(int), axis=0)
        if not len(indices) or (indices < 0).any() or (indices >= GRID).any():
            return "ABSTAIN", {}, "replacement_out_of_grid"
        quantized = (indices + 0.5) / GRID - 0.5
        quantized /= 60 / GRID
        # Register the candidate once to its construction witness, then score in the shared frame.
        fitted = transform_points(quantized, _fit(quantized, witness["cloud"]))
        held_out = {j: _score(fitted, cloud) for j, cloud in enumerate(clouds) if j != i}
        candidates.append((indices, held_out))
    report["replacement_held_out"] = [scores for _, scores in candidates]
    if all(
        score["recall"] >= RECALL and score["fscore"] >= before[j]["fscore"] + IMPROVEMENT
        for _, held_out in candidates
        for j, score in held_out.items()
    ):
        return (
            "REPLACE_SINGLE_BODY",
            {0: candidates[0][0]},
            "held_out_witnesses_support_replacement",
        )
    return "ABSTAIN", {}, "replacement_lacks_held_out_support"


def _rewrite(text: str, mapping: dict[int, int]) -> str:
    lines = []
    group_id = 0
    for line in text.splitlines():
        part = re.match(r"^\s*l_(\d+)\s*:", line)
        if part and int(part[1]) not in mapping:
            continue
        if line.strip().startswith("group_"):
            line = re.sub(
                r"\[([^\]]*)\]",
                lambda m: (
                    "["
                    + ", ".join(
                        f"'l_{mapping[i]}'"
                        for i in map(int, re.findall(r"l_(\d+)", m[1]))
                        if i in mapping
                    )
                    + "]"
                ),
                line,
                count=1,
            )
            if "[]" in line:
                continue
            line = re.sub(r"^\s*group_\d+", f"group_{group_id}", line, count=1)
            group_id += 1
        elif part:
            line = f"l_{mapping[int(part[1])]}:" + line[part.end() :]
        lines.append(line)
    return "\n".join(lines) + "\n"


def audit_run(
    source: Path, output: Path, sample: str, witnesses: list[Path], category: str, upstream: Path
) -> dict:
    """Write decoder-ready reuse files and a report to a new run's sample directory."""
    if Path(sample).name != sample or sample in {"", ".", ".."}:
        raise ValueError("Expected one safe sample directory name")
    src = source / sample / "ours_demo/asset"
    check_stage("infer", src)
    validate_rle(src, upstream)
    raw = (src / "basic_info.txt").read_text()
    input_path = source / sample / "inputs/asset.png"
    if not _same_image(input_path, src / "cond_img.png"):
        raise ValueError("Frozen runner input differs from cond_img.png")
    part_paths = sorted(src.glob("ind_*.npy"), key=lambda p: int(p.stem[4:]))
    parts = [np.load(path, allow_pickle=False).astype(int) for path in part_paths]
    output.mkdir(parents=True)
    workspace = output / sample
    target = workspace / "ours_demo/asset"
    target.mkdir(parents=True)
    (workspace / "inputs").mkdir()
    shutil.copy2(input_path, workspace / "inputs/asset.png")
    report = {
        "sample_id": sample,
        "source": str(src.resolve()),
        "category": category,
        "excluded_witnesses": {},
        "rle_rewritten_by_plugin": False,
        "output_valid": False,
        "thresholds": {
            "distance": DISTANCE,
            "agreement": AGREEMENT,
            "recall": RECALL,
            "unsupported": UNSUPPORTED,
            "overlap": OVERLAP,
            "depth_ratio": DEPTH_RATIO,
            "replacement_fscore_gain": IMPROVEMENT,
        },
    }
    try:
        consensus = _consensus(witnesses, src / "cond_img.png", sample, report) if witnesses else []
        groups = re.findall(
            r"^\s*group_\d+\s*:\s*\[([^\]]*)\].*?Type:\s*([A-Z]+)", raw, re.MULTILINE
        )
        flags = {kind for _, kind in groups}
        report["alerts"] = []
        report["cap_candidates_before_witness"] = [int(_top_cap(part).sum()) for part in parts]
        for i, part in enumerate(parts):
            _save_cap_slices(part, workspace / f"cap_candidate_part_{i}.png")
        if category == "deformable":
            descriptions = raw_parts(src / "basic_info.txt")
            fixed = {
                int(part)
                for ids, kind in groups
                if kind == "E"
                for part in re.findall(r"l_(\d+)", ids)
            }
            fabric = sorted(
                part
                for part in fixed
                if re.search(
                    r"fabric|cloth|cotton|textile",
                    descriptions.get(part, {}).get("material", ""),
                    re.IGNORECASE,
                )
            )
            if fabric:
                report["alerts"].append("fabric_in_fixed_groups_review_membership")
                report["fixed_fabric_parts"] = fabric
        if category == "articulated" and not flags & {"A", "B", "C", "D", "CB"}:
            report["alerts"].append("articulated_asset_has_no_moving_group")
        if category != "rigid" or flags != {"E"}:
            state, edited, reason = "ABSTAIN", {}, "static_audit_only"
        elif not consensus:
            state, edited, reason = "ABSTAIN", {}, "insufficient_witness_agreement"
        else:
            state, edited, reason = _decision(parts, consensus, report)
        report.update(state=state, reason=reason, decode_required=bool(edited))
        operation = "none"
        if state == "REPLACE_SINGLE_BODY":
            operation = "single_body"
        elif edited:
            dropped = len(edited) < len(parts)
            carved = any(len(part) < len(parts[i]) for i, part in edited.items())
            operation = (
                "drop_and_carve" if dropped and carved else "drop_parts" if dropped else "carve"
            )
        report["geometry_change"] = {
            "operation": operation,
            "input_part_count": len(parts),
            "output_part_count": len(edited) if edited else len(parts),
            "input_voxel_entries": sum(map(len, parts)),
            "output_voxel_entries": sum(map(len, edited.values()))
            if edited
            else sum(map(len, parts)),
        }
        shutil.copy2(src / "cond_img.png", target)
        if edited:
            mapping = {old: new for new, old in enumerate(edited)}
            if state == "REPLACE_SINGLE_BODY":
                extents = np.ptp(edited[0], axis=0)
                dims = "*".join(
                    map(str, np.maximum(1, np.rint(20 * extents / max(extents))).astype(int))
                )
                raw = (
                    f"Name: Reconstructed Body\nCategory: Rigid\nDimension: {dims}\nParts:\n"
                    "l_0: Body| 1| Unknown| 0.5 g/cm^3| 1.0| 0.30| Reconstructed rigid body.\n"
                    "Group_info:\ngroup_0: ['l_0']; Type: E; Param: N/A\n"
                )
                report.update(
                    original_properties="INVALIDATED",
                    original_dimensions="INVALIDATED",
                    controlled_placeholder={
                        "density_g_cm3": 0.5,
                        "dimensions_cm": dims,
                        "youngs_modulus": 1.0,
                        "poisson_ratio": 0.30,
                        "source_type": "controlled_placeholder",
                    },
                    old_to_new_part={i: None for i in range(len(parts))},
                )
            else:
                raw = _rewrite(raw, mapping)
                report["old_to_new_part"] = {i: mapping.get(i) for i in range(len(parts))}
            (target / "basic_info.txt").write_text(raw)
            arrays = []
            for i, part in enumerate(edited.values()):
                coords, rle = encode_part(part)
                arrays.append(coords)
                np.save(target / f"ind_{i}.npy", coords)
                (target / f"coord_{i}.txt").write_text(rle)
            np.save(target / "allind.npy", np.concatenate(arrays))
            report["rle_rewritten_by_plugin"] = True
        else:
            for path in [
                *part_paths,
                *src.glob("coord_*.txt"),
                src / "allind.npy",
                src / "basic_info.txt",
            ]:
                shutil.copy2(path, target)
        report.update(
            execution_success=True, **check_stage("infer", target), **validate_rle(target, upstream)
        )
        report["output_valid"] = True
    except Exception as error:
        report.update(execution_success=False, error=str(error))
        raise
    finally:
        (workspace / "intervention_report.json").write_text(json.dumps(report, indent=2) + "\n")
    return report


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ("source", "output"):
        parser.add_argument(f"--{name}", required=True, type=Path)
    parser.add_argument("--sample", required=True)
    parser.add_argument("--witness", action="append", type=Path, default=[])
    parser.add_argument("--category", required=True, choices=["rigid", "articulated", "deformable"])
    parser.add_argument("--upstream", type=Path, default=Path("third_party/PhysX-Omni"))
    args = vars(parser.parse_args())
    args["witnesses"] = args.pop("witness")
    audit_run(**args)
