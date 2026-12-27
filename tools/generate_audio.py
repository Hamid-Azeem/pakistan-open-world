#!/usr/bin/env python3
"""
Synthesizes 100% offline, royalty-free Pakistani vehicle horns, engine loops,
Karachi & Islamabad city ambient soundscapes, monsoon rain, and gameplay SFX
as compact 22050 Hz mono 16-bit WAV files under assets/audio/.
"""

import math
import os
import random
import struct
import wave

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
AUDIO_DIR = os.path.join(ROOT, "assets", "audio")
os.makedirs(AUDIO_DIR, exist_ok=True)

SR = 22050


def save_wav(filename: str, samples):
    path = os.path.join(AUDIO_DIR, filename)
    with wave.open(path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        buf = bytearray()
        for s in samples:
            v = max(-1.0, min(1.0, s))
            buf += struct.pack("<h", int(v * 32767.0))
        wf.writeframes(buf)


def env_ad(t, dur, a=0.015, r=0.05):
    e = 1.0
    if t < a and a > 0:
        e *= t / a
    if t > dur - r and r > 0:
        e *= max(0.0, (dur - t) / r)
    return e


def make_horn_car():
    """Dual-tone Pakistani car horn (420Hz + 525Hz)."""
    dur = 0.55
    n = int(SR * dur)
    out = []
    for i in range(n):
        t = i / SR
        e = env_ad(t, dur, 0.02, 0.08)
        s = (
            0.45 * math.sin(2 * math.pi * 420.0 * t)
            + 0.40 * math.sin(2 * math.pi * 525.0 * t)
            + 0.16 * math.sin(2 * math.pi * 840.0 * t)
            + 0.10 * math.sin(2 * math.pi * 1050.0 * t)
        )
        # Soft saturation for brassy car horn warmth
        out.append(math.tanh(s * 1.45) * 0.62 * e)
    save_wav("horn_car.wav", out)


def make_horn_bus():
    """Iconic Pakistani festive musical bus/truck air horn melody!"""
    notes = [
        (587.3, 0.11), (659.3, 0.11), (784.0, 0.14),
        (659.3, 0.10), (784.0, 0.12), (880.0, 0.28),
    ]
    out = []
    for freq, dur in notes:
        n = int(SR * dur)
        for i in range(n):
            t = i / SR
            e = env_ad(t, dur, 0.012, 0.03)
            s = (
                0.55 * math.sin(2 * math.pi * freq * t)
                + 0.28 * math.sin(2 * math.pi * freq * 2.0 * t)
                + 0.16 * math.sin(2 * math.pi * freq * 3.0 * t)
            )
            out.append(math.tanh(s * 1.6) * 0.6 * e)
    save_wav("horn_bus.wav", out)


def make_horn_rickshaw():
    """Classic sharp double-beep auto-rickshaw / CD 70 horn."""
    out = []
    for beep in range(2):
        dur = 0.14
        for i in range(int(SR * dur)):
            t = i / SR
            e = env_ad(t, dur, 0.008, 0.025)
            s = 0.55 * math.sin(2 * math.pi * 680.0 * t) + 0.35 * math.sin(2 * math.pi * 1360.0 * t)
            out.append(math.tanh(s * 1.7) * 0.55 * e)
        if beep == 0:
            out.extend([0.0] * int(SR * 0.07))
    save_wav("horn_rickshaw.wav", out)


def make_engine_car():
    """Seamless loopable warm car engine hum (integer cycle count for click-free loop)."""
    dur = 1.0
    n = int(SR * dur)
    out = []
    rng = random.Random(11)
    for i in range(n):
        t = i / SR
        s = (
            0.38 * math.sin(2 * math.pi * 48.0 * t)
            + 0.26 * math.sin(2 * math.pi * 96.0 * t)
            + 0.15 * math.sin(2 * math.pi * 144.0 * t)
            + 0.08 * math.sin(2 * math.pi * 192.0 * t)
            + 0.04 * (rng.random() * 2.0 - 1.0)
        )
        out.append(math.tanh(s * 1.2) * 0.35)
    save_wav("engine_car.wav", out)


def make_engine_bike():
    """Seamless loopable Honda CD 70 / rickshaw crisp thumper."""
    dur = 1.0
    n = int(SR * dur)
    out = []
    for i in range(n):
        t = i / SR
        pulse = 0.5 + 0.5 * math.sin(2 * math.pi * 24.0 * t)
        s = (
            0.42 * math.sin(2 * math.pi * 72.0 * t)
            + 0.30 * math.sin(2 * math.pi * 144.0 * t)
            + 0.20 * math.sin(2 * math.pi * 216.0 * t)
        ) * (0.55 + 0.45 * pulse)
        out.append(math.tanh(s * 1.4) * 0.34)
    save_wav("engine_bike.wav", out)


def make_ambient_karachi():
    """Seamless 4s Karachi ambience: coastal breeze + low city traffic hum."""
    dur = 4.0
    n = int(SR * dur)
    rng = random.Random(77)
    out = []
    lp = 0.0
    lp2 = 0.0
    for i in range(n):
        t = i / SR
        wn = rng.random() * 2.0 - 1.0
        lp = lp * 0.94 + wn * 0.06
        lp2 = lp2 * 0.985 + wn * 0.015
        wave_swell = 0.55 + 0.45 * math.sin(2 * math.pi * 0.25 * t)
        city_hum = 0.05 * math.sin(2 * math.pi * 62.0 * t) + 0.03 * math.sin(2 * math.pi * 93.0 * t)
        sample = lp * 0.38 * wave_swell + lp2 * 0.55 + city_hum
        out.append(sample * 0.55)
    # Crossfade ends for seamless loop
    fade = int(SR * 0.2)
    for k in range(fade):
        a = k / float(fade)
        out[k] = out[k] * a + out[n - fade + k] * (1.0 - a)
    save_wav("ambient_karachi.wav", out[: n - fade])


def make_ambient_islamabad():
    """Seamless 4s Islamabad ambience: gentle Margalla breeze + soft birdsong chirps."""
    dur = 4.0
    n = int(SR * dur)
    rng = random.Random(88)
    out = []
    lp = 0.0
    chirps = [(0.6, 2650.0), (1.1, 3100.0), (2.3, 2850.0), (3.1, 3300.0)]
    for i in range(n):
        t = i / SR
        wn = rng.random() * 2.0 - 1.0
        lp = lp * 0.96 + wn * 0.04
        breeze = lp * (0.28 + 0.14 * math.sin(2 * math.pi * 0.25 * t))
        bird = 0.0
        for ct, cf in chirps:
            dt = t - ct
            if 0.0 <= dt <= 0.18:
                be = math.sin(math.pi * dt / 0.18)
                f = cf + 480.0 * math.sin(dt * 42.0)
                bird += 0.08 * be * math.sin(2 * math.pi * f * dt)
        out.append((breeze + bird) * 0.65)
    fade = int(SR * 0.2)
    for k in range(fade):
        a = k / float(fade)
        out[k] = out[k] * a + out[n - fade + k] * (1.0 - a)
    save_wav("ambient_islamabad.wav", out[: n - fade])


def make_ambient_rain():
    dur = 3.0
    n = int(SR * dur)
    rng = random.Random(99)
    out = []
    lp = 0.0
    for i in range(n):
        wn = rng.random() * 2.0 - 1.0
        lp = lp * 0.72 + wn * 0.28
        out.append(lp * 0.28)
    save_wav("ambient_rain.wav", out)


def make_sfx():
    rng = random.Random(55)
    # Footstep
    n = int(SR * 0.09)
    lp = 0.0
    step = []
    for i in range(n):
        t = i / SR
        lp = lp * 0.8 + (rng.random() * 2 - 1) * 0.2
        step.append(lp * math.exp(-t * 36.0) * 0.55)
    save_wav("sfx_step.wav", step)

    # Door clunk
    n = int(SR * 0.18)
    door = []
    for i in range(n):
        t = i / SR
        s = math.sin(2 * math.pi * (140.0 - 70.0 * t) * t) * math.exp(-t * 22.0)
        door.append(s * 0.65)
    save_wav("sfx_door.wav", door)

    # Crash thud
    n = int(SR * 0.32)
    lp = 0.0
    crash = []
    for i in range(n):
        t = i / SR
        lp = lp * 0.84 + (rng.random() * 2 - 1) * 0.16
        thump = math.sin(2 * math.pi * (95.0 - 50.0 * t) * t)
        crash.append((lp * 0.65 + thump * 0.55) * math.exp(-t * 10.0) * 0.75)
    save_wav("sfx_crash.wav", crash)

    # Cash / PKR reward chime
    cash = []
    for freq, dur in [(880.0, 0.08), (1318.5, 0.18)]:
        for i in range(int(SR * dur)):
            t = i / SR
            cash.append(math.sin(2 * math.pi * freq * t) * math.exp(-t * 12.0) * 0.5)
    save_wav("sfx_cash.wav", cash)

    # Mission start (Eastern Yaman/Bilawal inspired chime)
    ms = []
    for freq, dur in [(440.0, 0.09), (554.4, 0.09), (659.3, 0.11), (880.0, 0.24)]:
        for i in range(int(SR * dur)):
            t = i / SR
            s = 0.7 * math.sin(2 * math.pi * freq * t) + 0.25 * math.sin(2 * math.pi * freq * 2.0 * t)
            ms.append(s * math.exp(-t * 6.5) * 0.48)
    save_wav("sfx_mission_start.wav", ms)

    # Mission complete fanfare
    mc = []
    for freq, dur in [(523.3, 0.10), (659.3, 0.10), (784.0, 0.12), (1046.5, 0.34)]:
        for i in range(int(SR * dur)):
            t = i / SR
            s = (
                0.65 * math.sin(2 * math.pi * freq * t)
                + 0.25 * math.sin(2 * math.pi * freq * 1.5 * t)
                + 0.15 * math.sin(2 * math.pi * freq * 2.0 * t)
            )
            mc.append(s * math.exp(-t * 4.5) * 0.52)
    save_wav("sfx_mission_complete.wav", mc)

    # UI click
    click = []
    for i in range(int(SR * 0.045)):
        t = i / SR
        click.append(math.sin(2 * math.pi * 1100.0 * t) * math.exp(-t * 75.0) * 0.42)
    save_wav("sfx_ui_click.wav", click)

    # Interact greeting chime
    inter = []
    for freq, dur in [(587.3, 0.07), (784.0, 0.12)]:
        for i in range(int(SR * dur)):
            t = i / SR
            inter.append(math.sin(2 * math.pi * freq * t) * math.exp(-t * 16.0) * 0.45)
    save_wav("sfx_interact.wav", inter)

    # Refuel glug
    ref = []
    for i in range(int(SR * 0.45)):
        t = i / SR
        f = 260.0 + 180.0 * math.sin(2 * math.pi * 8.0 * t) + 220.0 * t
        ref.append(math.sin(2 * math.pi * f * t) * env_ad(t, 0.45, 0.02, 0.06) * 0.45)
    save_wav("sfx_refuel.wav", ref)


if __name__ == "__main__":
    make_horn_car()
    make_horn_bus()
    make_horn_rickshaw()
    make_engine_car()
    make_engine_bike()
    make_ambient_karachi()
    make_ambient_islamabad()
    make_ambient_rain()
    make_sfx()
    print(f"Generated {len(os.listdir(AUDIO_DIR))} synthesized offline WAV audio assets!")
