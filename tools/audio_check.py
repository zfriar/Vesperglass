#!/usr/bin/env python3
"""Check generated audio (specs/006-audio.md AUD-1, AUD-2).

AUD-1: loops are seamless: the wrap-around step (last sample -> first) is no
       larger than the loop's own 99.9th-percentile sample-to-sample step.
AUD-2: nothing clips: peak below -0.3 dBFS.

Usage: python3 tools/audio_check.py [assets/audio]   (exit 1 on any failure)
"""
from __future__ import annotations

import sys
import wave
from pathlib import Path

import numpy as np

PEAK_LIMIT_DBFS = -0.3
LOOP_PREFIXES = ("amb_", "music_")


def read_wav(path: Path) -> tuple[np.ndarray, int]:
    with wave.open(str(path), "rb") as f:
        assert f.getsampwidth() == 2, f"{path.name}: expected 16-bit PCM"
        frames = np.frombuffer(f.readframes(f.getnframes()), dtype="<i2")
        return frames.reshape(-1, f.getnchannels()).astype(np.float64) / 32768.0, f.getframerate()


def peak_dbfs(x: np.ndarray) -> float:
    peak = float(np.max(np.abs(x))) if x.size else 0.0
    return 20.0 * np.log10(peak) if peak > 0 else -np.inf


def seam_ratio(x: np.ndarray) -> float:
    """Wrap step divided by the loop's typical large step (<= 1.0 is seamless)."""
    steps = np.abs(np.diff(x, axis=0))
    typical = np.percentile(steps, 99.9, axis=0)
    wrap = np.abs(x[0] - x[-1])
    return float(np.max(wrap / np.maximum(typical, 1e-6)))


def is_loop(name: str) -> bool:
    return name.endswith("_loop") or name.startswith(LOOP_PREFIXES)


def main() -> int:
    folder = Path(sys.argv[1] if len(sys.argv) > 1 else "assets/audio")
    failures = 0
    print(f"{'file':28} {'ch':>2} {'sec':>6} {'peak dBFS':>9} {'seam':>6}")
    for path in sorted(folder.glob("*.wav")):
        x, sr = read_wav(path)
        peak = peak_dbfs(x)
        seam = seam_ratio(x) if is_loop(path.stem) else None
        problems = []
        if peak >= PEAK_LIMIT_DBFS:
            problems.append("AUD-2 clips")
        if seam is not None and seam > 1.0:
            problems.append("AUD-1 loop seam")
        failures += bool(problems)
        seam_text = f"{seam:6.2f}" if seam is not None else "     -"
        print(f"{path.name:28} {x.shape[1]:>2} {len(x) / sr:6.2f} {peak:9.2f} {seam_text}  {' '.join(problems)}")
    print("Audio checks passed." if failures == 0 else f"{failures} audio file(s) failed.")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
