#!/usr/bin/env bash
# Run the prepared PhysX-Omni follow-up bundle from the Asset2Sim repository root.
set -euo pipefail

if [[ $# -lt 1 || $# -gt 3 || ( $# -eq 3 && $3 != --plan ) ]]; then
    echo "Usage: bash $0 BUNDLE [OUTPUT [--plan]]" >&2
    exit 2
fi
bundle=$(realpath "$1")
output=$(realpath -m "${2:-results/raw/physx_omni/voxel_server_batch01}")
plan=${3:-}
conda_bin=${ASSET2SIM_CONDA:-conda}
stage_timeout=${ASSET2SIM_STAGE_TIMEOUT:-30m}
physx_env=${ASSET2SIM_PHYSX_ENV:-asset2sim-physx-omni}
physics_env=${ASSET2SIM_PHYSICS_ENV:-asset2sim-physics}
sf3d_env=${ASSET2SIM_SF3D_ENV:-asset2sim-sf3d}
spar3d_env=${ASSET2SIM_SPAR3D_ENV:-asset2sim-spar3d}
mug=gso_mug_v005
box=gso_box_v007
pan=innerscene_frypan_v008
independent=()
if [[ -f $bundle/independent_samples.txt ]]; then
    mapfile -t independent < "$bundle/independent_samples.txt"
fi
witness_samples=("$box" "$pan" "${independent[@]}")
declare -A valid_inference=()

for path in manifest_physx.jsonl sf3d.json spar3d.json reuse_original reuse_mug witness_inputs RUN.md; do
    test -e "$bundle/$path"
done
if [[ $plan != --plan ]]; then
    command -v "$conda_bin" >/dev/null
    test -f src/asset2sim/experiments/physx_voxel_audit.py
    test -f third_party/PhysX-Omni/decoder_each.py
fi
mkdir -p "$(dirname "$output")"
mkdir "$output"
printf 'stage\tstatus\n' > "$output/stages.tsv"
failures=0

record() {
    printf '%s\t%s\n' "$1" "$2" | tee -a "$output/stages.tsv"
}

run_stage() {
    local stage=$1 status
    shift
    printf '%q ' "$@" > "$output/$stage.log"
    printf '\n' >> "$output/$stage.log"
    if [[ $plan == --plan ]]; then
        record "$stage" planned
    elif timeout --kill-after=20s "$stage_timeout" "$@" >> "$output/$stage.log" 2>&1; then
        record "$stage" completed
    else
        status=$?
        failures=$((failures + 1))
        printf '\nExit status %s\n' "$status" >> "$output/$stage.log"
        if [[ $status == 124 ]]; then
            record "$stage" timed_out
        else
            record "$stage" failed
        fi
        return 1
    fi
}

decode() {
    local stage=$1 sample=$2 reuse=$3 dest=$4
    local manifest=${5:-manifest_physx.jsonl}
    run_stage "$stage" "$conda_bin" run --no-capture-output -n "$physx_env" asset2sim physx-omni \
        --manifest "$bundle/$manifest" --sample-id "$sample" \
        --from-stage decode --until-stage decode --reuse-run "$reuse" --output "$dest"
}

# Mug is independent of the missing witnesses. Box v007 needs a baseline even
# when the forthcoming intervention abstains.
decode "decode_corrected_$mug" "$mug" "$bundle/reuse_mug" "$output/physx_corrected/$mug" || true
decode "decode_original_$box" "$box" "$bundle/reuse_original" "$output/physx_original" || true

for model in sf3d spar3d; do
    env_name=$sf3d_env
    if [[ $model == spar3d ]]; then env_name=$spar3d_env; fi
    run_stage "witness_$model" "$conda_bin" run --no-capture-output -n "$env_name" asset2sim run \
        --config "$bundle/$model.json" --output "$output/witness_$model" || true
    if [[ $plan != --plan ]]; then
        for sample in "${witness_samples[@]}"; do
            if [[ -f "$output/witness_$model/$sample/mesh.glb" ]]; then
                if ! cp "$bundle/witness_inputs/$sample.png" "$output/witness_$model/$sample/original_input.png"; then
                    failures=$((failures + 1))
                    record "witness_input_${model}_$sample" failed
                fi
            fi
        done
    fi
done

if (( ${#independent[@]} )); then
    if run_stage independent_vlm_preflight "$conda_bin" run --no-capture-output -n "$physx_env" \
        python -m asset2sim.experiments.physx_voxel_full preflight; then
        for sample in "${independent[@]}"; do
            infer="$output/physx_inferred/$sample"
            if run_stage "infer_$sample" "$conda_bin" run --no-capture-output -n "$physx_env" asset2sim physx-omni \
                --manifest "$bundle/manifest_independent.jsonl" --sample-id "$sample" \
                --from-stage infer --until-stage infer --output "$infer"; then
                valid_inference[$sample]=true
                decode "decode_original_$sample" "$sample" "$infer" \
                    "$output/physx_independent/$sample" manifest_independent.jsonl || true
            else
                record "decode_original_$sample" skipped_missing_inference
            fi
        done
    else
        for sample in "${independent[@]}"; do
            record "infer_$sample" skipped_vlm_preflight
            record "decode_original_$sample" skipped_missing_inference
        done
    fi
fi

for sample in "${witness_samples[@]}"; do
    manifest=manifest_physx.jsonl
    source="$bundle/reuse_original"
    if [[ $sample != "$box" && $sample != "$pan" ]]; then
        manifest=manifest_independent.jsonl
        source="$output/physx_inferred/$sample"
        if [[ $plan != --plan && ${valid_inference[$sample]:-} != true ]]; then
            record "audit_$sample" skipped_missing_inference
            record "decode_corrected_$sample" skipped_missing_inference
            continue
        fi
    fi
    sf3d_mesh="$output/witness_sf3d/$sample/mesh.glb"
    spar3d_mesh="$output/witness_spar3d/$sample/mesh.glb"
    if [[ $plan != --plan && ( ! -s $sf3d_mesh || ! -s $spar3d_mesh ||
        ! -s ${sf3d_mesh%/*}/original_input.png || ! -s ${spar3d_mesh%/*}/original_input.png ) ]]; then
        record "audit_$sample" skipped_missing_witness
        record "decode_corrected_$sample" skipped_missing_witness
        continue
    fi
    audit="$output/audit/$sample"
    if ! run_stage "audit_$sample" "$conda_bin" run --no-capture-output -n "$physics_env" \
        python -m asset2sim.experiments.physx_voxel_audit --source "$source" \
        --sample "$sample" --category rigid --witness "$sf3d_mesh" --witness "$spar3d_mesh" \
        --output "$audit"; then
        record "decode_corrected_$sample" skipped_failed_audit
        continue
    fi
    if [[ $plan == --plan ]]; then
        record "decode_corrected_$sample" conditional_on_audit
    elif timeout --kill-after=10s 2m "$conda_bin" run -n "$physics_env" python -c '
import json
import sys
with open(sys.argv[1]) as stream:
    report = json.load(stream)
sys.exit(0 if report["output_valid"] and report["decode_required"] else 3)
' "$audit/$sample/intervention_report.json" >> "$output/audit_$sample.log" 2>&1; then
        decode "decode_corrected_$sample" "$sample" "$audit" "$output/physx_corrected/$sample" "$manifest" || true
    else
        status=$?
        if [[ $status == 3 ]]; then
            record "decode_corrected_$sample" skipped_no_valid_intervention
        else
            failures=$((failures + 1))
            record "decode_corrected_$sample" failed_audit_report
        fi
    fi
done

test "$failures" -eq 0
