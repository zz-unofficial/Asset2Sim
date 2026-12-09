"""Package the independent PhysX-Omni cohort and evaluate the returned batch."""

from __future__ import annotations

import argparse
import csv
import json
import shutil
import tempfile
from pathlib import Path

import yaml

from asset2sim.data.physx_omni import prepare_rgb, safe_id

ROOT = Path(__file__).resolve().parents[3]
COHORT = ROOT / "configs/evaluation/physx_voxel_independent.yaml"
FIRST_BATCH = ROOT / "results/raw/physx_omni/voxel_server_batch_retry01"


def cohort(spec: Path) -> tuple[dict, list[dict]]:
    settings = yaml.safe_load(spec.read_text())
    manifest = (spec.parent / settings["manifest"]).resolve()
    records = {
        row["sample_id"]: row
        for row in map(json.loads, filter(str.strip, manifest.read_text().splitlines()))
    }
    selected = []
    for sample, task in settings["samples"].items():
        safe_id(sample)
        if task not in {"probe", "dynamics"}:
            raise ValueError(f"Unknown task for {sample}: {task}")
        record = dict(records[sample])
        for key in ("image", "reference_mesh"):
            record[key] = (manifest.parent / record[key]).resolve()
            if not record[key].is_file():
                raise FileNotFoundError(record[key])
        selected.append(record)
    if not selected or len({row["object_id"] for row in selected}) != len(selected):
        raise ValueError("Independent cohort needs one view per distinct object")
    return settings, selected


def prepare(first_bundle: Path, spec: Path, output: Path) -> None:
    """Add same-view inputs to the existing frozen bundle; keep references on the evaluator."""
    from asset2sim.experiments.physx_voxel_audit import _same_image

    _, selected = cohort(spec)
    output = output.resolve()
    if output.exists() or output.is_relative_to(first_bundle.resolve()):
        raise ValueError("Output must be a new directory outside the first bundle")
    output.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=output.parent) as scratch:
        bundle = Path(scratch) / output.name
        shutil.copytree(first_bundle, bundle)
        (bundle / "independent_inputs").mkdir()
        (bundle / "independent_samples.txt").write_text(
            "".join(f"{row['sample_id']}\n" for row in selected)
        )
        with (
            (bundle / "manifest_independent.jsonl").open("x") as frozen,
            (bundle / "manifest_witness.jsonl").open("a") as witnesses,
        ):
            for row in selected:
                sample = row["sample_id"]
                original = bundle / "witness_inputs" / f"{sample}.png"
                rgb = bundle / "independent_inputs" / f"{sample}.png"
                shutil.copyfile(row["image"], original)
                prepare_rgb(original, rgb)
                if not _same_image(original, rgb):
                    raise ValueError(f"Generated RGB does not match the witness view: {sample}")
                fields = {
                    **{key: row[key] for key in ("sample_id", "object_id", "view_id", "dataset")},
                    "category": "rigid",
                    "split": "independent",
                }
                frozen.write(json.dumps(dict(fields, image=str(rgb.relative_to(bundle)))) + "\n")
                witnesses.write(
                    json.dumps(dict(fields, image=str(original.relative_to(bundle)))) + "\n"
                )
        shutil.copyfile(ROOT / "scripts/run_physx_voxel_server.sh", bundle / "run.sh")
        bundle.rename(output)


def preflight() -> None:
    """Check the official VLM and processor caches before attempting independent inference."""
    import flash_attn  # noqa: F401
    from safetensors import safe_open
    from transformers import AutoProcessor, Qwen2_5_VLForConditionalGeneration  # noqa: F401

    from asset2sim.experiments.physx_omni import load_config

    model = Path(load_config(ROOT / "configs/physics/physx_omni.yaml")["model_path"])
    config = json.loads((model / "config.json").read_text())
    if config.get("model_type") != "qwen2_5_vl":
        raise ValueError(f"Expected the PhysX-Omni Qwen2.5-VL checkpoint in {model}")
    index = model / "model.safetensors.index.json"
    if index.is_file():
        names = set(json.loads(index.read_text())["weight_map"].values())
    else:
        names = {"model.safetensors"}
    for name in names:
        with safe_open(model / name, framework="np") as weights:
            if not weights.keys():
                raise ValueError(f"Empty VLM checkpoint shard: {name}")
    AutoProcessor.from_pretrained("Qwen/Qwen2.5-VL-7B-Instruct", local_files_only=True)
    print(f"VLM offline preflight passed for {len(names)} checkpoint files")


def _resolved(value: str, base: Path, run: Path) -> str:
    path = (base / value).resolve()
    if path.is_relative_to(FIRST_BATCH):
        path = run / path.relative_to(FIRST_BATCH)
    return str(path)


def return_specs(run: Path, spec: Path) -> tuple[dict, dict]:
    """Bind both local evaluation modules to the same returned batch."""
    settings, independent = cohort(spec)
    configs = ROOT / "configs"
    contact = {"collision_config": str(configs / "collision/default.yaml"), "samples": {}}
    for name in ("physx_contact_smoke.yaml", "physx_contact_followup.yaml"):
        path = configs / "physics" / name
        for sample, item in yaml.safe_load(path.read_text())["samples"].items():
            contact["samples"][sample] = {
                key: _resolved(value, path.parent, run)
                if key
                in {
                    "original",
                    "external",
                    "reference",
                    "intervention_report",
                    "corrected",
                    "frozen",
                }
                else value
                for key, value in item.items()
            }

    path = configs / "evaluation/physx_voxel_coverage.yaml"
    coverage = yaml.safe_load(path.read_text())
    coverage["witness_runs"] = {
        model: [_resolved(value, path.parent, run) for value in folders]
        for model, folders in coverage["witness_runs"].items()
    }
    for item in coverage["samples"].values():
        item["source"] = _resolved(item["source"], path.parent, run)
    historic_ids = {item["object_id"] for item in coverage["samples"].values()}

    for row in independent:
        sample = row["sample_id"]
        if sample in contact["samples"] or row["object_id"] in historic_ids:
            raise ValueError(f"Independent object overlaps the existing cohort: {sample}")
        inferred = run / "physx_inferred" / sample
        contact["samples"][sample] = {
            "task": settings["samples"][sample],
            "original": str(run / "physx_independent" / sample / sample / "ours_demo/asset"),
            "original_up": "Z",
            "frozen": str(inferred / sample / "ours_demo/asset"),
            "external": str(run / "witness_sf3d" / sample / "mesh.glb"),
            "external_up": "Y",
            "reference": str(row["reference_mesh"]),
            "reference_up": settings["reference_up"],
            "intervention_report": str(
                run / "audit" / sample / sample / "intervention_report.json"
            ),
            "corrected": str(run / "physx_corrected" / sample / sample / "ours_demo/asset"),
        }
        coverage["samples"][sample] = {
            "category": "rigid",
            "role": "independent",
            "error_family": "unassigned_before_vlm",
            "object_id": row["object_id"],
            "source": str(inferred),
        }
    return contact, coverage


def evaluate(run: Path, spec: Path, output: Path) -> None:
    """Evaluate the complete cohort, including geometry for invalid contact trials."""
    from asset2sim.evaluation.physx_omni.geometry import geometry_metrics
    from asset2sim.experiments.physx_omni import check_stage
    from asset2sim.experiments.physx_voxel_batch import run_cohort
    from asset2sim.simulation.physx_contact import _verify_generation, compare_contact

    run = run.resolve()
    if not (run / "stages.tsv").is_file():
        raise FileNotFoundError(run / "stages.tsv")
    contact, coverage = return_specs(run, spec)
    output.mkdir(parents=True)
    contact_path = output / "contact_spec.json"
    coverage_path = output / "coverage_spec.json"
    for path, data in ((contact_path, contact), (coverage_path, coverage)):
        path.write_text(json.dumps(data, indent=2) + "\n")

    rows = []
    for sample, item in contact["samples"].items():
        audit_path = Path(item["intervention_report"])
        audit = {}
        for label in ("original", "corrected"):
            row = {
                "sample_id": sample,
                "condition": label,
                "role": coverage["samples"][sample]["role"],
                "execution_success": False,
                "output_valid": False,
            }
            rows.append(row)
            try:
                if label == "corrected":
                    audit = json.loads(audit_path.read_text()) if audit_path.is_file() else {}
                    state = audit.get("state")
                    row["audit_state"] = state
                    if not audit.get("output_valid") or state == "ABSTAIN":
                        row.update(status="skipped", reason=audit.get("reason", "missing_audit"))
                        continue
                    if state == "PASS_PRESERVE":
                        asset = Path(item["original"])
                        _verify_generation(asset, audit_path.parent / "ours_demo/asset")
                        row["reused_condition"] = "original"
                    elif state in {"REPAIR_PART_VOXELS", "REPLACE_SINGLE_BODY"}:
                        if not item.get("corrected"):
                            row.update(status="skipped", reason="missing_corrected_asset")
                            continue
                        asset = Path(item["corrected"])
                        _verify_generation(asset, audit_path.parent / "ours_demo/asset")
                        _verify_generation(
                            Path(item["original"]), Path(item.get("frozen") or audit["source"])
                        )
                    else:
                        raise ValueError(f"Unknown audit state: {state}")
                else:
                    asset = Path(item["original"])
                if not asset.is_dir() or not (asset / "objs").is_dir():
                    row.update(status="skipped", reason="missing_decoded_asset")
                    continue
                check_stage("decode", asset)
                metrics = geometry_metrics(asset, Path(item["reference"]), seed=195)
                row.update(
                    status="completed",
                    execution_success=True,
                    output_valid=True,
                    fscore_at_2pct=metrics["fscore@0.02"],
                    reference_recall_at_2pct=metrics["recall@0.02"],
                )
            except (OSError, ValueError, RuntimeError, KeyError, ImportError) as error:
                row.update(status="failed", reason=f"{type(error).__name__}: {error}")
    fields = [
        "sample_id",
        "condition",
        "role",
        "status",
        "execution_success",
        "output_valid",
        "audit_state",
        "fscore_at_2pct",
        "reference_recall_at_2pct",
        "reused_condition",
        "reason",
    ]
    with (output / "decoded_geometry.csv").open("w", newline="") as stream:
        writer = csv.DictWriter(stream, fields)
        writer.writeheader()
        writer.writerows(rows)
    phases = {}
    for name, entry, path, args in (
        ("coverage", run_cohort, coverage_path, (ROOT / "third_party/PhysX-Omni",)),
        ("contact", compare_contact, contact_path, ()),
    ):
        try:
            entry(path, output / name, *args)
            phases[name] = {"execution_success": True}
        except (OSError, ValueError, RuntimeError, KeyError, ImportError) as error:
            phases[name] = {"execution_success": False, "reason": str(error)}
    (output / "evaluation_status.json").write_text(json.dumps(phases, indent=2) + "\n")
    if not all(phase["execution_success"] for phase in phases.values()):
        raise RuntimeError("A CPU evaluation phase failed; see evaluation_status.json")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="action", required=True)
    package = commands.add_parser("prepare")
    package.add_argument("--first-bundle", required=True, type=Path)
    review = commands.add_parser("evaluate")
    review.add_argument("--run", required=True, type=Path)
    for command in (package, review):
        command.add_argument("--spec", type=Path, default=COHORT)
        command.add_argument("--output", type=Path, required=True)
    commands.add_parser("preflight")
    args = parser.parse_args()
    if args.action == "prepare":
        prepare(args.first_bundle, args.spec, args.output)
    elif args.action == "evaluate":
        evaluate(args.run, args.spec, args.output)
    else:
        preflight()


if __name__ == "__main__":
    main()
