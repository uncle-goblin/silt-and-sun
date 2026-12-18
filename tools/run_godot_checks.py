#!/usr/bin/env python3
"""Run the nine Silt & Sun scene checks in an isolated copy using local Godot."""
import argparse
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile

# These are full-line success summaries, not just the engine's exit code.
RUNNERS = {
    "navigation": r"[1-9]\d* navigation checks, 0 failures",
    "puzzle_trace": r"[1-9]\d* fixture commands checked, [1-9]\d* save round trips, 0 failures",
    "portable_save": r"Portable save scene checks: 0 failures",
    "target_focus": r"Greybox target controls: 0 failures",
    "view_compass": r"View compass checks: 0 failures",
    "relic_art": r"Relic art preview checks: 0 failures",
    "controller_tomb": r"Controller tomb checks: 0 failures",
    "native_checkpoint": r"Offline checkpoint checks: 0 failures",
    "tv_layout": r"TV layout checks: 0 failures",
}
ENGINE_ERROR = re.compile(r"^\s*(?:SCRIPT ERROR|ERROR|FATAL):", re.MULTILINE)
ANSI = re.compile(r"\x1b\[[0-?]*[ -/]*[@-~]")
ATLAS_NAMES = ("companion", "keepsake", "pillar", "relic", "seal", "treasure")


def stage(repo, work):
    source = repo / "godot_port"
    files = [
        source / name for name in ("project.godot", "dungeon_geometry.json")
    ]
    for pattern in ("*.gd", "*.gd.uid", "*.tscn"):
        files.extend(sorted(source.glob(pattern)))
    files.extend(source / "tests" / f"{name}_runner.gd" for name in RUNNERS)
    files.extend(repo / "fixtures" / name for name in ("godot-port-v1.json", "godot-saves-v1.json"))
    files.extend(repo / "assets" / f"{name}-atlas.{ext}"
                 for name in ATLAS_NAMES for ext in ("png", "json"))
    for path in files:
        if not path.is_file() or path.is_symlink() or path.resolve() != path:
            raise ValueError(f"Expected a regular checkout file: {path.relative_to(repo)}")
        dest = work / path.relative_to(repo)
        dest.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(path, dest)
    project = work / "godot_port"
    # Even if a platform ignores HOME/XDG, use a unique user:// namespace.
    (project / "override.cfg").write_text(
        "[application]\nconfig/use_custom_user_dir=true\n"
        f'config/custom_user_dir_name="SiltSceneChecks-{work.name}"\n',
        encoding="utf-8",
    )
    return project


def check(godot, project, env, timeout, label, args, required=None):
    print(f"\n== {label} ==", flush=True)
    try:
        run = subprocess.run(
            [godot, "--headless", "--path", str(project), *args],
            cwd=project, env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
            text=True, encoding="utf-8", errors="replace", timeout=timeout, check=False,
        )
    except subprocess.TimeoutExpired as error:
        output = error.stdout or ""
        if isinstance(output, bytes):
            output = output.decode("utf-8", "replace")
        if output:
            print(output, end="" if output.endswith("\n") else "\n")
        print(f"FAIL: timed out after {timeout} seconds")
        return False
    output = ANSI.sub("", run.stdout)
    if output:
        print(output, end="" if output.endswith("\n") else "\n")
    problems = []
    if run.returncode:
        problems.append(f"exit {run.returncode}")
    if ENGINE_ERROR.search(output):
        problems.append("engine error in output")
    if required is not None and not any(re.fullmatch(required, line) for line in output.splitlines()):
        problems.append("missing successful runner summary")
    print("FAIL: " + "; ".join(problems) if problems else "PASS")
    return not problems


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--repo", type=Path, default=Path(__file__).resolve().parents[1])
    parser.add_argument("--godot", default="godot", help="Godot executable or full path")
    parser.add_argument("--timeout", type=int, default=120, help="per-command timeout in seconds")
    args = parser.parse_args(argv)
    if args.timeout < 1:
        parser.error("--timeout must be positive")
    executable = shutil.which(args.godot)
    if executable is None:
        parser.error("Godot executable not found; supply its path with --godot")
    godot = str(Path(executable).absolute())
    try:
        with tempfile.TemporaryDirectory(prefix="silt-checks-") as tmp:
            work = Path(tmp)
            project = stage(args.repo.resolve(strict=True), work)
            env = dict(os.environ)
            for key in ("HOME", "XDG_DATA_HOME", "XDG_CACHE_HOME", "XDG_CONFIG_HOME"):
                directory = work / key.lower()
                directory.mkdir()
                env[key] = str(directory)
            if not check(godot, project, env, args.timeout, "Clean import", ["--import"]):
                return 1
            if not check(godot, project, env, args.timeout, "Main scene startup", ["--quit-after", "5"]):
                return 1
            passed = 0
            for name, summary in RUNNERS.items():
                passed += check(godot, project, env, args.timeout, name,
                                ["--script", f"res://tests/{name}_runner.gd"], summary)
            print(f"\n{passed}/{len(RUNNERS)} headless scene checks passed.")
            return 0 if passed == len(RUNNERS) else 1
    except (OSError, ValueError) as error:
        print(f"Cannot run scene checks: {error}", file=sys.stderr)
        return 2


if __name__ == "__main__":
    sys.exit(main())
