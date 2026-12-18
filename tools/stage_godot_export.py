#!/usr/bin/env python3
"""Stage an isolated Silt & Sun Godot export project without running Godot."""
import argparse
import json
import re
import shutil
import struct
import tempfile
from pathlib import Path

ATLAS_NAMES = ("companion", "keepsake", "pillar", "relic", "seal", "treasure")
PNG_SIGNATURE = b"\x89PNG\r\n\x1a\n"

def check_file(path):
    if path.is_symlink() or not path.is_file():
        raise ValueError(f"Expected a regular source file: {path}")
    return path

def atlas_files(asset_root):
    result = []
    for name in ATLAS_NAMES:
        png = check_file(asset_root / f"{name}-atlas.png")
        meta = check_file(asset_root / f"{name}-atlas.json")
        with png.open("rb") as handle:
            header = handle.read(24)
        if len(header) != 24 or header[:8] != PNG_SIGNATURE or header[12:16] != b"IHDR":
            raise ValueError(f"Not a PNG atlas: {png.name}")
        width, height = struct.unpack(">II", header[16:24])
        cfg = json.loads(meta.read_text(encoding="utf-8"))
        if not isinstance(cfg, dict) or cfg.get("schema") != "silt-sun.horizontal-rgba.v1" or cfg.get("order") != "bottom-to-top,row-major":
            raise ValueError(f"Unsupported atlas metadata: {meta.name}")
        values = [cfg.get(k) for k in ("tileWidth", "tileHeight", "columns", "rows", "layers")]
        if any(type(v) != int or not 1 <= v <= 256 for v in values):
            raise ValueError(f"Invalid atlas tile or layer count: {meta.name}")
        tw, th, cols, rows, layers = values
        if (tw * cols, th * rows) != (width, height) or layers > cols * rows or max(width, height) > 4096:
            raise ValueError(f"Atlas dimensions mismatch: {png.name}")
        result.extend((png, meta))
    return result

def stage_export(repo, parent):
    repo, parent = repo.resolve(strict=True), parent.resolve(strict=True)
    if not parent.is_dir() or parent == repo or repo in parent.parents:
        raise ValueError("Choose an existing staging parent outside the repository.")
    source = repo / "godot_port"
    assets = repo / "assets"
    if source.is_symlink() or assets.is_symlink() or (source / "tests").is_symlink():
        raise ValueError("Do not stage symlinked project, asset, or test directories.")
    config = check_file(source / "project.godot").read_text(encoding="utf-8")
    if re.search(r"^\s*\[silt_sun\]\s*$", config, re.M):
        raise ValueError("The source already contains a [silt_sun] section; refusing to duplicate it.")
    main = check_file(source / "sunstone_greybox.tscn")
    geometry = check_file(source / "dungeon_geometry.json")
    scripts = [check_file(p) for p in sorted(source.glob("*.gd"))]
    if not any(p.name == "sunstone_greybox.gd" for p in scripts):
        raise ValueError("Missing the Sunstone gameplay script.")
    test = check_file(source / "tests" / "relic_art_runner.gd")
    art = atlas_files(assets)
    stage = Path(tempfile.mkdtemp(prefix="silt-sun-export-", dir=parent))
    try:
        for f in [main, geometry, *scripts]:
            shutil.copyfile(f, stage / f.name)
        (stage / "project.godot").write_text(config.rstrip() + "\n\n[silt_sun]\npackaged_atlases=true\n", encoding="utf-8")
        (stage / "tests").mkdir()
        shutil.copyfile(test, stage / "tests" / test.name)
        (stage / "tomb_assets").mkdir()
        for f in art:
            shutil.copyfile(f, stage / "tomb_assets" / f.name)
    except Exception:
        shutil.rmtree(stage)
        raise
    return stage

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--repo", type=Path, default=Path(__file__).resolve().parents[1])
    parser.add_argument("--output-parent", type=Path, default=Path(tempfile.gettempdir()))
    args = parser.parse_args()
    try:
        print(stage_export(args.repo, args.output_parent))
    except (OSError, ValueError) as error:
        parser.exit(2, f"Cannot stage export: {error}\n")

if __name__ == "__main__":
    main()
