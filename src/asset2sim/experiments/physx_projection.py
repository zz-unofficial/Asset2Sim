"""CPU-only silhouette diagnostics for frozen PhysX-Omni voxel predictions."""

from __future__ import annotations

import argparse
import json
from itertools import product
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

from asset2sim.experiments.physx_validation import validate_rle

COLORS = ("#ef4444", "#34d399", "#38bdf8", "#fbbf24", "#c084fc", "#fb923c")


def _dilate(mask: np.ndarray, radius: int) -> np.ndarray:
    image = Image.fromarray(mask.astype(np.uint8) * 255)
    return np.asarray(image.filter(ImageFilter.MaxFilter(2 * radius + 1))) > 0


def _iou(left: np.ndarray, right: np.ndarray) -> float:
    return float(np.count_nonzero(left & right) / np.count_nonzero(left | right))


def _project(
    points: np.ndarray,
    camera: np.ndarray,
    focal: float,
    affine: np.ndarray,
    source_size: tuple[int, int],
    shape: tuple[int, int],
    yaw: int,
    scale: float,
    shift_x: int,
    shift_y: int,
) -> tuple[np.ndarray, float]:
    angle = np.deg2rad(yaw)
    c, s = np.cos(angle), np.sin(angle)
    rotation = np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])
    view = (scale * points @ rotation.T - camera[:3, 3]) @ camera[:3, :3]
    depth = -view[:, 2]
    if (depth <= 0).any():
        raise ValueError("Projected voxel centers must be in front of the camera")
    width, height = source_size
    source = np.column_stack(
        (width / 2 + focal * view[:, 0] / depth, height / 2 - focal * view[:, 1] / depth)
    )
    pixels = (np.column_stack((source, np.ones(len(source)))) @ affine.T)[:, :2]
    x, y = np.floor(pixels + [shift_x, shift_y]).astype(int).T
    height, width = shape
    inside = (0 <= x) & (x < width) & (0 <= y) & (y < height)
    mask = np.zeros(shape, dtype=bool)
    mask[y[inside], x[inside]] = True
    return _dilate(mask, 3), float(np.mean(~inside))


def diagnose(asset: Path, metadata: Path, camera_record: Path, upstream: Path, output: Path) -> None:
    """Save input masks and projected part footprints under shared camera hypotheses."""
    sample = json.loads(metadata.read_text())
    source = Path(sample["original_image"])
    prep = sample["input_preparation"]
    record = json.loads(camera_record.read_text())
    (view,) = [
        view for view in record["views"] if camera_record.parent / view["image"] == source
        or (camera_record.parent / view["image"]).resolve() == source.resolve()
    ]
    camera = np.asarray(view["camera_to_world"])
    affine = np.asarray(prep["pixel_transform"])

    validation = validate_rle(asset, upstream)
    ids = sorted(map(int, validation["rle_replayed_parts"]))
    parts = [np.load(asset / f"ind_{part}.npy", allow_pickle=False) for part in ids]
    if not np.array_equal(np.concatenate(parts), np.load(asset / "allind.npy", allow_pickle=False)):
        raise ValueError("Combined coordinates differ from the decoder's numeric part order")
    points = [(part + 0.5) / 64 - 0.5 for part in parts]

    image = Image.open(asset / "cond_img.png").convert("RGB")
    prepared = Image.open(metadata.parent / sample["paths"]["image"]).convert("RGB")
    if image.size != tuple(prep["input_size"]) or image.tobytes() != prepared.tobytes():
        raise ValueError("Frozen conditioning image differs from prepared input")
    rgba = Image.open(source)
    if rgba.mode != "RGBA" or rgba.size != tuple(prep["source_size"]):
        raise ValueError("Expected the original RGBA render")
    if (record["image_size"],) * 2 != rgba.size:
        raise ValueError("Camera image dimensions differ from the render")
    sx, sy = affine[0, 0], affine[1, 1]
    left, top = affine[:2, 2].astype(int)
    resized = rgba.resize(
        (round(rgba.width * sx), round(rgba.height * sy)), Image.Resampling.LANCZOS
    )
    alpha = Image.new("L", image.size)
    alpha.paste(resized.getchannel("A"), (left, top))
    reconstructed = Image.new("RGB", image.size, tuple(prep["background_rgb"]))
    reconstructed.paste(resized.convert("RGB"), (left, top), resized.getchannel("A"))
    if image.tobytes() != reconstructed.tobytes():
        raise ValueError("Original RGBA and recorded preparation do not reproduce frozen RGB")
    background = np.asarray(prep["background_rgb"])
    foreground = np.any(np.asarray(image) != background, axis=2)
    alpha_mask = np.asarray(alpha) > 0
    buffered = _dilate(foreground, 8)
    focal = rgba.height / (2 * np.tan(np.deg2rad(record["yfov_degrees"]) / 2))

    output.mkdir(parents=True)
    image.save(output / "input.png")
    alpha.save(output / "source_alpha.png")
    Image.fromarray(foreground).save(output / "rgb_foreground.png")
    trials = []
    for yaw, scale, dx, dy in product(
        (0, -10, 10, 90, 180, 270), (1.0, 0.9, 1.1), (0, -8, 8), (0, -8, 8)
    ):
        footprints = [
            _project(p, camera, focal, affine, rgba.size, foreground.shape, yaw, scale, dx, dy)
            for p in points
        ]
        union = np.logical_or.reduce([mask for mask, _ in footprints])
        trials.append(
            {
                "yaw_degrees": yaw,
                "scale": scale,
                "shift_pixels": [dx, dy],
                "rgb_iou": _iou(union, foreground),
                "parts": {
                    part: {
                        "footprint_pixels": int(np.count_nonzero(mask)),
                        "background_fraction": (
                            float(np.mean(~buffered[mask])) if mask.any() else None
                        ),
                        "out_of_frame_center_fraction": outside,
                    }
                    for part, (mask, outside) in zip(ids, footprints, strict=True)
                },
            }
        )
        if (scale, dx, dy) == (1.0, 0, 0):
            overlay = image.copy()
            draw = ImageDraw.Draw(overlay)
            for part, (mask, _) in zip(ids, footprints, strict=True):
                color = COLORS[part % len(COLORS)]
                overlay.paste(color, mask=Image.fromarray(mask.astype(np.uint8) * 140))
                draw.text((8, 8 + 14 * part), f"l_{part}", fill=color, stroke_width=1)
            overlay.save(output / f"yaw_{yaw}.png")
    report = {
        "sample_id": sample["sample_id"],
        "asset": str(asset),
        "metadata": str(metadata),
        "camera_record": str(camera_record),
        "camera_view": view["image"],
        "rgb_alpha_iou": _iou(alpha_mask, foreground),
        "alpha_foreground_pixels": int(np.count_nonzero(alpha_mask)),
        "rgb_foreground_pixels": int(np.count_nonzero(foreground)),
        "rgb_missed_alpha_pixels": int(np.count_nonzero(alpha_mask & ~foreground)),
        "rgb_pixels_outside_alpha": int(np.count_nonzero(foreground & ~alpha_mask)),
        "buffer_pixels": 8,
        "splat_pixels": 3,
        "validation": validation,
        "trials": trials,
    }
    (output / "projection.json").write_text(json.dumps(report, indent=2) + "\n")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    for argument in ("asset", "metadata", "camera-record", "upstream", "output"):
        parser.add_argument(f"--{argument}", type=Path, required=True)
    diagnose(**vars(parser.parse_args()))
