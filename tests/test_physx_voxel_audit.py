from pathlib import Path

import numpy as np
import trimesh

from asset2sim.experiments.physx_validation import validate_rle
from asset2sim.experiments.physx_voxel_audit import (
    _decision,
    _recess,
    _rewrite,
    _top_cap,
    _voxel_probe,
    encode_part,
)


def test_generated_rle_replays_in_official_order(tmp_path):
    part = np.array([[63, 63, 63], [2, 0, 0], [1, 0, 0], [2, 0, 0], [0, 1, 0]])
    ordered, rle = encode_part(part)
    np.testing.assert_array_equal(ordered, [[1, 0, 0], [2, 0, 0], [0, 1, 0], [63, 63, 63]])
    (tmp_path / "coord_0.txt").write_text(rle)
    np.save(tmp_path / "ind_0.npy", ordered)
    upstream = Path(__file__).resolve().parents[1] / "third_party/PhysX-Omni"
    assert validate_rle(tmp_path, upstream)["rle_replayed_parts"] == ["0"]


def test_removing_part_updates_fixed_groups_and_retains_description():
    text = (
        "Parts:\nl_0: Body\nl_1: Extra\nl_2: Handle\nGroup_info:\n"
        "group_0: ['l_0', 'l_2']; Type: E; Param: N/A\n"
        "group_1: ['l_1']; Type: E; Param: N/A\n"
    )
    assert _rewrite(text, {0: 0, 2: 1}) == (
        "Parts:\nl_0: Body\nl_1: Handle\nGroup_info:\n"
        "group_0: ['l_0', 'l_1']; Type: E; Param: N/A\n"
    )


def test_cap_candidate_keeps_rim_bottom_and_solid_parts():
    coords = np.indices((7, 7, 9)).reshape(3, -1).T
    x, y, z = coords.T
    shell = coords[(x == 0) | (x == 6) | (y == 0) | (y == 6) | (z == 0) | (z == 8)]
    cap = shell[_top_cap(shell)]
    assert len(cap) == 25
    assert (cap[:, 2] == 8).all()
    assert not _top_cap(coords).any()

    # A sampled wall can have a seam in the two slices below the intact rim.
    seam = (shell[:, 0] == 0) & (shell[:, 1] == 3) & np.isin(shell[:, 2], [5, 6])
    with_seam = shell[~seam]
    np.testing.assert_array_equal(with_seam[_top_cap(with_seam)], cap)


def test_visible_lid_blocks_recess_evidence():
    floor = trimesh.creation.box(extents=[1, 1, 0.1])
    lid = floor.copy().apply_translation([0, 0, 0.5])
    points = np.array([[0.0, 0.0, 0.45]])
    up = np.array([0.0, 0.0, 1.0])
    assert _recess(floor, points, up)[0].tolist() == [True]
    assert _recess(trimesh.util.concatenate([floor, lid]), points, up)[0].tolist() == [False]


def test_voxel_probe_counts_support_beyond_the_center_column():
    coords = np.array([[0, 0, 0], [1, 0, 4]])
    assert _voxel_probe(coords, np.zeros(2), 0.25) == 0.75
    assert _voxel_probe(coords, np.zeros(2), 1.0) > 5


def test_general_structure_candidates_preserve_repair_and_replace():
    grid = np.indices((61, 49, 40)).reshape(3, -1).T
    shell = grid[((grid == 0) | (grid == [60, 48, 39])).any(axis=1)] + [1, 7, 12]
    plate = np.indices((61, 49, 1)).reshape(3, -1).T + [1, 7, 30]
    mesh = trimesh.creation.box([1.0, 0.8, 0.65])
    witnesses = [
        {"mesh": mesh, "cloud": trimesh.sample.sample_surface(mesh, 4000, seed=seed)[0]}
        for seed in (73, 195)
    ]
    for original, expected in [
        ([shell], "PASS_PRESERVE"),
        ([shell, shell[:192]], "REPAIR_PART_VOXELS"),
        ([plate], "REPLACE_SINGLE_BODY"),
    ]:
        report = {"monocular_depth_uncertainty": "low"}
        state, edited, _ = _decision(original, witnesses, report)
        assert state == expected
        if state == "REPAIR_PART_VOXELS":
            assert report["selected_local_candidate"] == "parts_only"
            np.testing.assert_array_equal(edited[0], shell)
