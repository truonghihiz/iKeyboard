#!/usr/bin/env python3
"""
Procedural mechanical typewriter sound synthesizer for iKeyboard.
Generates crisp, copyright-free 16-bit mono WAV assets (< 400 KB total)
suitable for low-latency preloading inside an iOS Keyboard Extension.
"""

from __future__ import annotations

import math
import os
import random
import struct
import wave
from pathlib import Path

SAMPLE_RATE = 22050  # Compact memory footprint while preserving crisp mechanical transients


def write_wav(path: Path, samples: list[float]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    peak = max((abs(s) for s in samples), default=1.0)
    scale = 0.92 / peak if peak > 0.92 else 1.0
    pcm = bytearray()
    for s in samples:
        v = max(-1.0, min(1.0, s * scale))
        pcm.extend(struct.pack("<h", int(v * 32767.0)))
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SAMPLE_RATE)
        wf.writeframes(bytes(pcm))


def make_key_click(seed: int, pitch_shift: float = 1.0, body_freq: float = 285.0) -> list[float]:
    rng = random.Random(seed)
    duration = 0.055
    n = int(SAMPLE_RATE * duration)
    out = [0.0] * n
    lp = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        # Initial metallic strike transient (0-6 ms)
        noise = rng.uniform(-1.0, 1.0)
        lp = 0.55 * lp + 0.45 * noise
        hp_click = (noise - lp) * math.exp(-t * 420.0) * 1.1

        # Mechanical typebar snap (~7 ms after initial contact)
        t2 = max(0.0, t - 0.0065)
        snap_env = math.exp(-t2 * 180.0) if t >= 0.0065 else 0.0
        snap = (
            0.55 * math.sin(2.0 * math.pi * (1450.0 * pitch_shift) * t2)
            + 0.35 * math.sin(2.0 * math.pi * (2950.0 * pitch_shift) * t2)
            + 0.30 * rng.uniform(-1.0, 1.0)
        ) * snap_env

        # Chassis hollow thock resonance
        body = math.sin(2.0 * math.pi * (body_freq * pitch_shift) * t) * math.exp(-t * 95.0) * 0.45
        out[i] = hp_click + 0.65 * snap + body
    return out


def make_space_clunk() -> list[float]:
    rng = random.Random(77)
    duration = 0.085
    n = int(SAMPLE_RATE * duration)
    out = [0.0] * n
    for i in range(n):
        t = i / SAMPLE_RATE
        thump = (
            0.75 * math.sin(2.0 * math.pi * 155.0 * t)
            + 0.40 * math.sin(2.0 * math.pi * 310.0 * t)
        ) * math.exp(-t * 58.0)
        # Dual stabilizer bar rattle
        t_stab = max(0.0, t - 0.011)
        stab = (
            (0.35 * math.sin(2.0 * math.pi * 820.0 * t_stab) + 0.25 * rng.uniform(-1.0, 1.0))
            * math.exp(-t_stab * 130.0)
            if t >= 0.011
            else 0.0
        )
        transient = rng.uniform(-1.0, 1.0) * math.exp(-t * 280.0) * 0.6
        out[i] = thump + stab + transient
    return out


def make_backspace_tick() -> list[float]:
    rng = random.Random(99)
    duration = 0.050
    n = int(SAMPLE_RATE * duration)
    out = [0.0] * n
    for i in range(n):
        t = i / SAMPLE_RATE
        # Crisp ratchet pull-back sound
        ratchet = (
            0.65 * math.sin(2.0 * math.pi * 1920.0 * t)
            + 0.45 * math.sin(2.0 * math.pi * 3420.0 * t)
        ) * math.exp(-t * 210.0)
        click = rng.uniform(-1.0, 1.0) * math.exp(-t * 390.0) * 0.8
        body = math.sin(2.0 * math.pi * 420.0 * t) * math.exp(-t * 120.0) * 0.35
        out[i] = ratchet + click + body
    return out


def make_carriage_ding() -> list[float]:
    rng = random.Random(42)
    duration = 0.42
    n = int(SAMPLE_RATE * duration)
    out = [0.0] * n
    # Classic brass typewriter bell partials (inharmonic metallic bell ratios)
    partials = [
        (2640.0, 1.00, 7.5),
        (5295.0, 0.45, 11.0),
        (7180.0, 0.22, 16.0),
        (3980.0, 0.18, 13.5),
    ]
    for i in range(n):
        t = i / SAMPLE_RATE
        # Soft hammer strike at t=0
        hammer = rng.uniform(-1.0, 1.0) * math.exp(-t * 480.0) * 0.45
        bell = 0.0
        for freq, amp, decay in partials:
            bell += amp * math.sin(2.0 * math.pi * freq * t) * math.exp(-t * decay)
        # Gentle attack envelope (1.5 ms) to avoid DC pop
        attack = min(1.0, t / 0.0015)
        out[i] = attack * (hammer + 0.65 * bell)
    return out


def main() -> None:
    repo_root = Path(__file__).resolve().parent.parent
    sounds_dir = repo_root / "iKeyboardExtension" / "Sounds"

    assets = {
        "click_1.wav": make_key_click(seed=11, pitch_shift=0.97, body_freq=275.0),
        "click_2.wav": make_key_click(seed=23, pitch_shift=1.02, body_freq=295.0),
        "click_3.wav": make_key_click(seed=37, pitch_shift=1.06, body_freq=260.0),
        "space_clunk.wav": make_space_clunk(),
        "backspace_tick.wav": make_backspace_tick(),
        "return_ding.wav": make_carriage_ding(),
    }

    total_bytes = 0
    for name, samples in assets.items():
        target = sounds_dir / name
        write_wav(target, samples)
        size = os.path.getsize(target)
        total_bytes += size
        print(f"Generated {target.relative_to(repo_root)} ({size:,} bytes)")

    print(f"Total audio assets size: {total_bytes:,} bytes ({total_bytes / 1024:.1f} KB)")


if __name__ == "__main__":
    main()
