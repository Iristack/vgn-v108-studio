"""Rebuild Studio.icns on macOS with the native encoder for small icons."""
from pathlib import Path
from subprocess import run

root = Path(__file__).resolve().parent
icons = root / "cache" / "Studio.iconset"
icons.mkdir(parents=True, exist_ok=True)
run(["swift", "-module-cache-path", str(root / "cache"), "Icon.swift"], cwd=root, check=True)
run(["iconutil", "-c", "icns", str(icons), "-o", "Studio.icns"], cwd=root, check=True)
