#!/usr/bin/env python3
"""
Next-Gen Offline Pakistani Audio Synthesizer for Pakistan Open World v2.0.
Synthesizes horns, multi-vehicle engines, tire screech, gear shifts, turn
indicator clicks, Rescue 1122 ambulance siren, spatial bazaar/ocean/construction
ambience, shop door chime, and gameplay SFX as clean 22050 Hz WAVs.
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


def crossfade_loop(samples, fade_s=0.2):
    fade = min(int(SR * fade_s), len(samples) // 4)
    n = len(samples)
    for k in range(fade):
        a = k / float(fade)
        samples[k] = samples[k] * a + samples[n - fade + k] * (1.0 - a)
    return samples[: n - fade]


def make_all_audio():
    rng = random.Random(2026)

    # 1. Horns (car, musical Pakistani bus/truck, sharp rickshaw/bike)
    out = []
    dur = 0.55
    for i in range(int(SR * dur)):
        t = i / SR
        e = env_ad(t, dur, 0.02, 0.08)
        s = 0.45 * math.sin(2 * math.pi * 420 * t) + 0.40 * math.sin(2 * math.pi * 525 * t) + 0.16 * math.sin(2 * math.pi * 840 * t)
        out.append(math.tanh(s * 1.45) * 0.62 * e)
    save_wav("horn_car.wav", out)

    notes = [(587.3, 0.11), (659.3, 0.11), (784.0, 0.14), (659.3, 0.10), (784.0, 0.12), (880.0, 0.28)]
    out = []
    for freq, d in notes:
        for i in range(int(SR * d)):
            t = i / SR
            e = env_ad(t, d, 0.012, 0.03)
            s = 0.55 * math.sin(2 * math.pi * freq * t) + 0.28 * math.sin(2 * math.pi * freq * 2 * t) + 0.16 * math.sin(2 * math.pi * freq * 3 * t)
            out.append(math.tanh(s * 1.6) * 0.60 * e)
    save_wav("horn_bus.wav", out)

    out = []
    for beep in range(2):
        d = 0.14
        for i in range(int(SR * d)):
            t = i / SR
            e = env_ad(t, d, 0.008, 0.025)
            s = 0.55 * math.sin(2 * math.pi * 680 * t) + 0.35 * math.sin(2 * math.pi * 1360 * t)
            out.append(math.tanh(s * 1.7) * 0.55 * e)
        if beep == 0:
            out.extend([0.0] * int(SR * 0.07))
    save_wav("horn_rickshaw.wav", out)

    # 2. Seamless engines: car, bike, heavy diesel truck/bus
    out = []
    for i in range(SR):
        t = i / SR
        s = (0.38 * math.sin(2 * math.pi * 50 * t) + 0.26 * math.sin(2 * math.pi * 100 * t)
             + 0.15 * math.sin(2 * math.pi * 150 * t) + 0.08 * math.sin(2 * math.pi * 200 * t)
             + 0.04 * (rng.random() * 2 - 1))
        out.append(math.tanh(s * 1.25) * 0.36)
    save_wav("engine_car.wav", out)

    out = []
    for i in range(SR):
        t = i / SR
        pulse = 0.55 + 0.45 * math.sin(2 * math.pi * 26 * t)
        s = (0.42 * math.sin(2 * math.pi * 74 * t) + 0.30 * math.sin(2 * math.pi * 148 * t) + 0.20 * math.sin(2 * math.pi * 222 * t)) * pulse
        out.append(math.tanh(s * 1.45) * 0.35)
    save_wav("engine_bike.wav", out)

    out = []
    for i in range(SR):
        t = i / SR
        chug = 0.6 + 0.4 * math.sin(2 * math.pi * 16 * t)
        s = (0.48 * math.sin(2 * math.pi * 36 * t) + 0.32 * math.sin(2 * math.pi * 72 * t)
             + 0.18 * math.sin(2 * math.pi * 108 * t) + 0.07 * (rng.random() * 2 - 1)) * chug
        out.append(math.tanh(s * 1.5) * 0.42)
    save_wav("engine_heavy.wav", out)

    # 3. Tire screech / rubber drift loop!
    out = []
    for i in range(int(SR * 1.4)):
        t = i / SR
        vib = 1.0 + 0.03 * math.sin(2 * math.pi * 19 * t)
        s = (0.35 * math.sin(2 * math.pi * 1480 * vib * t)
             + 0.25 * math.sin(2 * math.pi * 2120 * vib * t)
             + 0.18 * (rng.random() * 2 - 1))
        out.append(math.tanh(s * 1.2) * 0.28)
    save_wav("tire_screech.wav", crossfade_loop(out, 0.15))

    # 4. Rescue 1122 / Edhi Pakistani Ambulance Hi-Lo Siren loop!
    out = []
    for i in range(int(SR * 1.2)):
        t = i / SR
        freq = 780.0 if (t < 0.6) else 610.0
        s = 0.55 * math.sin(2 * math.pi * freq * t) + 0.25 * math.sin(2 * math.pi * freq * 2 * t)
        out.append(math.tanh(s * 1.3) * 0.45)
    save_wav("siren_1122.wav", out)

    # 5. Gear shift & Turn Indicator Relay Click
    out = []
    lp = 0.0
    for i in range(int(SR * 0.14)):
        t = i / SR
        lp = lp * 0.82 + (rng.random() * 2 - 1) * 0.18
        th = math.sin(2 * math.pi * (160 - 65 * t) * t)
        out.append((lp * 0.45 + th * 0.45) * math.exp(-t * 24.0) * 0.55)
    save_wav("sfx_gear_shift.wav", out)

    out = []
    for i in range(int(SR * 0.035)):
        t = i / SR
        out.append(math.sin(2 * math.pi * 1750 * t) * math.exp(-t * 110.0) * 0.40)
    save_wav("sfx_indicator.wav", out)

    # 6. Environmental & Spatial 3D Ambient Loops
    # Karachi coastal city hum
    out, lp, lp2 = [], 0.0, 0.0
    for i in range(int(SR * 4.0)):
        t = i / SR
        wn = rng.random() * 2 - 1
        lp = lp * 0.94 + wn * 0.06
        lp2 = lp2 * 0.985 + wn * 0.015
        sw = 0.55 + 0.45 * math.sin(2 * math.pi * 0.25 * t)
        out.append((lp * 0.36 * sw + lp2 * 0.55 + 0.05 * math.sin(2 * math.pi * 62 * t)) * 0.55)
    save_wav("ambient_karachi.wav", crossfade_loop(out, 0.22))

    # Islamabad Margalla breeze + birdsong
    out, lp = [], 0.0
    chirps = [(0.55, 2680), (1.05, 3140), (2.25, 2860), (3.05, 3320)]
    for i in range(int(SR * 4.0)):
        t = i / SR
        lp = lp * 0.96 + (rng.random() * 2 - 1) * 0.04
        breeze = lp * (0.28 + 0.14 * math.sin(2 * math.pi * 0.25 * t))
        bird = 0.0
        for ct, cf in chirps:
            dt = t - ct
            if 0.0 <= dt <= 0.18:
                be = math.sin(math.pi * dt / 0.18)
                bird += 0.08 * be * math.sin(2 * math.pi * (cf + 480 * math.sin(dt * 42)) * dt)
        out.append((breeze + bird) * 0.65)
    save_wav("ambient_islamabad.wav", crossfade_loop(out, 0.22))

    # Monsoon rain
    out, lp = [], 0.0
    for i in range(int(SR * 3.0)):
        lp = lp * 0.72 + (rng.random() * 2 - 1) * 0.28
        out.append(lp * 0.30)
    save_wav("ambient_rain.wav", crossfade_loop(out, 0.18))

    # Spatial 3D Bazaar Market Ambience (warm crowd murmur + metallic chai cup clinks!)
    out, lp = [], 0.0
    clinks = [0.45, 1.35, 2.20, 3.10]
    for i in range(int(SR * 3.8)):
        t = i / SR
        wn = rng.random() * 2 - 1
        lp = lp * 0.90 + wn * 0.10
        murmur = lp * (0.45 + 0.25 * math.sin(2 * math.pi * 1.3 * t) + 0.15 * math.sin(2 * math.pi * 3.1 * t))
        clink = 0.0
        for ct in clinks:
            dt = t - ct
            if 0.0 <= dt <= 0.14:
                clink += 0.16 * math.sin(2 * math.pi * 2420 * dt) * math.exp(-dt * 28.0)
        out.append((murmur + clink) * 0.65)
    save_wav("ambient_bazaar.wav", crossfade_loop(out, 0.22))

    # Spatial 3D Ocean Surf Waves (Sea View / Port Grand)
    out, lp = [], 0.0
    for i in range(int(SR * 4.5)):
        t = i / SR
        lp = lp * 0.88 + (rng.random() * 2 - 1) * 0.12
        swell = 0.30 + 0.70 * (0.5 + 0.5 * math.sin(2 * math.pi * 0.22 * t)) ** 1.6
        out.append(lp * swell * 0.62)
    save_wav("ambient_ocean.wav", crossfade_loop(out, 0.25))

    # Spatial 3D Distant Construction Hammering
    out = []
    hits = [0.3, 0.95, 1.6, 2.65]
    for i in range(int(SR * 3.5)):
        t = i / SR
        s = 0.04 * math.sin(2 * math.pi * 78 * t)
        for ht in hits:
            dt = t - ht
            if 0.0 <= dt <= 0.22:
                s += 0.35 * (math.sin(2 * math.pi * 540 * dt) + 0.5 * math.sin(2 * math.pi * 1120 * dt)) * math.exp(-dt * 18.0)
        out.append(s * 0.6)
    save_wav("ambient_construction.wav", crossfade_loop(out, 0.15))

    # 7. Gameplay SFX (Footstep, Car Door, Shop Bell Door, Crash, Cash, Missions, UI, Interact, Refuel, Sit)
    lp, step = 0.0, []
    for i in range(int(SR * 0.09)):
        t = i / SR
        lp = lp * 0.8 + (rng.random() * 2 - 1) * 0.2
        step.append(lp * math.exp(-t * 36.0) * 0.55)
    save_wav("sfx_step.wav", step)

    save_wav("sfx_door.wav", [math.sin(2 * math.pi * (140 - 70 * (i / SR)) * (i / SR)) * math.exp(-(i / SR) * 22.0) * 0.65 for i in range(int(SR * 0.18))])

    # Shop / Restaurant entrance brass chime bell!
    bell = []
    for freq, d in [(1046.5, 0.12), (1318.5, 0.28)]:
        for i in range(int(SR * d)):
            t = i / SR
            bell.append((0.7 * math.sin(2 * math.pi * freq * t) + 0.3 * math.sin(2 * math.pi * freq * 2.0 * t)) * math.exp(-t * 9.0) * 0.48)
    save_wav("sfx_door_shop.wav", bell)

    lp, crash = 0.0, []
    for i in range(int(SR * 0.35)):
        t = i / SR
        lp = lp * 0.84 + (rng.random() * 2 - 1) * 0.16
        crash.append((lp * 0.65 + math.sin(2 * math.pi * (95 - 50 * t) * t) * 0.55) * math.exp(-t * 9.5) * 0.78)
    save_wav("sfx_crash.wav", crash)

    cash = []
    for freq, d in [(880.0, 0.08), (1318.5, 0.18)]:
        for i in range(int(SR * d)):
            t = i / SR
            cash.append(math.sin(2 * math.pi * freq * t) * math.exp(-t * 12.0) * 0.50)
    save_wav("sfx_cash.wav", cash)

    ms = []
    for freq, d in [(440.0, 0.09), (554.4, 0.09), (659.3, 0.11), (880.0, 0.24)]:
        for i in range(int(SR * d)):
            t = i / SR
            ms.append((0.7 * math.sin(2 * math.pi * freq * t) + 0.25 * math.sin(2 * math.pi * freq * 2 * t)) * math.exp(-t * 6.5) * 0.48)
    save_wav("sfx_mission_start.wav", ms)

    mc = []
    for freq, d in [(523.3, 0.10), (659.3, 0.10), (784.0, 0.12), (1046.5, 0.34)]:
        for i in range(int(SR * d)):
            t = i / SR
            mc.append((0.65 * math.sin(2 * math.pi * freq * t) + 0.25 * math.sin(2 * math.pi * freq * 1.5 * t) + 0.15 * math.sin(2 * math.pi * freq * 2 * t)) * math.exp(-t * 4.5) * 0.52)
    save_wav("sfx_mission_complete.wav", mc)

    save_wav("sfx_ui_click.wav", [math.sin(2 * math.pi * 1100 * (i / SR)) * math.exp(-(i / SR) * 75.0) * 0.42 for i in range(int(SR * 0.045))])

    inter = []
    for freq, d in [(587.3, 0.07), (784.0, 0.12)]:
        for i in range(int(SR * d)):
            t = i / SR
            inter.append(math.sin(2 * math.pi * freq * t) * math.exp(-t * 16.0) * 0.45)
    save_wav("sfx_interact.wav", inter)

    save_wav("sfx_refuel.wav", [math.sin(2 * math.pi * (260 + 180 * math.sin(2 * math.pi * 8 * (i / SR)) + 220 * (i / SR)) * (i / SR)) * env_ad(i / SR, 0.45, 0.02, 0.06) * 0.45 for i in range(int(SR * 0.45))])

    print(f"Generated {len([f for f in os.listdir(AUDIO_DIR) if f.endswith('.wav')])} WAV audio files!")


if __name__ == "__main__":
    make_all_audio()
