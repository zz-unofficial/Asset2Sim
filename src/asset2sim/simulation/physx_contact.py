"""Compile PhysX-Omni parts and run controlled C0/C2 contact comparisons."""

from __future__ import annotations

import argparse
import csv
import json
import shutil
from pathlib import Path
from xml.etree import ElementTree as ET

import mujoco
import numpy as np
import trimesh
import yaml

from asset2sim.collision.build import build_collision
from asset2sim.evaluation.geometry import align_surfaces, surface_metrics, transform_points
from asset2sim.experiments.physx_voxel_audit import paired_witness_image
from asset2sim.simulation.dynamics import make_dynamic_scene, simulate
from asset2sim.simulation.scene import make_scene

EXTENT_M = 0.20
MASS_KG = 0.10
INERTIA = 2 * MASS_KG * EXTENT_M**2 / 12
FRICTION = [0.5, 0.005, 0.0001]
PROBE_RADIUS = 0.015
STEP_M = 0.0005
TOP_Z_M = 0.13
BOTTOM_Z_M = -0.13


def _load_parts(asset: Path, up: str) -> list[trimesh.Trimesh]:
    if up not in {"Y", "Z"}:
        raise ValueError("Declare either Y or Z as the input's up axis")
    if asset.is_dir():
        folders = sorted(
            (p for p in (asset / "objs").iterdir() if p.name.isdecimal()), key=lambda p: int(p.name)
        )
        paths = [p / f"{p.name}.obj" for p in folders]
        declared = sorted(int(p.stem[4:]) for p in asset.glob("ind_*.npy"))
        if not paths or declared != [int(p.name) for p in folders]:
            raise ValueError("Decoded OBJ parts must match the declared voxel part IDs")
    else:
        paths = [asset]
    meshes = []
    for path in paths:
        mesh = trimesh.load(path, force="mesh", process=False)
        mesh.merge_vertices(merge_tex=True, merge_norm=True)
        mesh.update_faces(mesh.nondegenerate_faces())
        mesh.update_faces(mesh.unique_faces())
        mesh.remove_unreferenced_vertices()
        if not len(mesh.faces) or not np.isfinite(mesh.vertices).all():
            raise ValueError(f"Invalid mesh after cleanup: {path}")
        if up == "Y":
            mesh.apply_transform(trimesh.transformations.rotation_matrix(np.pi / 2, [1, 0, 0]))
        meshes.append(mesh)
    vertices = np.concatenate([m.vertices for m in meshes])
    lower, upper = vertices.min(axis=0), vertices.max(axis=0)
    extent = (upper - lower).max()
    if extent <= 0:
        raise ValueError("Degenerate asset extent")
    for mesh in meshes:
        mesh.apply_translation(-(upper + lower) / 2)
        mesh.apply_scale(EXTENT_M / extent)
    return meshes


def _compile(
    meshes: list, output: Path, condition: str, collision_config: Path
) -> tuple[Path, Path]:
    prepared = output / "prepared"
    prepared.mkdir(parents=True)
    aggregate = output / "colliders"
    aggregate.mkdir()
    visual = prepared / "normalized.glb"
    trimesh.util.concatenate(meshes).export(visual)
    parts = []
    for i, mesh in enumerate(meshes):
        path = prepared / f"part_{i}.obj"
        mesh.export(path)
        part_dir = output / f"part_{i}"
        report = build_collision(
            path, part_dir, condition, collision_config, assume_prepared=True, allow_open=True
        )
        for component in report["components"]:
            name = f"part_{i}_{component['path']}"
            shutil.copy2(part_dir / component["path"], aggregate / name)
            parts.append({**component, "path": name, "part_id": i})
    (aggregate / "colliders.json").write_text(
        json.dumps(
            {
                "status": "completed",
                "condition": condition,
                "component_count": len(parts),
                "components": parts,
                "input": str(visual.resolve()),
                "source_part_count": len(meshes),
            },
            indent=2,
        )
        + "\n"
    )
    return prepared, aggregate


def _scan(heights: np.ndarray, touching) -> dict:
    for height in heights:
        if touching(float(height)):
            return {
                "first_contact_center_z_m": float(height),
                "travel_to_first_contact_m": float(heights[0] - height),
                "censored": False,
            }
    return {
        "first_contact_center_z_m": None,
        "travel_to_first_contact_m": None,
        "censored": True,
        "tested_travel_m": float(heights[0] - heights[-1]),
    }


def _entry_depth(contact: dict, top: float) -> None:
    height = contact["first_contact_center_z_m"]
    contact["mesh_top_z_m"] = top
    contact["max_center_entry_depth_m"] = None if height is None else max(0.0, top - height)


def _probe(
    prepared: Path,
    colliders: Path,
    output: Path,
    config: dict,
    xy: tuple[float, float],
    heights: np.ndarray,
) -> dict:
    config = {
        **config,
        "probe_radius_m": PROBE_RADIUS,
        "friction": FRICTION,
        "body_mass_kg": MASS_KG,
        "body_diagonal_inertia_kg_m2": [INERTIA] * 3,
        "contact_margin_m": 0.0,
        "contact_gap_m": 0.0,
    }
    xml = output / "probe.xml"
    _, _, validation = make_scene(
        colliders, prepared / "normalized.glb", output / "probe_visual.obj", config, xml_path=xml
    )
    tree = ET.parse(xml)
    body = tree.find("./worldbody/body[@name='probe']")
    body.set("pos", f"{xy[0]} {xy[1]} {heights[0]}")
    body.find("joint").set("axis", "0 0 1")
    tree.write(xml, encoding="unicode")
    model = mujoco.MjModel.from_xml_path(str(xml.resolve()))
    data = mujoco.MjData(model)

    def touching(height: float) -> bool:
        data.qpos[0] = height - heights[0]
        mujoco.mj_forward(model, data)
        return any(contact.dist <= 1e-8 for contact in data.contact)

    return {**_scan(heights, touching), "component_validation": validation}


def _source_baseline(asset: Path) -> dict:
    path = asset / "basic.xml"
    if not path.is_file():
        return {"available": False}
    root = ET.parse(path).getroot()
    geoms = [dict(geom.attrib) for geom in root.findall(".//worldbody//geom")]
    return {
        "available": True,
        "path": str(path),
        "mjcf_geom_declarations": geoms,
        "mjcf_defaults": [
            ET.tostring(node, encoding="unicode") for node in root.findall("default")
        ],
        "mjcf_bodies": [dict(node.attrib) for node in root.findall(".//worldbody//body")],
        "mjcf_mesh_assets": [dict(node.attrib) for node in root.findall("./asset/mesh")],
        "condition_interpretation": "controlled_geometry_replica",
    }


def _verify_generation(decoded: Path, frozen: Path) -> None:
    for name in ("basic_info.txt", "allind.npy", "cond_img.png"):
        if (decoded / name).read_bytes() != (frozen / name).read_bytes():
            raise ValueError(f"Decoded asset differs from intervention cache: {name}")


def compare_contact(spec_path: Path, output: Path, samples: list[str] | None = None) -> dict:
    """Run the manifest's B0/B1/B2/Ours on independent freshly compiled scenes."""
    spec = yaml.safe_load(spec_path.read_text())
    if samples:
        missing = set(samples) - spec["samples"].keys()
        if missing:
            raise ValueError(f"Unknown samples: {', '.join(sorted(missing))}")
        spec["samples"] = {key: value for key, value in spec["samples"].items() if key in samples}
    base = spec_path.parent
    output.mkdir(parents=True)
    output = output.resolve()
    root = Path(__file__).resolve().parents[3]
    physics = yaml.safe_load((root / "configs/physics/dynamics.yaml").read_text())
    physics["physics"]["friction"] = FRICTION
    probe_config = yaml.safe_load((root / "configs/physics/debug.yaml").read_text())
    collision_config = (base / spec["collision_config"]).resolve()
    collision_settings = yaml.safe_load(collision_config.read_text())
    # Decoded part surfaces can be open. Use the same explicit preprocessing
    # policy for all C2 conditions so that topology does not select a setting.
    collision_settings["coacd"]["preprocess_mode"] = "on"
    effective_collision_config = output / "collision_config.yaml"
    effective_collision_config.write_text(yaml.safe_dump(collision_settings))
    properties = {
        "mass_kg": MASS_KG,
        "center_of_mass_m": [0.0] * 3,
        "inertia_kg_m2": (np.eye(3) * INERTIA).tolist(),
    }
    heights = np.linspace(TOP_Z_M, BOTTOM_Z_M, round((TOP_Z_M - BOTTOM_Z_M) / STEP_M) + 1)
    result = {
        "source_spec": str(spec_path.resolve()),
        "spec": spec,
        "collision_config": str(effective_collision_config),
        "extent_m": EXTENT_M,
        "properties": properties,
        "friction": FRICTION,
        "probe_radius_m": PROBE_RADIUS,
        "probe_step_m": STEP_M,
        "trials": [],
    }
    for sample_id, item in spec["samples"].items():
        if Path(sample_id).name != sample_id or sample_id in {"", ".", ".."}:
            raise ValueError("Expected a safe sample ID")
        task = item["task"]
        if task not in {"probe", "dynamics"}:
            raise ValueError(f"Unknown contact task: {task}")
        xy = tuple(map(float, item.get("probe_xy_m", [0, 0])))
        if len(xy) != 2 or not np.isfinite(xy).all():
            raise ValueError("probe_xy_m must be one finite XY pair shared across conditions")
        original = (base / item["original"]).resolve()
        out_sample = output / sample_id
        out_sample.mkdir()
        reference, ref_points = None, None
        if item.get("reference"):
            try:
                ref = trimesh.util.concatenate(
                    _load_parts((base / item["reference"]).resolve(), item["reference_up"])
                )
                ref_points = trimesh.sample.sample_surface(ref, 10000, seed=195)[0] / EXTENT_M
                if task == "probe":
                    centers = np.column_stack((np.tile(xy, (len(heights), 1)), heights))
                    _, distances, _ = trimesh.proximity.closest_point(ref, centers)
                    reference = _scan(
                        heights,
                        lambda z, d=distances: d[round((TOP_Z_M - z) / STEP_M)] <= PROBE_RADIUS,
                    )
                    _entry_depth(reference, float(ref.bounds[1, 2]))
            except (ValueError, ImportError, OSError) as error:
                reference = {"error": str(error)}
        audit_path = base / item["intervention_report"] if item.get("intervention_report") else None
        audit = json.loads(audit_path.read_text()) if audit_path and audit_path.is_file() else {}
        for label, key, collision in [
            ("B0", "original", "C0"),
            ("B1", "original", "C2"),
            ("B2", "external", "C2"),
            ("Ours", "corrected", "C2"),
        ]:
            row = {
                "sample_id": sample_id,
                "condition": label,
                "collision": collision,
                "task": task,
                "execution_success": False,
                "output_valid": False,
            }
            result["trials"].append(row)
            if (
                label == "Ours"
                and audit.get("state") == "PASS_PRESERVE"
                and audit.get("output_valid")
            ):
                try:
                    _verify_generation(original, audit_path.parent / "ours_demo/asset")
                except (OSError, ValueError) as error:
                    row.update(status="failed", reason=str(error))
                    continue
                baseline = next(
                    r
                    for r in result["trials"]
                    if r["sample_id"] == sample_id and r["condition"] == "B1"
                )
                row.update(
                    {k: v for k, v in baseline.items() if k != "condition"}, reused_condition="B1"
                )
                continue
            if not item.get(key) or (
                label == "Ours"
                and (
                    audit.get("state") not in {"REPAIR_PART_VOXELS", "REPLACE_SINGLE_BODY"}
                    or not audit.get("output_valid")
                )
            ):
                reason = audit.get("reason", "missing_input_or_valid_intervention")
                if label == "Ours" and audit.get("decode_required") and not item.get(key):
                    reason = "pending_corrected_decode"
                row.update(
                    status="skipped",
                    reason=reason,
                )
                continue
            try:
                path = (base / item[key]).resolve()
                if not path.exists():
                    row.update(
                        status="skipped",
                        reason="pending_corrected_decode" if label == "Ours" else "missing_asset",
                    )
                    continue
                if label == "Ours":
                    _verify_generation(path, audit_path.parent / "ours_demo/asset")
                    frozen = (
                        (base / item["frozen"]).resolve()
                        if item.get("frozen")
                        else Path(audit["source"])
                    )
                    _verify_generation(original, frozen)
                if label == "B2":
                    image = paired_witness_image(path, original / "cond_img.png", sample_id)
                    if image is None:
                        raise ValueError("External baseline input differs from the frozen image")
                    row["external_input_provenance"] = str(image.resolve())
                prepared, colliders = _compile(
                    _load_parts(path, item.get(key + "_up", "Z")),
                    out_sample / label,
                    collision,
                    effective_collision_config,
                )
                if ref_points is not None or task == "probe":
                    visual = trimesh.load(prepared / "normalized.glb", force="mesh")
                if ref_points is not None:
                    points = trimesh.sample.sample_surface(visual, 10000, seed=195)[0] / EXTENT_M
                    transform, _ = align_surfaces(points, ref_points, 90, 20, 1e-6)
                    row["geometry_metrics"] = surface_metrics(
                        transform_points(points, transform), ref_points, [0.02]
                    )
                if label == "B0":
                    row["official_baseline_audit"] = _source_baseline(original)
                if task == "probe":
                    row.update(
                        _probe(prepared, colliders, out_sample / label, probe_config, xy, heights)
                    )
                    _entry_depth(row, float(visual.bounds[1, 2]))
                    row["reference_surface"] = reference
                    trial_z = row["first_contact_center_z_m"]
                    ref_z = reference.get("first_contact_center_z_m") if reference else None
                    row["contact_height_abs_error_m"] = (
                        abs(trial_z - ref_z) if None not in (trial_z, ref_z) else None
                    )
                    row["output_valid"] = True
                else:
                    row["dynamics"] = {}
                    for name in ("drop", "placement", "push"):
                        model, data, _ = make_dynamic_scene(
                            prepared,
                            colliders,
                            properties,
                            physics,
                            name,
                            out_sample / label / name,
                        )
                        trial = simulate(model, data, physics, name)
                        body = model.body("object").id
                        trial["final_body_tilt_degrees"] = float(
                            np.degrees(np.arccos(np.clip(data.xmat[body, 8], -1, 1)))
                        )
                        row["dynamics"][name] = trial
                    row["output_valid"] = all(trial["valid"] for trial in row["dynamics"].values())
                row.update(status="completed", execution_success=True, input=str(path))
            except Exception as error:  # noqa: BLE001 - retain the failed condition and continue
                row.update(status="failed", reason=f"{type(error).__name__}: {error}")
    (output / "contact_report.json").write_text(json.dumps(result, indent=2) + "\n")
    fields = [
        "sample_id",
        "condition",
        "collision",
        "task",
        "status",
        "execution_success",
        "output_valid",
        "first_contact_center_z_m",
        "travel_to_first_contact_m",
        "max_center_entry_depth_m",
        "contact_height_abs_error_m",
        "reason",
    ]
    with (output / "contact_summary.csv").open("w", newline="") as stream:
        writer = csv.DictWriter(stream, fields, extrasaction="ignore")
        writer.writeheader()
        writer.writerows(result["trials"])
    return result


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--spec", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--sample", dest="samples", action="append")
    args = parser.parse_args()
    compare_contact(args.spec, args.output, args.samples)
