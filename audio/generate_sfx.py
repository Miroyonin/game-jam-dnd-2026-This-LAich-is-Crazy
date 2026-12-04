"""8-bit SFX generator in Magic8bitPlug2 / NES APU style for contract_branch."""

from pathlib import Path
import math
import os
import struct
import wave

SAMPLE_RATE = 44100


def pulse(phase: float, duty: float = 0.5) -> float:
    """Rectangular wave oscillator with configurable duty cycle (0.125, 0.25, 0.50)."""
    return 1.0 if (phase % 1.0) < duty else -1.0


def triangle_4bit(phase: float) -> float:
    """Stepped 4-bit triangle wave (16 quantized levels per half-cycle)."""
    idx = int((phase % 1.0) * 32.0) % 32
    level = idx if idx < 16 else (31 - idx)
    return (level / 7.5) - 1.0


class LfsrNoise:
    """Deterministic 15-bit LFSR noise generator with adjustable clock frequency."""

    def __init__(self, seed: int = 0x5A3D, short_mode: bool = False) -> None:
        self.reg = (seed & 0x7FFF) or 1
        self.short_mode = short_mode
        self.acc = 0.0
        self.current = 1.0

    def sample(self, clock_hz: float) -> float:
        self.acc += max(1.0, clock_hz) / SAMPLE_RATE
        while self.acc >= 1.0:
            self.acc -= 1.0
            tap = 6 if self.short_mode else 1
            fb = (self.reg & 1) ^ ((self.reg >> tap) & 1)
            self.reg = (self.reg >> 1) | (fb << 14)
            self.current = 1.0 if (self.reg & 1) else -1.0
        return self.current


def lerp(a: float, b: float, t: float) -> float:
    return a + (b - a) * t


def exp_env(t: float, decay: float) -> float:
    return math.exp(-decay * t)


def finalize(
    samples: list[float],
    fade_in_ms: float = 3.0,
    fade_out_ms: float = 10.0,
    target_peak: float = 0.72,
) -> list[int]:
    """Apply fade-in/fade-out envelopes and normalize peak into [0.65, 0.80]."""
    n = len(samples)
    if n == 0:
        return []

    fi = min(n // 3, max(1, int(SAMPLE_RATE * fade_in_ms / 1000.0)))
    fo = min(n // 2, max(1, int(SAMPLE_RATE * fade_out_ms / 1000.0)))

    shaped = list(samples)
    for i in range(fi):
        shaped[i] *= i / float(fi)
    for i in range(fo):
        shaped[n - 1 - i] *= i / float(fo)

    peak = max(abs(x) for x in shaped)
    scale = (target_peak / peak) if peak > 1e-9 else 0.0
    max_int = 32767
    return [max(-max_int, min(max_int, int(round(x * scale * max_int)))) for x in shaped]


def write_wav(path: Path, pcm: list[int]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(os.fspath(path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SAMPLE_RATE)
        wf.writeframes(struct.pack(f"<{len(pcm)}h", *pcm))


def gen_step() -> list[int]:
    """sfx_step (~45 ms): soft step click (triangle_4bit 240->110 Hz + short high-rate LFSR)."""
    dur = 0.045
    n = int(SAMPLE_RATE * dur)
    noise = LfsrNoise(0x1357)
    phase = 0.0
    out: list[float] = []
    for i in range(n):
        t = i / SAMPLE_RATE
        u = i / max(1, n - 1)
        freq = lerp(240.0, 110.0, u)
        phase += freq / SAMPLE_RATE
        tri = triangle_4bit(phase) * exp_env(u, 4.2)
        click = noise.sample(11000.0) * exp_env(u, 14.0) * 0.35
        out.append(tri * 0.85 + click)
    return finalize(out, fade_in_ms=2.0, fade_out_ms=8.0, target_peak=0.68)


def gen_bump() -> list[int]:
    """sfx_bump (~95 ms): dull bump (triangle_4bit 145->62 Hz + low LFSR thud)."""
    dur = 0.095
    n = int(SAMPLE_RATE * dur)
    noise = LfsrNoise(0x2468)
    phase = 0.0
    out: list[float] = []
    for i in range(n):
        u = i / max(1, n - 1)
        freq = lerp(145.0, 62.0, u ** 0.7)
        phase += freq / SAMPLE_RATE
        tri = triangle_4bit(phase) * exp_env(u, 3.2)
        thud = noise.sample(lerp(2800.0, 900.0, u)) * exp_env(u, 6.5) * 0.45
        out.append(tri * 0.80 + thud)
    return finalize(out, fade_in_ms=2.5, fade_out_ms=10.0, target_peak=0.72)


def gen_telegraph() -> list[int]:
    """sfx_telegraph (~115 ms): yellow telegraph double tick (pulse 25% 523->784 Hz)."""
    dur = 0.115
    n = int(SAMPLE_RATE * dur)
    phase = 0.0
    out: list[float] = []
    for i in range(n):
        u = i / max(1, n - 1)
        if u < 0.42:
            freq = 523.25
            env = exp_env(u / 0.42, 4.0)
        elif u < 0.50:
            freq = 523.25
            env = 0.0
        else:
            freq = 783.99
            env = exp_env((u - 0.50) / 0.50, 3.2)
        phase += freq / SAMPLE_RATE
        out.append(pulse(phase, 0.25) * env)
    return finalize(out, fade_in_ms=2.0, fade_out_ms=8.0, target_peak=0.70)


def gen_swap() -> list[int]:
    """sfx_swap (~145 ms): Lich swap blocks (pulse 50% 330->660->440 Hz + micro-noise)."""
    dur = 0.145
    n = int(SAMPLE_RATE * dur)
    noise = LfsrNoise(0x3141)
    phase = 0.0
    out: list[float] = []
    notes = (329.63, 659.25, 440.0)
    for i in range(n):
        u = i / max(1, n - 1)
        seg = min(2, int(u * 3.0))
        freq = notes[seg]
        phase += freq / SAMPLE_RATE
        p = pulse(phase, 0.50) * exp_env(u, 1.8)
        nz = noise.sample(6400.0) * exp_env(u, 8.0) * 0.22
        out.append(p * 0.85 + nz)
    return finalize(out, fade_in_ms=2.5, fade_out_ms=10.0, target_peak=0.72)


def gen_tree_push() -> list[int]:
    """sfx_tree_push (~185 ms): tree slide/push (low LFSR noise sweep + triangle_4bit 190->85 Hz)."""
    dur = 0.185
    n = int(SAMPLE_RATE * dur)
    noise = LfsrNoise(0x7721)
    phase = 0.0
    out: list[float] = []
    for i in range(n):
        u = i / max(1, n - 1)
        freq = lerp(190.0, 85.0, u)
        phase += freq / SAMPLE_RATE
        tri = triangle_4bit(phase) * exp_env(u, 1.9)
        nz = noise.sample(lerp(3200.0, 1100.0, u)) * exp_env(u, 2.6) * 0.55
        out.append(tri * 0.70 + nz)
    return finalize(out, fade_in_ms=3.5, fade_out_ms=14.0, target_peak=0.74)


def gen_summon() -> list[int]:
    """sfx_summon (~215 ms): enemy summon (pulse 12.5% 587->440->293 Hz + shimmering LFSR)."""
    dur = 0.215
    n = int(SAMPLE_RATE * dur)
    noise = LfsrNoise(0x6C4E, short_mode=True)
    phase = 0.0
    out: list[float] = []
    notes = (587.33, 440.0, 293.66)
    for i in range(n):
        u = i / max(1, n - 1)
        seg = min(2, int(u * 3.0))
        freq = notes[seg]
        phase += freq / SAMPLE_RATE
        p = pulse(phase, 0.125) * exp_env(u, 1.4)
        shimmer = noise.sample(lerp(4800.0, 2200.0, u)) * (0.28 * (0.5 + 0.5 * math.sin(u * math.pi * 12.0)))
        out.append(p * 0.80 + shimmer)
    return finalize(out, fade_in_ms=3.5, fade_out_ms=14.0, target_peak=0.73)


def gen_dodge() -> list[int]:
    """sfx_dodge (~115 ms): CLOSE_CALL dodge (airy high-LFSR whoosh + triangle_4bit 880->1175 Hz)."""
    dur = 0.115
    n = int(SAMPLE_RATE * dur)
    noise = LfsrNoise(0x1F2E)
    phase = 0.0
    out: list[float] = []
    for i in range(n):
        u = i / max(1, n - 1)
        freq = lerp(880.0, 1174.66, u)
        phase += freq / SAMPLE_RATE
        whoosh = noise.sample(lerp(16000.0, 7500.0, u)) * math.sin(u * math.pi) * 0.55
        glint = triangle_4bit(phase) * exp_env(max(0.0, u - 0.2), 3.0) * 0.65
        out.append(whoosh + glint)
    return finalize(out, fade_in_ms=2.5, fade_out_ms=9.0, target_peak=0.71)


def gen_counterplay() -> list[int]:
    """sfx_counterplay (~155 ms): swap/summon blocked (pulse 25% 2-note accent 659->988 Hz)."""
    dur = 0.155
    n = int(SAMPLE_RATE * dur)
    phase = 0.0
    out: list[float] = []
    for i in range(n):
        u = i / max(1, n - 1)
        if u < 0.42:
            freq = 659.25
            env = exp_env(u / 0.42, 2.2)
        else:
            freq = 987.77
            env = exp_env((u - 0.42) / 0.58, 2.0)
        phase += freq / SAMPLE_RATE
        out.append(pulse(phase, 0.25) * env)
    return finalize(out, fade_in_ms=2.5, fade_out_ms=10.0, target_peak=0.74)


def gen_enemy_hit() -> list[int]:
    """sfx_enemy_hit (~125 ms): hit enemy (mid LFSR punch + pulse 50% 310->115 Hz)."""
    dur = 0.125
    n = int(SAMPLE_RATE * dur)
    noise = LfsrNoise(0x4D2A)
    phase = 0.0
    out: list[float] = []
    for i in range(n):
        u = i / max(1, n - 1)
        freq = lerp(310.0, 115.0, u ** 0.65)
        phase += freq / SAMPLE_RATE
        punch = noise.sample(lerp(6500.0, 2200.0, u)) * exp_env(u, 4.5) * 0.55
        body = pulse(phase, 0.50) * exp_env(u, 2.8) * 0.70
        out.append(punch + body)
    return finalize(out, fade_in_ms=2.0, fade_out_ms=10.0, target_peak=0.76)


def gen_enemy_kill() -> list[int]:
    """sfx_enemy_kill (~225 ms): kill enemy (short LFSR burst + pulse 25% 392->523->784 Hz)."""
    dur = 0.225
    n = int(SAMPLE_RATE * dur)
    noise = LfsrNoise(0x55AA)
    phase = 0.0
    out: list[float] = []
    notes = (392.0, 523.25, 783.99)
    for i in range(n):
        u = i / max(1, n - 1)
        burst = noise.sample(7500.0) * exp_env(u, 11.0) * 0.65
        if u < 0.20:
            p = 0.0
        else:
            arp_u = (u - 0.20) / 0.80
            seg = min(2, int(arp_u * 3.0))
            phase += notes[seg] / SAMPLE_RATE
            p = pulse(phase, 0.25) * exp_env(arp_u, 1.5) * 0.85
        out.append(burst + p)
    return finalize(out, fade_in_ms=2.0, fade_out_ms=12.0, target_peak=0.75)


def gen_player_hurt() -> list[int]:
    """sfx_player_hurt (~205 ms): player damage (harsh pulse 50% 220->82 Hz + gritty low-LFSR)."""
    dur = 0.205
    n = int(SAMPLE_RATE * dur)
    noise = LfsrNoise(0x3B91)
    phase = 0.0
    out: list[float] = []
    for i in range(n):
        u = i / max(1, n - 1)
        freq = lerp(220.0, 82.0, u ** 0.8)
        phase += freq / SAMPLE_RATE
        p = pulse(phase, 0.50) * exp_env(u, 2.0) * 0.75
        grit = noise.sample(lerp(2400.0, 850.0, u)) * exp_env(u, 2.5) * 0.55
        out.append(p + grit)
    return finalize(out, fade_in_ms=2.5, fade_out_ms=14.0, target_peak=0.77)


def gen_beacon_claim() -> list[int]:
    """sfx_beacon_claim (~215 ms): claim turquoise Beacon (triangle_4bit + pulse 25% 523->659->784 Hz)."""
    dur = 0.215
    n = int(SAMPLE_RATE * dur)
    phase = 0.0
    out: list[float] = []
    notes = (523.25, 659.25, 783.99)
    for i in range(n):
        u = i / max(1, n - 1)
        seg = min(2, int(u * 3.0))
        phase += notes[seg] / SAMPLE_RATE
        env = exp_env(u, 1.4)
        tone = (triangle_4bit(phase) * 0.55 + pulse(phase, 0.25) * 0.45) * env
        out.append(tone)
    return finalize(out, fade_in_ms=3.0, fade_out_ms=14.0, target_peak=0.73)


def gen_portal_open() -> list[int]:
    """sfx_portal_open (~305 ms): portal open/enter (4-note arpeggio 523->659->784->1047 Hz)."""
    dur = 0.305
    n = int(SAMPLE_RATE * dur)
    phase = 0.0
    out: list[float] = []
    notes = (523.25, 659.25, 783.99, 1046.50)
    for i in range(n):
        u = i / max(1, n - 1)
        seg = min(3, int(u * 4.0))
        phase += notes[seg] / SAMPLE_RATE
        env = exp_env(u, 1.1)
        tone = (pulse(phase, 0.25) * 0.48 + triangle_4bit(phase) * 0.52) * env
        out.append(tone)
    return finalize(out, fade_in_ms=3.5, fade_out_ms=15.0, target_peak=0.74)


def gen_sweep() -> list[int]:
    """sfx_sweep (~340 ms): Lich board sweep (long LFSR sweep + triangle_4bit 260->68 Hz)."""
    dur = 0.340
    n = int(SAMPLE_RATE * dur)
    noise = LfsrNoise(0x600D)
    phase = 0.0
    out: list[float] = []
    for i in range(n):
        u = i / max(1, n - 1)
        freq = lerp(260.0, 68.0, u ** 1.1)
        phase += freq / SAMPLE_RATE
        tri = triangle_4bit(phase) * exp_env(u, 1.6) * 0.55
        sweep = noise.sample(lerp(9500.0, 1200.0, u)) * math.sin(u * math.pi) * 0.65
        out.append(tri + sweep)
    return finalize(out, fade_in_ms=4.0, fade_out_ms=15.0, target_peak=0.75)


def gen_lich_voice_a() -> list[int]:
    """sfx_lich_voice_a (~50 ms): dry bony chiptune blip (triangle_4bit + pulse 0.25 at 245->210 Hz)."""
    dur = 0.050
    n = int(SAMPLE_RATE * dur)
    phase = 0.0
    out: list[float] = []
    for i in range(n):
        u = i / max(1, n - 1)
        freq = lerp(245.0, 210.0, u)
        phase += freq / SAMPLE_RATE
        env = exp_env(u, 3.6)
        tone = (triangle_4bit(phase) * 0.65 + pulse(phase, 0.25) * 0.35) * env
        out.append(tone)
    return finalize(out, fade_in_ms=2.5, fade_out_ms=10.0, target_peak=0.66)


def gen_lich_voice_b() -> list[int]:
    """sfx_lich_voice_b (~55 ms): deeper raspy Lich blip (triangle_4bit + pulse 0.50 at 195->165 Hz)."""
    dur = 0.055
    n = int(SAMPLE_RATE * dur)
    phase = 0.0
    out: list[float] = []
    for i in range(n):
        u = i / max(1, n - 1)
        freq = lerp(195.0, 165.0, u)
        phase += freq / SAMPLE_RATE
        env = exp_env(u, 3.3)
        tone = (triangle_4bit(phase) * 0.55 + pulse(phase, 0.50) * 0.45) * env
        out.append(tone)
    return finalize(out, fade_in_ms=2.5, fade_out_ms=10.0, target_peak=0.68)


def gen_hand_slam() -> list[int]:
    """sfx_hand_slam (~180 ms): heavy boss hand impact + low seismic rumble."""
    dur = 0.180
    n = int(SAMPLE_RATE * dur)
    phase = 0.0
    noise = LfsrNoise(0x55AA)
    out: list[float] = []
    for i in range(n):
        u = i / max(1, n - 1)
        freq = lerp(135.0, 42.0, u ** 0.7)
        phase += freq / SAMPLE_RATE
        thump = triangle_4bit(phase) * exp_env(u, 2.8) * 0.75
        burst = noise.sample(lerp(2400.0, 450.0, u)) * exp_env(u, 6.0) * 0.45
        out.append(thump + burst)
    return finalize(out, fade_in_ms=2.0, fade_out_ms=18.0, target_peak=0.88)


def gen_paper_tear() -> list[int]:
    """sfx_paper_tear (~160 ms): crisp filtered parchment rip."""
    dur = 0.160
    n = int(SAMPLE_RATE * dur)
    phase = 0.0
    noise = LfsrNoise(0x3C91)
    out: list[float] = []
    for i in range(n):
        u = i / max(1, n - 1)
        freq = lerp(680.0, 190.0, u)
        phase += freq / SAMPLE_RATE
        env = math.sin(min(1.0, u * 1.15) * math.pi) * exp_env(u, 1.5)
        rip = noise.sample(lerp(8200.0, 2900.0, u)) * env * 0.78
        snap = pulse(phase, 0.25) * exp_env(u, 5.5) * 0.28
        out.append(rip + snap)
    return finalize(out, fade_in_ms=2.0, fade_out_ms=12.0, target_peak=0.82)


def gen_lightning_jump() -> list[int]:
    """sfx_lightning_jump (~135 ms): crisp noise-based electric arc when Ricochet jumps."""
    dur = 0.135
    n = int(SAMPLE_RATE * dur)
    noise_hi = LfsrNoise(0x7E13)
    noise_lo = LfsrNoise(0x2B49)
    out: list[float] = []
    for i in range(n):
        u = i / max(1, n - 1)
        flicker = 0.65 + 0.35 * math.sin(u * 28.0 * math.pi)
        snap = noise_hi.sample(lerp(13500.0, 5200.0, u)) * exp_env(u, 4.2) * flicker * 0.72
        body = noise_lo.sample(lerp(3600.0, 1100.0, u)) * exp_env(u, 2.8) * 0.36
        out.append(snap + body)
    return finalize(out, fade_in_ms=1.5, fade_out_ms=14.0, target_peak=0.78)


def gen_lightning_hum() -> list[int]:
    """sfx_lightning_hum (~900 ms): subtle electric tension noise when hero is in lightning threat zone."""
    dur = 0.900
    n = int(SAMPLE_RATE * dur)
    noise_static = LfsrNoise(0x4F21)
    noise_crackle = LfsrNoise(0x9A07)
    phase = 0.0
    out: list[float] = []
    for i in range(n):
        u = i / max(1, n - 1)
        phase += 110.0 / SAMPLE_RATE
        buzz = (math.sin(phase * 2.0 * math.pi) * 0.18 + math.sin(phase * 4.0 * math.pi) * 0.10)
        static = noise_static.sample(6200.0) * 0.24
        spark_gate = 1.0 if (math.sin(u * 19.0 * math.pi) > 0.86) else 0.0
        crackle = noise_crackle.sample(12000.0) * spark_gate * 0.38
        out.append(buzz + static + crackle)
    return finalize(out, fade_in_ms=35.0, fade_out_ms=35.0, target_peak=0.45)


def gen_lightning_hit() -> list[int]:
    """sfx_lightning_hit (~260 ms): heavy noise-based electric strike on hero."""
    dur = 0.260
    n = int(SAMPLE_RATE * dur)
    noise_crack = LfsrNoise(0x6D35)
    noise_thunder = LfsrNoise(0x1C77)
    phase = 0.0
    out: list[float] = []
    for i in range(n):
        u = i / max(1, n - 1)
        freq = lerp(190.0, 44.0, u ** 0.65)
        phase += freq / SAMPLE_RATE
        crack = noise_crack.sample(lerp(15000.0, 3200.0, u)) * exp_env(u, 5.2) * 0.78
        rumble = noise_thunder.sample(lerp(1800.0, 360.0, u)) * exp_env(u, 2.2) * 0.48
        sub = triangle_4bit(phase) * exp_env(u, 3.0) * 0.42
        out.append(crack + rumble + sub)
    return finalize(out, fade_in_ms=1.5, fade_out_ms=22.0, target_peak=0.88)


def gen_card_pick() -> list[int]:
    """sfx_card_pick (~95 ms): soft muted parchment lift & settle."""
    dur = 0.095
    n = int(SAMPLE_RATE * dur)
    noise = LfsrNoise(0x219B)
    phase = 0.0
    out: list[float] = []
    for i in range(n):
        u = i / max(1, n - 1)
        phase += lerp(140.0, 82.0, u) / SAMPLE_RATE
        rustle = noise.sample(lerp(1600.0, 620.0, u)) * exp_env(u, 4.5) * 0.42
        thump = triangle_4bit(phase) * exp_env(u, 6.0) * 0.35
        out.append(rustle + thump)
    return finalize(out, fade_in_ms=2.5, fade_out_ms=14.0, target_peak=0.58)


def gen_look_up() -> list[int]:
    """sfx_look_up (~140 ms): quiet muted cloth/air shift when looking up at the Lich."""
    dur = 0.140
    n = int(SAMPLE_RATE * dur)
    noise = LfsrNoise(0x52C3)
    out: list[float] = []
    for i in range(n):
        u = i / max(1, n - 1)
        env = math.sin(u * math.pi) * exp_env(u, 1.2)
        whoosh = noise.sample(lerp(420.0, 980.0, u)) * env * 0.55
        out.append(whoosh)
    return finalize(out, fade_in_ms=8.0, fade_out_ms=20.0, target_peak=0.42)


def gen_lich_poke() -> list[int]:
    """sfx_lich_poke (~75 ms): dry muted bony tap when poking the Lich."""
    dur = 0.075
    n = int(SAMPLE_RATE * dur)
    noise = LfsrNoise(0x7A41)
    phase = 0.0
    out: list[float] = []
    for i in range(n):
        u = i / max(1, n - 1)
        phase += lerp(290.0, 125.0, u ** 0.7) / SAMPLE_RATE
        knock = triangle_4bit(phase) * exp_env(u, 7.5) * 0.65
        click = noise.sample(lerp(1900.0, 700.0, u)) * exp_env(u, 9.0) * 0.35
        out.append(knock + click)
    return finalize(out, fade_in_ms=1.5, fade_out_ms=12.0, target_peak=0.62)


def gen_blood_seal() -> list[int]:
    """sfx_blood_seal (~150 ms): low muted wax/blood seal thump."""
    dur = 0.150
    n = int(SAMPLE_RATE * dur)
    noise = LfsrNoise(0x3B8D)
    phase = 0.0
    out: list[float] = []
    for i in range(n):
        u = i / max(1, n - 1)
        phase += lerp(112.0, 52.0, u ** 0.8) / SAMPLE_RATE
        sub = triangle_4bit(phase) * exp_env(u, 3.6) * 0.68
        squelch = noise.sample(lerp(950.0, 320.0, u)) * exp_env(u, 5.2) * 0.36
        out.append(sub + squelch)
    return finalize(out, fade_in_ms=3.0, fade_out_ms=18.0, target_peak=0.66)


def gen_hero_fall() -> list[int]:
    """sfx_hero_fall (~950 ms): Undertale / Enter the Gungeon style falling pitch-drop square + wind noise."""
    dur = 0.950
    n = int(SAMPLE_RATE * dur)
    noise = LfsrNoise(0x8C53)
    phase = 0.0
    out: list[float] = []
    for i in range(n):
        u = i / max(1, n - 1)
        # Smooth downward retro pitch sweep (680 Hz -> 92 Hz) with slight vibrato
        base_freq = 680.0 * ((92.0 / 680.0) ** (u ** 0.88))
        vib = 1.0 + 0.018 * math.sin(u * 26.0 * math.pi)
        phase += (base_freq * vib) / SAMPLE_RATE
        env = math.sin(min(1.0, u * 6.0) * math.pi * 0.5) * exp_env(u, 1.45)
        sq = (pulse(phase, 0.25) * 0.52 + triangle_4bit(phase) * 0.32) * env
        wind = noise.sample(lerp(3200.0, 680.0, u)) * env * 0.24
        out.append(sq + wind)
    return finalize(out, fade_in_ms=8.0, fade_out_ms=65.0, target_peak=0.76)


RECIPES = {
    "sfx_step.wav": gen_step,
    "sfx_bump.wav": gen_bump,
    "sfx_telegraph.wav": gen_telegraph,
    "sfx_swap.wav": gen_swap,
    "sfx_tree_push.wav": gen_tree_push,
    "sfx_summon.wav": gen_summon,
    "sfx_dodge.wav": gen_dodge,
    "sfx_counterplay.wav": gen_counterplay,
    "sfx_enemy_hit.wav": gen_enemy_hit,
    "sfx_enemy_kill.wav": gen_enemy_kill,
    "sfx_player_hurt.wav": gen_player_hurt,
    "sfx_beacon_claim.wav": gen_beacon_claim,
    "sfx_portal_open.wav": gen_portal_open,
    "sfx_sweep.wav": gen_sweep,
    "sfx_lich_voice_a.wav": gen_lich_voice_a,
    "sfx_lich_voice_b.wav": gen_lich_voice_b,
    "sfx_hand_slam.wav": gen_hand_slam,
    "sfx_paper_tear.wav": gen_paper_tear,
    "sfx_lightning_jump.wav": gen_lightning_jump,
    "sfx_lightning_hum.wav": gen_lightning_hum,
    "sfx_lightning_hit.wav": gen_lightning_hit,
    "sfx_card_pick.wav": gen_card_pick,
    "sfx_look_up.wav": gen_look_up,
    "sfx_lich_poke.wav": gen_lich_poke,
    "sfx_blood_seal.wav": gen_blood_seal,
    "sfx_hero_fall.wav": gen_hero_fall,
}


def main() -> None:
    sfx_dir = Path(__file__).resolve().parent / "sfx"
    sfx_dir.mkdir(parents=True, exist_ok=True)
    for filename, builder in RECIPES.items():
        pcm = builder()
        write_wav(sfx_dir / filename, pcm)
        print(f"Generated {filename}: {len(pcm)} samples ({len(pcm) * 1000.0 / SAMPLE_RATE:.1f} ms)")


if __name__ == "__main__":
    main()
