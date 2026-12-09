"""Run a fixed PhysX-Omni cohort and report structural coverage by case and role."""

from __future__ import annotations

import argparse
import csv
import json
from collections import Counter
from pathlib import Path

import yaml

from asset2sim.experiments.physx_voxel_audit import audit_run


def run_cohort(spec_path: Path, output: Path, upstream: Path) -> dict:
    """Run every declared sample, retaining failed and unscorable cases."""
    spec = yaml.safe_load(spec_path.read_text())
    base = spec_path.resolve().parent
    cases = spec["samples"]
    roles_by_object = {}
    for sample, case in cases.items():
        role = case["role"]
        object_id = case["object_id"]
        if role == "development":
            roles_by_object[object_id] = role
        if case["category"] not in {"rigid", "articulated", "deformable"}:
            raise ValueError(f"Unknown category for {sample}")
    for sample, case in cases.items():
        if (
            case["role"] == "independent"
            and roles_by_object.get(case["object_id"]) == "development"
        ):
            raise ValueError(f"Development object cannot be an independent view: {sample}")

    output.mkdir(parents=True)
    rows = []
    for sample, case in cases.items():
        row = {
            "sample_id": sample,
            "object_id": case["object_id"],
            "role": case["role"],
            "error_family": case["error_family"],
        }
        rows.append(row)
        witnesses = []
        for folders in spec.get("witness_runs", {}).values():
            for folder in folders:
                mesh = base / folder / sample / "mesh.glb"
                if mesh.is_file():
                    witnesses.append(mesh)
                    break
        if case["role"] == "scope_audit":
            witnesses = []
        try:
            report = audit_run(
                (base / case["source"]).resolve(),
                output / "samples" / sample,
                sample,
                witnesses,
                case["category"],
                upstream,
            )
            row.update(
                execution_success=True,
                output_valid=report["output_valid"],
                state=report["state"],
                reason=report["reason"],
                paired_witnesses=len(report.get("witnesses", [])),
                accepted_witnesses=len(report.get("effective_witnesses", [])),
                operation=report.get("geometry_change", {}).get("operation", "none"),
                decode_required=report["decode_required"],
            )
        except (OSError, ValueError, RuntimeError) as error:
            row.update(
                execution_success=False, output_valid=False, state="FAILED", reason=str(error)
            )
    groups = {}
    for field in ("role", "error_family"):
        groups[field] = {}
        for name in sorted({row[field] for row in rows}):
            group = [row for row in rows if row[field] == name]
            groups[field][name] = {
                "planned_samples": len(group),
                "distinct_objects": len({row["object_id"] for row in group}),
                "valid": sum(row["output_valid"] for row in group),
                "states": dict(Counter(row["state"] for row in group)),
            }
    summary = {
        "protocol": spec,
        "groups": groups,
        "independent_objects": len(
            {row["object_id"] for row in rows if row["role"] == "independent"}
        ),
        "samples": rows,
    }
    (output / "coverage.json").write_text(json.dumps(summary, indent=2) + "\n")
    fields = list(dict.fromkeys(key for row in rows for key in row))
    with (output / "coverage.csv").open("w", newline="") as file:
        writer = csv.DictWriter(file, fields)
        writer.writeheader()
        writer.writerows(rows)
    return summary


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--spec", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--upstream", type=Path, default=Path("third_party/PhysX-Omni"))
    args = parser.parse_args()
    result = run_cohort(args.spec, args.output, args.upstream)
    for family, group in result["groups"]["error_family"].items():
        print(f"{family} {group['valid']}/{group['planned_samples']} {group['states']}")
    if any(not row["output_valid"] for row in result["samples"]):
        raise SystemExit(1)
