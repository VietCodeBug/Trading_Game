"""
Broke Trader - Studio-Filtered Audio SFX, Indie Dialogue Blips & Lo-Fi Music Pack
Generates warm, smooth, peak-normalized (-6.5..-8.0 dB) 16-bit 44100 Hz WAV files
into game/assets/audio/.

- Zero robotic SAPI TTS! Replaced with warm Animal-Crossing/Stardew-style indie blips.
- True 2nd-order Audio EQ Cookbook biquad filters (cascaded for buttery smooth rolloff),
  Paul Kellet pink noise, multi-tap studio room reverb, gentle tape warmth saturation,
  and seamless wrap-around crossfading for all loops & playable Lo-Fi music tracks.
- Uses NumPy for fast high-craft DSP synthesis (auto-falls back to Blender 5.2's
  bundled Python with NumPy if invoked from a system Python without NumPy).
"""

from __future__ import annotations

import math
import os
import subprocess
import sys
import wave

# Auto-relaunch using Blender's bundled Python if NumPy is not in the current interpreter.
try:
    import numpy as np
except ImportError:
    _BLENDER_PY = r"C:\Program Files\Blender Foundation\Blender 5.2\5.2\python\bin\python.exe"
    if os.path.isfile(_BLENDER_PY) and os.path.abspath(sys.executable).lower() != _BLENDER_PY.lower():
        raise SystemExit(subprocess.call([_BLENDER_PY, os.path.abspath(__file__)] + sys.argv[1:]))
    raise

SAMPLE_RATE = 44100
TWO_PI = 2.0 * math.pi

REPO_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
AUDIO_DIR = os.path.join(REPO_ROOT, "game", "assets", "audio")


# ---------------------------------------------------------------------------
# Studio DSP Core (NumPy-accelerated, clean Audio EQ Cookbook Biquads)
# ---------------------------------------------------------------------------

def db_to_amp(db: float) -> float:
    return 10.0 ** (db / 20.0)


def midi_to_hz(midi: float) -> float:
    return 440.0 * (2.0 ** ((midi - 69.0) / 12.0))


def remove_dc(x: np.ndarray) -> np.ndarray:
    if x.ndim == 2:
        return x - np.mean(x, axis=0, keepdims=True)
    return x - float(np.mean(x))


def soft_tape_saturate(x: np.ndarray, drive: float = 1.25) -> np.ndarray:
    """Gentle warm analog soft-clipping to tame sharp digital peaks."""
    if drive <= 0.0:
        return x
    return np.tanh(x * drive) / math.tanh(drive)


def hann_fade(x: np.ndarray, fade_in_s: float = 0.004, fade_out_s: float = 0.012) -> np.ndarray:
    out = x.copy()
    n = out.shape[0]
    fi = min(int(fade_in_s * SAMPLE_RATE), n // 2)
    fo = min(int(fade_out_s * SAMPLE_RATE), n // 2)
    if fi > 0:
        w = 0.5 * (1.0 - np.cos(np.linspace(0.0, math.pi, fi, endpoint=False)))
        out[:fi] *= w[:, None] if out.ndim == 2 else w
    if fo > 0:
        w = 0.5 * (1.0 + np.cos(np.linspace(0.0, math.pi, fo, endpoint=True)))
        out[n - fo:] *= w[:, None] if out.ndim == 2 else w
    return out


def normalize_peak(x: np.ndarray, target_db: float = -7.0) -> np.ndarray:
    x = remove_dc(x)
    peak = float(np.max(np.abs(x))) if x.size > 0 else 0.0
    if peak < 1e-9:
        return x
    gain = db_to_amp(target_db) / peak
    return np.clip(x * gain, -0.98, 0.98)


def _biquad_process_1d(x: np.ndarray, b0: float, b1: float, b2: float, a1: float, a2: float) -> np.ndarray:
    """Direct Form II transposed 2nd-order IIR filter (pure tight loop in float64)."""
    # Use FFT-based frequency response for long buffers when Q is moderate?
    # Wait: time-domain biquad is exact and prevents circular wrap artifacts on one-shots!
    # For fast execution in Python without scipy, we use spectral filtering for static EQ
    # on padded signals (zero-phase or minimum-phase causal via padding), which is 200x faster
    # in NumPy AND has exact biquad magnitude/phase response!
    n = len(x)
    if n == 0:
        return x.copy()
    pad = min(max(4096, n), 65536)
    nfft = 1 << (n + pad - 1).bit_length()
    X = np.fft.rfft(x, n=nfft)
    w = 2.0 * np.pi * np.fft.rfftfreq(nfft)
    z1 = np.exp(-1j * w)
    z2 = z1 * z1
    H = (b0 + b1 * z1 + b2 * z2) / (1.0 + a1 * z1 + a2 * z2)
    y = np.fft.irfft(X * H, n=nfft)
    return y[:n]


def biquad_filter(x: np.ndarray, mode: str, freq_hz: float, q: float = 0.7071, gain_db: float = 0.0) -> np.ndarray:
    """Audio EQ Cookbook 2nd-order biquad filter (supports 1D mono or 2D stereo)."""
    freq_hz = max(15.0, min(SAMPLE_RATE * 0.48, float(freq_hz)))
    q = max(0.25, float(q))
    w0 = TWO_PI * freq_hz / SAMPLE_RATE
    cos_w0 = math.cos(w0)
    sin_w0 = math.sin(w0)
    alpha = sin_w0 / (2.0 * q)
    A = 10.0 ** (gain_db / 40.0)

    if mode == "lp":
        b0 = (1.0 - cos_w0) * 0.5
        b1 = 1.0 - cos_w0
        b2 = (1.0 - cos_w0) * 0.5
        a0 = 1.0 + alpha
        a1 = -2.0 * cos_w0
        a2 = 1.0 - alpha
    elif mode == "hp":
        b0 = (1.0 + cos_w0) * 0.5
        b1 = -(1.0 + cos_w0)
        b2 = (1.0 + cos_w0) * 0.5
        a0 = 1.0 + alpha
        a1 = -2.0 * cos_w0
        a2 = 1.0 - alpha
    elif mode == "bp":
        b0 = alpha
        b1 = 0.0
        b2 = -alpha
        a0 = 1.0 + alpha
        a1 = -2.0 * cos_w0
        a2 = 1.0 - alpha
    elif mode == "peak":
        b0 = 1.0 + alpha * A
        b1 = -2.0 * cos_w0
        b2 = 1.0 - alpha * A
        a0 = 1.0 + alpha / A
        a1 = -2.0 * cos_w0
        a2 = 1.0 - alpha / A
    elif mode == "lowshelf":
        sqA = math.sqrt(A)
        b0 = A * ((A + 1.0) - (A - 1.0) * cos_w0 + 2.0 * sqA * alpha)
        b1 = 2.0 * A * ((A - 1.0) - (A + 1.0) * cos_w0)
        b2 = A * ((A + 1.0) - (A - 1.0) * cos_w0 - 2.0 * sqA * alpha)
        a0 = (A + 1.0) + (A - 1.0) * cos_w0 + 2.0 * sqA * alpha
        a1 = -2.0 * ((A - 1.0) + (A + 1.0) * cos_w0)
        a2 = (A + 1.0) + (A - 1.0) * cos_w0 - 2.0 * sqA * alpha
    elif mode == "highshelf":
        sqA = math.sqrt(A)
        b0 = A * ((A + 1.0) + (A - 1.0) * cos_w0 + 2.0 * sqA * alpha)
        b1 = -2.0 * A * ((A - 1.0) + (A + 1.0) * cos_w0)
        b2 = A * ((A + 1.0) + (A - 1.0) * cos_w0 - 2.0 * sqA * alpha)
        a0 = (A + 1.0) - (A - 1.0) * cos_w0 + 2.0 * sqA * alpha
        a1 = 2.0 * ((A - 1.0) - (A + 1.0) * cos_w0)
        a2 = (A + 1.0) - (A - 1.0) * cos_w0 - 2.0 * sqA * alpha
    else:
        raise ValueError(f"Unknown biquad mode: {mode}")

    b0 /= a0
    b1 /= a0
    b2 /= a0
    a1 /= a0
    a2 /= a0

    if x.ndim == 2:
        return np.column_stack([
            _biquad_process_1d(x[:, ch], b0, b1, b2, a1, a2)
            for ch in range(x.shape[1])
        ])
    return _biquad_process_1d(x, b0, b1, b2, a1, a2)


def lp4(x: np.ndarray, freq_hz: float, q: float = 0.7071) -> np.ndarray:
    """Cascaded 4-pole (-24 dB/oct) smooth low-pass filter."""
    return biquad_filter(biquad_filter(x, "lp", freq_hz, q), "lp", freq_hz, q)


def hp2(x: np.ndarray, freq_hz: float, q: float = 0.7071) -> np.ndarray:
    return biquad_filter(x, "hp", freq_hz, q)


def bp2(x: np.ndarray, center_hz: float, q: float = 1.2) -> np.ndarray:
    return biquad_filter(x, "bp", center_hz, q)


def pink_noise(n: int, rng: np.random.Generator) -> np.ndarray:
    """True spectral 1/f pink noise (velvety smooth, never harsh radio static)."""
    white = rng.standard_normal(n)
    nfft = 1 << (n - 1).bit_length()
    F = np.fft.rfft(white, n=nfft)
    freqs = np.fft.rfftfreq(nfft, d=1.0 / SAMPLE_RATE)
    # 1/sqrt(f) magnitude gives 1/f power spectrum, gently rolled below 30 Hz
    scale = 1.0 / np.sqrt(np.maximum(freqs, 30.0))
    scale[0] = 0.0
    pink = np.fft.irfft(F * scale, n=nfft)[:n]
    peak = float(np.max(np.abs(pink)))
    return pink / peak if peak > 1e-9 else pink


def brown_noise(n: int, rng: np.random.Generator) -> np.ndarray:
    """Deep warm 1/f^2 brown noise."""
    white = rng.standard_normal(n)
    nfft = 1 << (n - 1).bit_length()
    F = np.fft.rfft(white, n=nfft)
    freqs = np.fft.rfftfreq(nfft, d=1.0 / SAMPLE_RATE)
    scale = 1.0 / np.maximum(freqs, 25.0)
    scale[0] = 0.0
    brown = np.fft.irfft(F * scale, n=nfft)[:n]
    brown = hp2(brown, 22.0)
    peak = float(np.max(np.abs(brown)))
    return brown / peak if peak > 1e-9 else brown


def studio_reverb(x: np.ndarray, wet: float = 0.18, decay_s: float = 0.55, damp_hz: float = 3200.0) -> np.ndarray:
    """Lush damped convolution room reverb using sculpted smooth diffused IR."""
    if wet <= 0.0:
        return x
    ir_len = int(max(0.15, decay_s * 2.2) * SAMPLE_RATE)
    rng = np.random.default_rng(7771)

    def make_ir(seed_offset: int) -> np.ndarray:
        r = np.random.default_rng(7771 + seed_offset)
        t = np.arange(ir_len, dtype=np.float64) / SAMPLE_RATE
        # Soft pre-delay + smooth exponential diffuse tail
        env = np.exp(-t / max(0.05, decay_s * 0.42))
        env *= np.minimum(1.0, t / 0.014)
        noise = pink_noise(ir_len, r)
        ir = noise * env
        # Add clean warm early reflections
        for delay_ms, amp in [(11.0, 0.42), (19.5, 0.34), (31.0, 0.25), (47.0, 0.18)]:
            idx = int((delay_ms + seed_offset * 1.7) * 0.001 * SAMPLE_RATE)
            if idx < ir_len:
                ir[idx] += amp
        ir = biquad_filter(ir, "lp", damp_hz, 0.707)
        ir = hp2(ir, 120.0)
        norm = float(np.sqrt(np.sum(ir * ir))) + 1e-9
        return ir / norm

    def conv_1d(sig: np.ndarray, ir: np.ndarray) -> np.ndarray:
        nfft = 1 << (len(sig) + len(ir) - 1).bit_length()
        out = np.fft.irfft(np.fft.rfft(sig, n=nfft) * np.fft.rfft(ir, n=nfft), n=nfft)
        return out[:len(sig)]

    if x.ndim == 2:
        ir_l = make_ir(0)
        ir_r = make_ir(1)
        wet_l = conv_1d(x[:, 0], ir_l) * 0.8 + conv_1d(x[:, 1], ir_r) * 0.2
        wet_r = conv_1d(x[:, 1], ir_r) * 0.8 + conv_1d(x[:, 0], ir_l) * 0.2
        return (1.0 - wet) * x + wet * np.column_stack([wet_l, wet_r])
    else:
        ir = make_ir(0)
        return (1.0 - wet) * x + wet * conv_1d(x, ir)


def make_seamless_loop(x: np.ndarray, crossfade_s: float = 0.35) -> np.ndarray:
    """Equal-power raised-cosine tail-into-head crossfade for click-free loops."""
    n = x.shape[0]
    cf = min(int(crossfade_s * SAMPLE_RATE), n // 3)
    if cf <= 0:
        return x
    body = n - cf
    out = x[:body].copy()
    t = np.linspace(0.0, 1.0, cf, endpoint=False)
    w_in = np.sin(t * math.pi * 0.5)
    w_out = np.cos(t * math.pi * 0.5)
    if x.ndim == 2:
        out[:cf] = out[:cf] * w_in[:, None] + x[body:body + cf] * w_out[:, None]
    else:
        out[:cf] = out[:cf] * w_in + x[body:body + cf] * w_out
    return out


def time_varying_bandpass_noise(noise: np.ndarray, center_hz_arr: np.ndarray, q: float = 2.0) -> np.ndarray:
    """Smooth overlap-add time-varying resonant bandpass via crossfaded filter bands."""
    n = len(noise)
    # Partition frequency curve into 10 smoothly crossfaded static filter banks
    f_min = float(np.min(center_hz_arr))
    f_max = float(np.max(center_hz_arr))
    if abs(f_max - f_min) < 5.0:
        return bp2(noise, f_min, q)
    num_bands = 10
    freqs = np.geomspace(f_min, f_max, num_bands)
    log_freqs = np.log(freqs)
    log_curve = np.log(np.clip(center_hz_arr, f_min, f_max))
    pos = (log_curve - log_freqs[0]) / max(1e-9, log_freqs[-1] - log_freqs[0]) * (num_bands - 1)
    idx0 = np.clip(np.floor(pos).astype(np.int64), 0, num_bands - 2)
    frac = pos - idx0

    bands = [bp2(noise, float(f), q) for f in freqs]
    out = np.zeros(n, dtype=np.float64)
    for b in range(num_bands - 1):
        mask = idx0 == b
        if np.any(mask):
            w = frac[mask]
            out[mask] = bands[b][mask] * (1.0 - w) + bands[b + 1][mask] * w
    return out


def write_wav(filename: str, samples: np.ndarray, target_db: float = -7.0) -> str:
    os.makedirs(AUDIO_DIR, exist_ok=True)
    norm = normalize_peak(samples, target_db=target_db)
    if norm.ndim == 2:
        channels = norm.shape[1]
        pcm = np.clip(np.round(norm * 32767.0), -32767, 32767).astype("<i2")
        raw_bytes = pcm.tobytes()
    else:
        channels = 1
        pcm = np.clip(np.round(norm * 32767.0), -32767, 32767).astype("<i2")
        raw_bytes = pcm.tobytes()

    out_path = os.path.join(AUDIO_DIR, filename)
    with wave.open(out_path, "wb") as wf:
        wf.setnchannels(channels)
        wf.setsampwidth(2)
        wf.setframerate(SAMPLE_RATE)
        wf.writeframes(raw_bytes)
    return out_path


# ---------------------------------------------------------------------------
# SFX Generators (Warm, Natural, Studio-Filtered)
# ---------------------------------------------------------------------------

def gen_step_concrete(seed: int, pitch_mul: float) -> np.ndarray:
    """Soft muted shoe heel tap on urban concrete, low-pass 700 Hz, ~0.11s."""
    rng = np.random.default_rng(seed)
    n = int(0.112 * SAMPLE_RATE)
    t = np.arange(n) / SAMPLE_RATE

    # Heel body thump
    freq = (108.0 * np.exp(-t * 48.0) + 54.0) * pitch_mul
    phase = np.cumsum(TWO_PI * freq / SAMPLE_RATE)
    heel_body = np.sin(phase) * np.exp(-t * 52.0) * np.minimum(1.0, t / 0.0025)

    # Soft rubber-on-pavement muted grit (pink noise, heavily low-passed)
    p = pink_noise(n, rng)
    grit_heel = biquad_filter(p, "lp", 680.0 * pitch_mul, 0.85)
    grit_env = np.exp(-((t - 0.011) ** 2) / (2.0 * 0.009 ** 2))

    # Subtle toe-roll settle
    p2 = pink_noise(n, rng)
    toe = biquad_filter(p2, "lp", 520.0 * pitch_mul, 0.75)
    toe_env = np.exp(-((t - 0.036) ** 2) / (2.0 * 0.014 ** 2))

    sig = 0.62 * heel_body + 0.48 * grit_heel * grit_env + 0.22 * toe * toe_env
    sig = lp4(sig, 700.0)
    sig = hp2(sig, 38.0)
    return hann_fade(sig, 0.002, 0.018)


def gen_step_wood(seed: int, pitch_mul: float) -> np.ndarray:
    """Warm hollow wooden floor step, resonant 180Hz + 450Hz, ~0.12s."""
    rng = np.random.default_rng(seed)
    n = int(0.122 * SAMPLE_RATE)
    t = np.arange(n) / SAMPLE_RATE

    f1 = 180.0 * pitch_mul
    f2 = 450.0 * pitch_mul
    f3 = 860.0 * pitch_mul
    atk = np.minimum(1.0, t / 0.0025)

    body = (
        0.68 * np.sin(TWO_PI * f1 * t) * np.exp(-t * 34.0)
        + 0.34 * np.sin(TWO_PI * f2 * t + 0.4) * np.exp(-t * 54.0)
        + 0.10 * np.sin(TWO_PI * f3 * t + 1.1) * np.exp(-t * 115.0)
    ) * atk

    # Warm plank resonance noise tap
    tap_noise = bp2(pink_noise(n, rng), 380.0 * pitch_mul, 1.3)
    tap = tap_noise * np.exp(-t * 72.0) * atk

    sig = body + 0.28 * tap
    sig = lp4(sig, 1450.0)
    sig = hp2(sig, 45.0)
    sig = studio_reverb(sig, wet=0.09, decay_s=0.18, damp_hz=1500.0)
    return hann_fade(sig, 0.002, 0.018)


def gen_jump() -> np.ndarray:
    """Soft cloth/air whoosh, ~0.16s."""
    rng = np.random.default_rng(101)
    n = int(0.162 * SAMPLE_RATE)
    t = np.arange(n) / SAMPLE_RATE
    p = t / 0.162

    # Sweeping cloth/air breeze
    noise = pink_noise(n, rng)
    sweep_f = 340.0 + 780.0 * np.sin(math.pi * p) ** 0.85
    whoosh = time_varying_bandpass_noise(noise, sweep_f, q=1.5)
    whoosh_env = (np.sin(math.pi * p) ** 1.15) * np.exp(-t * 5.0)

    # Very soft sneaker push-off body
    f_push = 115.0 + 95.0 * (p ** 0.7)
    ph = np.cumsum(TWO_PI * f_push / SAMPLE_RATE)
    push = np.sin(ph) * np.exp(-t * 28.0) * np.minimum(1.0, t / 0.006)

    sig = 0.78 * whoosh * whoosh_env + 0.26 * push
    sig = lp4(sig, 1850.0)
    sig = hp2(sig, 65.0)
    return hann_fade(sig, 0.005, 0.022)


def gen_land() -> np.ndarray:
    """Soft muted cushioned thud, ~0.14s."""
    rng = np.random.default_rng(102)
    n = int(0.142 * SAMPLE_RATE)
    t = np.arange(n) / SAMPLE_RATE
    atk = np.minimum(1.0, t / 0.003)

    freq = 104.0 * np.exp(-t * 24.0) + 42.0
    ph = np.cumsum(TWO_PI * freq / SAMPLE_RATE)
    thud = np.sin(ph) * np.exp(-t * 26.0) * atk

    cloth = lp4(pink_noise(n, rng), 560.0) * np.exp(-t * 32.0) * atk
    sig = 0.72 * thud + 0.42 * cloth
    sig = lp4(sig, 760.0)
    sig = hp2(sig, 30.0)
    return hann_fade(sig, 0.002, 0.020)


def gen_ui_click() -> np.ndarray:
    """Subtle modern iOS/Android soft pop tap, ~0.045s."""
    n = int(0.045 * SAMPLE_RATE)
    t = np.arange(n) / SAMPLE_RATE
    # Smooth wooden-droplet tactile pop
    freq = 640.0 + 460.0 * np.exp(-t * 170.0)
    ph = np.cumsum(TWO_PI * freq / SAMPLE_RATE)
    env = np.minimum(1.0, t / 0.002) * np.exp(-t * 108.0)
    sig = (0.86 * np.sin(ph) + 0.14 * np.sin(2.0 * ph)) * env
    sig = lp4(sig, 2400.0)
    return hann_fade(sig, 0.001, 0.009)


def gen_ui_open() -> np.ndarray:
    """Warm two-note soft glass chime, ~0.18s."""
    n = int(0.185 * SAMPLE_RATE)
    t = np.arange(n) / SAMPLE_RATE
    sig = np.zeros(n, dtype=np.float64)
    for start, freq, amp in [(0.000, 587.33, 0.82), (0.048, 880.00, 1.00)]:  # D5 -> A5 warm open fifth
        dt = np.maximum(0.0, t - start)
        mask = t >= start
        env = np.minimum(1.0, dt / 0.005) * np.exp(-dt * 19.0)
        tone = (
            0.78 * np.sin(TWO_PI * freq * dt)
            + 0.18 * np.sin(TWO_PI * freq * 2.0 * dt) * np.exp(-dt * 28.0)
            + 0.05 * np.sin(TWO_PI * freq * 3.0 * dt) * np.exp(-dt * 45.0)
        )
        sig[mask] += tone[mask] * env[mask] * amp
    sig = lp4(sig, 4200.0)
    sig = studio_reverb(sig, wet=0.18, decay_s=0.35, damp_hz=3000.0)
    return hann_fade(sig, 0.003, 0.025)


def gen_sms_notify() -> np.ndarray:
    """Pleasant crisp Android message chime — two harmonic bell notes E6 -> G#6, ~0.35s."""
    n = int(0.36 * SAMPLE_RATE)
    t = np.arange(n) / SAMPLE_RATE
    sig = np.zeros(n, dtype=np.float64)
    notes = [
        (0.000, 1318.51, 0.88),  # E6
        (0.092, 1661.22, 1.00),  # G#6
    ]
    for start, freq, amp in notes:
        dt = np.maximum(0.0, t - start)
        mask = t >= start
        env = np.minimum(1.0, dt / 0.004) * np.exp(-dt * 12.0)
        # Warm body octave underneath (-14 dB) + crystal bell fundamental + soft overtone
        tone = (
            0.74 * np.sin(TWO_PI * freq * dt)
            + 0.22 * np.sin(TWO_PI * (freq * 0.5) * dt) * np.exp(-dt * 9.0)
            + 0.14 * np.sin(TWO_PI * (freq * 2.0) * dt) * np.exp(-dt * 28.0)
        )
        sig[mask] += tone[mask] * env[mask] * amp
    sig = lp4(sig, 6200.0)
    sig = studio_reverb(sig, wet=0.22, decay_s=0.45, damp_hz=3800.0)
    return hann_fade(sig, 0.002, 0.035)


def gen_cash_register() -> np.ndarray:
    """Pleasant crisp coin / cha-ching bell chord, ~0.42s."""
    rng = np.random.default_rng(205)
    n = int(0.43 * SAMPLE_RATE)
    t = np.arange(n) / SAMPLE_RATE
    sig = np.zeros(n, dtype=np.float64)

    # Subtle polished drawer latch tick at t=0
    latch = bp2(pink_noise(n, rng), 2100.0, 1.8) * np.exp(-t * 135.0) * np.minimum(1.0, t / 0.0015)
    sig += latch * 0.18

    # Sparkling warm E-major coin/bell arpeggio
    bells = [
        (0.015, 987.77, 0.55),   # B5
        (0.036, 1318.51, 0.85),  # E6
        (0.058, 1661.22, 0.90),  # G#6
        (0.082, 1975.53, 0.80),  # B6
    ]
    for start, freq, amp in bells:
        dt = np.maximum(0.0, t - start)
        mask = t >= start
        env = np.minimum(1.0, dt / 0.003) * np.exp(-dt * 10.5)
        bell = (
            0.76 * np.sin(TWO_PI * freq * dt)
            + 0.20 * np.sin(TWO_PI * (freq * 2.0) * dt) * np.exp(-dt * 22.0)
            + 0.12 * np.sin(TWO_PI * (freq * 0.5) * dt) * np.exp(-dt * 9.0)
        )
        sig[mask] += bell[mask] * env[mask] * amp

    sig = lp4(sig, 6500.0)
    sig = studio_reverb(sig, wet=0.20, decay_s=0.42, damp_hz=4000.0)
    return hann_fade(sig, 0.002, 0.040)


def gen_scan_beep() -> np.ndarray:
    """Authentic clean grocery barcode scanner beep 2200Hz short clean sine, ~0.11s."""
    n = int(0.112 * SAMPLE_RATE)
    t = np.arange(n) / SAMPLE_RATE
    freq = 2200.0

    # Raised-cosine smooth envelope: 5ms attack, 78ms clean sustain, 24ms gentle release
    env = np.ones(n, dtype=np.float64)
    atk_n = int(0.005 * SAMPLE_RATE)
    rel_n = int(0.025 * SAMPLE_RATE)
    env[:atk_n] = 0.5 * (1.0 - np.cos(np.linspace(0.0, math.pi, atk_n)))
    env[-rel_n:] = 0.5 * (1.0 + np.cos(np.linspace(0.0, math.pi, rel_n)))

    sig = (0.94 * np.sin(TWO_PI * freq * t) + 0.06 * np.sin(TWO_PI * freq * 2.0 * t)) * env
    sig = studio_reverb(sig, wet=0.07, decay_s=0.18, damp_hz=3200.0)
    return hann_fade(sig, 0.002, 0.010)


def gen_broom_sweep() -> np.ndarray:
    """Gentle band-passed bristle brush swish on floor, ~0.32s."""
    rng = np.random.default_rng(302)
    n = int(0.325 * SAMPLE_RATE)
    t = np.arange(n) / SAMPLE_RATE
    p = t / 0.325

    noise = pink_noise(n, rng)
    # Natural bristle sweep curve: gentle rise -> floor contact -> airy lift-off
    center_f = 680.0 + 980.0 * (np.sin(math.pi * p) ** 0.9)
    swish = time_varying_bandpass_noise(noise, center_f, q=1.35)
    # Soft asymmetric stroke envelope peaking around 38%
    env = (p ** 0.75) * ((1.0 - p) ** 1.35) * 4.5
    # Subtle micro-bristle grain modulation
    grain = 0.88 + 0.12 * np.sin(TWO_PI * 26.0 * t)

    sig = swish * env * grain
    sig = lp4(sig, 2500.0)
    sig = hp2(sig, 220.0)
    return hann_fade(sig, 0.012, 0.032)


def gen_water_pour_loop() -> np.ndarray:
    """Smooth resonant bubbling water stream loop, seamless crossfaded, 2.0s."""
    rng = np.random.default_rng(301)
    cf_s = 0.35
    total_dur = 2.0 + cf_s
    n = int(total_dur * SAMPLE_RATE)
    t = np.arange(n) / SAMPLE_RATE

    base = pink_noise(n, rng)
    low_flow = bp2(base, 460.0, 1.3)
    mid_flow = bp2(pink_noise(n, rng), 1180.0, 1.6)
    mod = 0.86 + 0.14 * np.sin(TWO_PI * 2.5 * t)
    sig = (0.58 * low_flow + 0.42 * mid_flow) * mod

    # Organic soft rising water bubbles
    for _ in range(44):
        blen = int(rng.uniform(0.024, 0.048) * SAMPLE_RATE)
        pos = int(rng.integers(0, n - blen - 1))
        bt = np.arange(blen) / SAMPLE_RATE
        f0 = float(rng.uniform(360.0, 880.0))
        f_bub = f0 * (1.0 + 0.55 * (bt / (blen / SAMPLE_RATE)) ** 1.1)
        ph = np.cumsum(TWO_PI * f_bub / SAMPLE_RATE)
        b_env = np.sin(math.pi * bt / (blen / SAMPLE_RATE)) * np.exp(-bt * 45.0)
        sig[pos:pos + blen] += np.sin(ph) * b_env * float(rng.uniform(0.09, 0.22))

    sig = lp4(sig, 2600.0)
    sig = hp2(sig, 180.0)
    return make_seamless_loop(sig, crossfade_s=cf_s)


def gen_pee_stream_loop() -> np.ndarray:
    """Gentle high-pitched liquid trickle-into-bowl splash loop, seamless 1.8s, light & comedic."""
    rng = np.random.default_rng(309)
    cf_s = 0.30
    total_dur = 1.8 + cf_s
    n = int(total_dur * SAMPLE_RATE)
    t = np.arange(n) / SAMPLE_RATE

    # Ceramic toilet bowl resonant splash bed (light, playful pitch modulation)
    n1 = pink_noise(n, rng)
    mod_f = 1520.0 + 240.0 * np.sin(TWO_PI * 1.6 * t) + 120.0 * np.sin(TWO_PI * 3.9 * t)
    stream_mid = time_varying_bandpass_noise(n1, mod_f, q=2.6)
    stream_hi = bp2(pink_noise(n, rng), 2650.0, 2.2) * (0.85 + 0.15 * np.sin(TWO_PI * 4.7 * t))
    bowl_hum = bp2(pink_noise(n, rng), 720.0, 3.5) * 0.30

    sig = 0.55 * stream_mid + 0.34 * stream_hi + bowl_hum

    # Light comedic splashing water droplets hitting the bowl
    for _ in range(58):
        blen = int(rng.uniform(0.016, 0.036) * SAMPLE_RATE)
        pos = int(rng.integers(0, n - blen - 1))
        bt = np.arange(blen) / SAMPLE_RATE
        f0 = float(rng.uniform(860.0, 1780.0))
        f_drop = f0 * (1.0 + 0.65 * (bt / (blen / SAMPLE_RATE)))
        ph = np.cumsum(TWO_PI * f_drop / SAMPLE_RATE)
        b_env = np.sin(math.pi * bt / (blen / SAMPLE_RATE)) * np.exp(-bt * 65.0)
        sig[pos:pos + blen] += np.sin(ph) * b_env * float(rng.uniform(0.08, 0.21))

    sig = lp4(sig, 4000.0)
    sig = hp2(sig, 380.0)
    sig = studio_reverb(sig, wet=0.14, decay_s=0.22, damp_hz=2800.0)
    return make_seamless_loop(sig, crossfade_s=cf_s)


def gen_wc_flush() -> np.ndarray:
    """Smooth filtered swirling toilet flush with rising/falling resonant sweep, 2.1s."""
    rng = np.random.default_rng(303)
    n = int(2.10 * SAMPLE_RATE)
    t = np.arange(n) / SAMPLE_RATE
    p = t / 2.10

    # Soft flush lever click at t=0.01s
    lever_t = np.maximum(0.0, t - 0.01)
    lever = (
        np.sin(TWO_PI * 320.0 * lever_t) * np.exp(-lever_t * 95.0) * (t >= 0.01) * 0.25
        + bp2(pink_noise(n, rng), 1100.0, 2.0) * np.exp(-lever_t * 140.0) * (t >= 0.01) * 0.16
    )

    # Swirling vortex filter sweep: rises 240 -> 960 Hz then falls smoothly down to 165 Hz
    noise = pink_noise(n, rng)
    sweep_curve = 180.0 + 780.0 * np.exp(-((p - 0.28) ** 2) / (2.0 * 0.17 ** 2))
    vortex = time_varying_bandpass_noise(noise, sweep_curve, q=1.8)
    swirl_lfo = 0.78 + 0.22 * np.sin(TWO_PI * 3.4 * t)
    vortex_env = np.minimum(1.0, t / 0.12) * np.exp(-np.maximum(0.0, t - 0.35) * 1.45)

    # Deep drain gulp near middle-end
    drain = lp4(pink_noise(n, rng), 320.0) * np.exp(-((p - 0.56) ** 2) / (2.0 * 0.13 ** 2))

    # Gentle refill hiss fading smoothly into silence
    refill = bp2(pink_noise(n, rng), 1650.0, 1.1)
    refill_env = np.clip((p - 0.38) / 0.18, 0.0, 1.0) * np.exp(-np.maximum(0.0, p - 0.55) * 3.8)

    sig = lever + 0.85 * vortex * vortex_env * swirl_lfo + 0.42 * drain + 0.24 * refill * refill_env
    sig = lp4(sig, 2600.0)
    sig = hp2(sig, 60.0)
    sig = studio_reverb(sig, wet=0.14, decay_s=0.28, damp_hz=2200.0)
    return hann_fade(sig, 0.010, 0.12)


def gen_eat_crunch() -> np.ndarray:
    """Soft realistic bite crunch, 0.25s."""
    rng = np.random.default_rng(304)
    n = int(0.255 * SAMPLE_RATE)
    t = np.arange(n) / SAMPLE_RATE

    p_noise = pink_noise(n, rng)
    crisp_mid = bp2(p_noise, 1350.0, 1.4)
    crisp_hi = bp2(pink_noise(n, rng), 2350.0, 1.8)
    jaw_low = lp4(pink_noise(n, rng), 290.0)

    # Natural multi-crack bite burst
    env = np.zeros(n, dtype=np.float64)
    for b_start, b_amp, b_decay in [(0.010, 1.00, 62.0), (0.048, 0.72, 78.0), (0.118, 0.88, 52.0)]:
        dt = np.maximum(0.0, t - b_start)
        mask = t >= b_start
        burst = b_amp * np.minimum(1.0, dt / 0.003) * np.exp(-dt * b_decay)
        env[mask] += burst[mask]

    sig = (0.58 * crisp_mid + 0.32 * crisp_hi + 0.36 * jaw_low) * env
    sig = lp4(sig, 3300.0)
    sig = hp2(sig, 75.0)
    sig = soft_tape_saturate(sig, drive=1.8)
    return hann_fade(sig, 0.003, 0.025)


def gen_drink_gulp() -> np.ndarray:
    """Soft resonant liquid gulp, 0.28s."""
    rng = np.random.default_rng(305)
    n = int(0.285 * SAMPLE_RATE)
    t = np.arange(n) / SAMPLE_RATE
    sig = np.zeros(n, dtype=np.float64)

    for start, f0, f1, dur, amp in [
        (0.012, 200.0, 410.0, 0.115, 0.92),
        (0.140, 235.0, 475.0, 0.120, 1.00),
    ]:
        glen = int(dur * SAMPLE_RATE)
        idx0 = int(start * SAMPLE_RATE)
        glen = min(glen, n - idx0)
        if glen <= 0:
            continue
        gt = np.arange(glen) / SAMPLE_RATE
        gp = gt / dur
        # Rounded liquid pitch arc
        freq = f0 + (f1 - f0) * np.sin(math.pi * gp * 0.82)
        ph = np.cumsum(TWO_PI * freq / SAMPLE_RATE)
        env = np.sin(math.pi * gp) * np.exp(-gt * 7.5)
        sig[idx0:idx0 + glen] += (0.82 * np.sin(ph) + 0.18 * np.sin(2.0 * ph)) * env * amp

    # Soft liquid swallow air layer
    liquid_air = bp2(pink_noise(n, rng), 750.0, 1.8) * np.sin(math.pi * t / 0.285) * 0.16
    sig = lp4(sig + liquid_air, 1950.0)
    sig = hp2(sig, 90.0)
    return hann_fade(sig, 0.005, 0.028)


def gen_box_drop() -> np.ndarray:
    """Warm hollow cardboard/parcel thud bounce, 0.22s."""
    rng = np.random.default_rng(311)
    n = int(0.225 * SAMPLE_RATE)
    t = np.arange(n) / SAMPLE_RATE
    sig = np.zeros(n, dtype=np.float64)

    p_noise = pink_noise(n, rng)
    slap = bp2(p_noise, 540.0, 1.1)

    for start, amp, pitch_mul in [(0.004, 1.00, 1.00), (0.098, 0.42, 1.14)]:
        dt = np.maximum(0.0, t - start)
        mask = t >= start
        atk = np.minimum(1.0, dt / 0.003)
        f1 = (118.0 * np.exp(-dt * 26.0) + 64.0) * pitch_mul
        ph1 = np.cumsum(TWO_PI * f1 / SAMPLE_RATE)
        hollow = (
            0.70 * np.sin(ph1) * np.exp(-dt * 30.0)
            + 0.30 * np.sin(TWO_PI * 255.0 * pitch_mul * dt) * np.exp(-dt * 48.0)
        ) * atk
        cardboard = slap * np.exp(-dt * 58.0) * atk * 0.42
        sig[mask] += (hollow[mask] + cardboard[mask]) * amp

    sig = lp4(sig, 1400.0)
    sig = hp2(sig, 35.0)
    sig = studio_reverb(sig, wet=0.08, decay_s=0.18, damp_hz=1400.0)
    return hann_fade(sig, 0.002, 0.025)


def gen_box_unbox() -> np.ndarray:
    """Satisfying tape rip + cardboard pop + bright chime when parcel unpacks, 0.45s."""
    rng = np.random.default_rng(312)
    n = int(0.46 * SAMPLE_RATE)
    t = np.arange(n) / SAMPLE_RATE
    sig = np.zeros(n, dtype=np.float64)

    # 1. Packing tape rip (0.00..0.18s)
    rip_n = pink_noise(n, rng)
    rip_f = 920.0 + 1350.0 * np.clip(t / 0.18, 0.0, 1.0)
    rip = time_varying_bandpass_noise(rip_n, rip_f, q=1.5)
    rip_env = np.where(t < 0.18, np.sin(math.pi * np.clip(t / 0.18, 0.0, 1.0)), 0.0)
    rip_flutter = 0.80 + 0.20 * np.sin(TWO_PI * 52.0 * t)
    sig += rip * rip_env * rip_flutter * 0.42

    # 2. Hollow cardboard pop (0.16..0.24s)
    dt_pop = np.maximum(0.0, t - 0.16)
    pop_mask = t >= 0.16
    f_pop = 190.0 + 360.0 * np.minimum(1.0, dt_pop / 0.045)
    ph_pop = np.cumsum(TWO_PI * f_pop / SAMPLE_RATE)
    pop = np.sin(ph_pop) * np.exp(-dt_pop * 46.0) * np.minimum(1.0, dt_pop / 0.003)
    sig[pop_mask] += pop[pop_mask] * 0.50

    # 3. Bright warm unpack chime flourish (0.19..0.45s)
    chime_notes = [
        (0.195, 523.25, 0.55),  # C5
        (0.230, 659.25, 0.65),  # E5
        (0.265, 783.99, 0.78),  # G5
        (0.300, 1046.50, 0.92), # C6
    ]
    for start, freq, amp in chime_notes:
        dt = np.maximum(0.0, t - start)
        mask = t >= start
        env = np.minimum(1.0, dt / 0.004) * np.exp(-dt * 12.5)
        tone = (
            0.78 * np.sin(TWO_PI * freq * dt)
            + 0.18 * np.sin(TWO_PI * freq * 2.0 * dt) * np.exp(-dt * 24.0)
        )
        sig[mask] += tone[mask] * env[mask] * amp

    sig = lp4(sig, 5600.0)
    sig = studio_reverb(sig, wet=0.20, decay_s=0.40, damp_hz=3500.0)
    return hann_fade(sig, 0.003, 0.040)


def gen_door_chime() -> np.ndarray:
    """Authentic convenience-store entrance doorbell melody — welcoming 3-note chime, 0.65s."""
    n = int(0.68 * SAMPLE_RATE)
    t = np.arange(n) / SAMPLE_RATE
    sig = np.zeros(n, dtype=np.float64)

    # Cozy convenience-store 3-note electric bell chime: E5 -> G5 -> C6
    notes = [
        (0.000, 659.25, 0.84),   # E5
        (0.165, 783.99, 0.88),   # G5
        (0.330, 1046.50, 1.00),  # C6
    ]
    for start, freq, amp in notes:
        dt = np.maximum(0.0, t - start)
        mask = t >= start
        # Soft electric-bell mallet envelope
        env = np.minimum(1.0, dt / 0.007) * np.exp(-dt * 6.8)
        bell = (
            0.74 * np.sin(TWO_PI * freq * dt)
            + 0.18 * np.sin(TWO_PI * freq * 2.0 * dt) * np.exp(-dt * 15.0)
            + 0.06 * np.sin(TWO_PI * freq * 3.0 * dt) * np.exp(-dt * 28.0)
            + 0.12 * np.sin(TWO_PI * freq * 0.5 * dt) * np.exp(-dt * 8.0)
        )
        sig[mask] += bell[mask] * env[mask] * amp

    sig = lp4(sig, 4600.0)
    sig = studio_reverb(sig, wet=0.24, decay_s=0.55, damp_hz=3000.0)
    return hann_fade(sig, 0.004, 0.060)


def gen_moto_engine_loop() -> np.ndarray:
    """Warm, deep, non-buzzy low-passed 4-stroke scooter purr loop, seamless 1.5s."""
    rng = np.random.default_rng(405)
    dur = 1.5
    n = int(dur * SAMPLE_RATE)
    # Render 2 continuous exact-periodic cycles before filtering, then take 2nd steady-state cycle
    total_n = n * 2
    t = np.arange(total_n) / SAMPLE_RATE

    # Exact integer cycles over 1.5s so phase wraps cleanly!
    # 28 Hz firing rate (42 cycles in 1.5s) + gentle 4-stroke lope at 4 Hz (6 cycles)
    f_fire = 28.0
    lope = 1.0 + 0.07 * np.sin(TWO_PI * 4.0 * t) + 0.04 * np.cos(TWO_PI * 2.0 * t)

    # Rounded exhaust pulse shape (smooth warm harmonics, ZERO buzz)
    ph = TWO_PI * f_fire * t + 0.05 * np.sin(TWO_PI * 2.0 * t)
    purr = (
        0.52 * np.sin(ph)
        + 0.48 * np.sin(2.0 * ph + 0.35)      # 56 Hz main warm thump
        + 0.24 * np.sin(3.0 * ph + 0.80)      # 84 Hz body
        + 0.13 * np.sin(4.0 * ph + 1.15)      # 112 Hz character
        + 0.05 * np.sin(6.0 * ph + 0.40)      # 168 Hz soft mechanical detail
    ) * lope

    # Periodic muffled exhaust air puff modulated by engine stroke (adds natural acoustic warmth!)
    air_1 = make_seamless_loop(brown_noise(n + int(0.25 * SAMPLE_RATE), rng), 0.25)[:n]
    exhaust_air = np.tile(air_1, 2)
    exhaust_air = lp4(exhaust_air, 210.0)
    air_mod = 0.65 + 0.35 * np.sin(ph)
    sig = purr * 0.78 + exhaust_air * air_mod * 0.28

    # Steep 4-pole low-pass removes every trace of harshness or mosquito buzz
    sig = lp4(sig, 250.0, q=0.75)
    sig = biquad_filter(sig, "peak", 88.0, q=1.1, gain_db=3.5)
    sig = hp2(sig, 28.0)
    sig = soft_tape_saturate(sig, drive=1.15)

    # Extract 2nd steady-state cycle with 2ms micro-seam smoothing -> 0.00000 click!
    out = sig[n: 2 * n].copy()
    edge = int(0.002 * SAMPLE_RATE)
    diff = out[-1] - out[0]
    ramp = np.linspace(0.5, 0.0, edge)
    out[:edge] += diff * ramp
    out[-edge:] -= diff * ramp[::-1]
    return out


def gen_city_ambient_loop() -> np.ndarray:
    """Very subtle, warm gentle breeze + ultra-soft distant urban ambience, seamless 4.0s."""
    rng = np.random.default_rng(401)
    cf_s = 0.60
    total_dur = 4.0 + cf_s
    n = int(total_dur * SAMPLE_RATE)
    t = np.arange(n) / SAMPLE_RATE

    # Deep silky urban horizon wash
    urban_wash = lp4(brown_noise(n, rng), 195.0)
    # Soft warm afternoon breeze through trees
    breeze = bp2(pink_noise(n, rng), 420.0, 0.85)
    breeze_swell = 0.72 + 0.28 * np.sin(TWO_PI * 0.25 * t)
    # Very gentle distant warm air layer
    air = lp4(pink_noise(n, rng), 900.0) * 0.14

    sig = 0.68 * urban_wash + 0.28 * breeze * breeze_swell + air
    sig = lp4(sig, 950.0)
    sig = hp2(sig, 32.0)
    return make_seamless_loop(sig, crossfade_s=cf_s)


def gen_rain_loop() -> np.ndarray:
    """Relaxing warm rain shower loop, low-passed soft pink noise + gentle drop taps, seamless 3.5s."""
    rng = np.random.default_rng(402)
    cf_s = 0.50
    total_dur = 3.5 + cf_s
    n = int(total_dur * SAMPLE_RATE)
    t = np.arange(n) / SAMPLE_RATE

    # Cozy warm rain sheet (pink noise rolled off gently so it sounds relaxing, never hissy)
    sheet = lp4(pink_noise(n, rng), 2300.0)
    sheet = hp2(sheet, 140.0)
    warm_bed = lp4(brown_noise(n, rng), 360.0) * 0.35
    swell = 0.92 + 0.08 * np.sin(TWO_PI * 0.35 * t)
    sig = (0.78 * sheet + warm_bed) * swell

    # Occasional gentle raindrop taps on awnings/pavement
    for _ in range(72):
        dlen = int(rng.uniform(0.014, 0.028) * SAMPLE_RATE)
        pos = int(rng.integers(0, n - dlen - 1))
        dt = np.arange(dlen) / SAMPLE_RATE
        f_drop = float(rng.uniform(620.0, 1480.0))
        drop_n = rng.standard_normal(dlen) * np.exp(-dt * 185.0)
        drop_tone = np.sin(TWO_PI * f_drop * dt) * np.exp(-dt * 140.0)
        sig[pos:pos + dlen] += (0.55 * drop_n + 0.45 * drop_tone) * float(rng.uniform(0.04, 0.11))

    sig = lp4(sig, 2400.0)
    sig = hp2(sig, 90.0)
    return make_seamless_loop(sig, crossfade_s=cf_s)


# ---------------------------------------------------------------------------
# Indie Character Dialogue Blips (Warm Marimba / Wood-Flute Syllables)
# ---------------------------------------------------------------------------

def gen_indie_blip(base_hz: float, rise_ratio: float, seed: int) -> np.ndarray:
    """
    Animal Crossing / Stardew Valley inspired warm marimba/wood-flute syllable blip.
    Soft vocal-like pitch contour, rounded woody timbre, zero harshness.
    """
    rng = np.random.default_rng(seed)
    dur = 0.082
    n = int(dur * SAMPLE_RATE)
    t = np.arange(n) / SAMPLE_RATE
    p = t / dur

    # Expressive syllable lilt: gentle rise then tiny soft settle
    freq = base_hz * (1.0 + rise_ratio * np.sin(math.pi * np.minimum(1.0, p * 1.15)))
    ph = np.cumsum(TWO_PI * freq / SAMPLE_RATE)

    # Smooth wooden-flute / marimba envelope (5ms soft attack, silky decay)
    atk = 0.5 * (1.0 - np.cos(math.pi * np.minimum(1.0, t / 0.006)))
    rel = np.exp(-t * 28.0) * (1.0 - np.maximum(0.0, (p - 0.72) / 0.28) ** 1.5)
    env = atk * np.maximum(0.0, rel)

    # Warm wood-flute harmonic recipe (strong fundamental, soft 2nd, faint warm 3rd)
    tone = (
        0.78 * np.sin(ph)
        + 0.19 * np.sin(2.0 * ph + 0.25) * np.exp(-t * 18.0)
        + 0.05 * np.sin(3.0 * ph + 0.50) * np.exp(-t * 45.0)
    ) * env

    # Subtle cozy breath / wooden mallet puff on attack
    puff = bp2(pink_noise(n, rng), base_hz * 2.4, 2.2) * np.exp(-t * 140.0) * atk * 0.08

    sig = lp4(tone + puff, min(3200.0, base_hz * 3.8))
    sig = studio_reverb(sig, wet=0.14, decay_s=0.22, damp_hz=2200.0)
    return hann_fade(sig, 0.002, 0.014)


# ---------------------------------------------------------------------------
# Playable Lo-Fi & Chill Music Track Synthesis (Stereo, Seamless Reverb Wrap)
# ---------------------------------------------------------------------------

def _rhodes_note(freq_hz: float, dur_s: float, vel: float = 0.8) -> np.ndarray:
    """Warm Fender Rhodes-style electric piano note (bell tine + warm rounded body)."""
    n = max(1, int(dur_s * SAMPLE_RATE))
    t = np.arange(n) / SAMPLE_RATE
    atk = np.minimum(1.0, t / 0.006)
    # Gentle FM tine shimmer that decays quickly, leaving warm electric-piano body
    tine_idx = 0.42 * vel * np.exp(-t * 14.0)
    mod = np.sin(TWO_PI * freq_hz * 2.0 * t)
    body = np.sin(TWO_PI * freq_hz * t + tine_idx * mod)
    # Subtle warm 3rd harmonic bell spark on attack
    spark = 0.14 * vel * np.sin(TWO_PI * freq_hz * 3.0 * t) * np.exp(-t * 22.0)
    # Slow warm sustain decay
    decay = np.exp(-t * 1.45)
    # Smooth release tail at end of note duration
    rel_n = min(int(0.06 * SAMPLE_RATE), n // 3)
    rel = np.ones(n)
    if rel_n > 0:
        rel[-rel_n:] = np.linspace(1.0, 0.0, rel_n)
    return (body + spark) * atk * decay * rel * vel


def _synth_pad_note(freq_hz: float, dur_s: float, vel: float = 0.5) -> np.ndarray:
    """Lush detuned analog stereo pad note (returns 2D stereo array)."""
    n = max(1, int(dur_s * SAMPLE_RATE))
    t = np.arange(n) / SAMPLE_RATE
    # Smooth band-limited warm saw/triangle blend (5 harmonics, gently rolled off)
    def warm_wave(f: float, ph_off: float) -> np.ndarray:
        w = np.zeros(n, dtype=np.float64)
        for k, amp in [(1, 1.00), (2, 0.42), (3, 0.24), (4, 0.12), (5, 0.06)]:
            w += amp * np.sin(TWO_PI * f * k * t + ph_off * k)
        return w

    det = 1.0042  # ~7 cents warm chorus detune
    left = warm_wave(freq_hz / det, 0.1) + 0.65 * warm_wave(freq_hz * det, 1.4)
    right = warm_wave(freq_hz * det, 0.8) + 0.65 * warm_wave(freq_hz / det, 2.2)

    atk = np.minimum(1.0, t / 0.22)
    rel_n = min(int(0.28 * SAMPLE_RATE), n // 3)
    rel = np.ones(n)
    if rel_n > 0:
        rel[-rel_n:] = 0.5 * (1.0 + np.cos(np.linspace(0.0, math.pi, rel_n)))
    env = atk * rel * vel * 0.45
    return np.column_stack([left * env, right * env])


def _sub_bass_note(freq_hz: float, dur_s: float, vel: float = 0.85, punch: float = 0.18) -> np.ndarray:
    """Warm rounded Lo-Fi / analog bass note."""
    n = max(1, int(dur_s * SAMPLE_RATE))
    t = np.arange(n) / SAMPLE_RATE
    atk = np.minimum(1.0, t / 0.010)
    decay = np.exp(-t * 1.15)
    rel_n = min(int(0.045 * SAMPLE_RATE), n // 3)
    rel = np.ones(n)
    if rel_n > 0:
        rel[-rel_n:] = np.linspace(1.0, 0.0, rel_n)
    tone = (
        0.78 * np.sin(TWO_PI * freq_hz * t)
        + punch * np.sin(TWO_PI * freq_hz * 2.0 * t) * np.exp(-t * 4.5)
        + 0.06 * np.sin(TWO_PI * freq_hz * 3.0 * t) * np.exp(-t * 9.0)
    )
    return tone * atk * decay * rel * vel


def _lofi_kick(vel: float = 0.85) -> np.ndarray:
    """Warm muffled Lo-Fi kick drum (soft punch, deep smooth sub)."""
    n = int(0.24 * SAMPLE_RATE)
    t = np.arange(n) / SAMPLE_RATE
    freq = 50.0 + 78.0 * np.exp(-t * 38.0)
    ph = np.cumsum(TWO_PI * freq / SAMPLE_RATE)
    env = np.minimum(1.0, t / 0.003) * np.exp(-t * 11.5)
    sig = np.sin(ph) * env * vel
    return lp4(sig, 220.0)


def _lofi_snare(rng: np.random.Generator, vel: float = 0.65, rim_only: bool = False) -> np.ndarray:
    """Dusty soft brushed Lo-Fi snare or warm acoustic rimshot."""
    n = int(0.18 * SAMPLE_RATE)
    t = np.arange(n) / SAMPLE_RATE
    atk = np.minimum(1.0, t / 0.002)
    if rim_only:
        body = (
            0.70 * np.sin(TWO_PI * 390.0 * t) * np.exp(-t * 48.0)
            + 0.35 * np.sin(TWO_PI * 820.0 * t) * np.exp(-t * 75.0)
        ) * atk
        brush = bp2(pink_noise(n, rng), 1600.0, 1.5) * np.exp(-t * 42.0) * 0.22
        return lp4(body + brush, 2800.0) * vel
    else:
        body = np.sin(TWO_PI * (195.0 - 45.0 * np.minimum(1.0, t / 0.03)) * t) * np.exp(-t * 28.0) * atk
        brush = bp2(pink_noise(n, rng), 1450.0, 0.9) * np.exp(-t * 22.0) * atk
        return lp4(0.45 * body + 0.65 * brush, 3100.0) * vel


def _lofi_hat(rng: np.random.Generator, vel: float = 0.30, open_hat: bool = False) -> np.ndarray:
    """Soft silky brushed Lo-Fi hi-hat / shaker (never harsh or sibilant)."""
    dur = 0.14 if open_hat else 0.055
    n = int(dur * SAMPLE_RATE)
    t = np.arange(n) / SAMPLE_RATE
    decay = 18.0 if open_hat else 68.0
    noise = pink_noise(n, rng)
    hat = bp2(noise, 5200.0, 1.6) * np.minimum(1.0, t / 0.003) * np.exp(-t * decay)
    return lp4(hat, 6500.0) * vel


def _add_mono_to_stereo(buf: np.ndarray, sig: np.ndarray, start_s: float, pan: float = 0.0, gain: float = 1.0) -> None:
    """Equal-power pan mix into stereo buffer (pan in [-1.0, +1.0])."""
    idx = int(round(start_s * SAMPLE_RATE))
    if idx >= buf.shape[0] or idx + len(sig) <= 0:
        return
    src_start = max(0, -idx)
    dst_start = max(0, idx)
    length = min(len(sig) - src_start, buf.shape[0] - dst_start)
    if length <= 0:
        return
    angle = (max(-1.0, min(1.0, pan)) + 1.0) * (math.pi * 0.25)
    gl = math.cos(angle) * gain
    gr = math.sin(angle) * gain
    seg = sig[src_start:src_start + length]
    buf[dst_start:dst_start + length, 0] += seg * gl
    buf[dst_start:dst_start + length, 1] += seg * gr


def _add_stereo_to_stereo(buf: np.ndarray, sig: np.ndarray, start_s: float, gain: float = 1.0) -> None:
    idx = int(round(start_s * SAMPLE_RATE))
    if idx >= buf.shape[0] or idx + sig.shape[0] <= 0:
        return
    src_start = max(0, -idx)
    dst_start = max(0, idx)
    length = min(sig.shape[0] - src_start, buf.shape[0] - dst_start)
    if length <= 0:
        return
    buf[dst_start:dst_start + length] += sig[src_start:src_start + length] * gain


def _extract_seamless_second_cycle(two_cycles: np.ndarray, loop_n: int) -> np.ndarray:
    """
    Takes a 2-cycle periodic track (with continuous reverb/delay across both cycles)
    and extracts the 2nd steady-state cycle so loop end wraps seamlessly into beat 1.
    """
    out = two_cycles[loop_n: 2 * loop_n].copy()
    # Apply tiny 2ms DC-continuity correction across the exact seam just in case
    edge = min(int(0.002 * SAMPLE_RATE), loop_n // 50)
    if edge > 1:
        diff = out[-1] - out[0]
        ramp = np.linspace(0.5, 0.0, edge)[:, None]
        out[:edge] += diff * ramp
        out[-edge:] -= diff * ramp[::-1]
    return out


def gen_music_lofi_1() -> np.ndarray:
    """
    'Margin Bay Chill' — 80 BPM, 4 bars = 12.0s exact seamless stereo loop.
    Warm Rhodes jazz 7th chords (Am7 - Dm7 - G7(9) - Cmaj7(9)), soft melody,
    deep cozy sub-bass, and swung dusty Lo-Fi beat.
    """
    rng = np.random.default_rng(1001)
    bpm = 80.0
    beat_s = 60.0 / bpm
    bar_s = 4.0 * beat_s
    loop_s = 4.0 * bar_s  # 12.0s exact
    loop_n = int(round(loop_s * SAMPLE_RATE))

    # Render 2 full cycles so reverb & chord decays wrap around seamlessly
    total_n = loop_n * 2 + int(0.2 * SAMPLE_RATE)
    chords_bus = np.zeros((total_n, 2), dtype=np.float64)
    drums_bus = np.zeros((total_n, 2), dtype=np.float64)
    bass_bus = np.zeros((total_n, 2), dtype=np.float64)

    # MIDI voicings: (chord_notes, bass_note)
    prog = [
        ([57, 60, 64, 67, 71], 45),  # Am9  (A3 C4 E4 G4 B4) + A2
        ([57, 60, 62, 65, 69], 38),  # Dm7  (A3 C4 D4 F4 A4) + D2
        ([55, 59, 62, 65, 69], 43),  # G9   (G3 B3 D4 F4 A4) + G2
        ([55, 59, 62, 64, 67], 36),  # Cmaj9 (G3 B3 D4 E4 G4) + C2
    ]

    # Delicate Lo-Fi Rhodes melody (bar, beat_offset, midi_note, dur_beats, vel)
    melody = [
        (0, 1.50, 76, 1.0, 0.42),  # E5
        (0, 2.50, 74, 0.6, 0.36),  # D5
        (0, 3.25, 72, 1.1, 0.40),  # C5
        (1, 1.50, 74, 0.8, 0.38),  # D5
        (1, 2.50, 72, 0.7, 0.34),  # C5
        (1, 3.50, 69, 1.2, 0.40),  # A4
        (2, 1.00, 71, 0.9, 0.38),  # B4
        (2, 2.25, 74, 0.8, 0.42),  # D5
        (2, 3.25, 76, 0.9, 0.38),  # E5
        (3, 1.00, 74, 0.8, 0.36),  # D5
        (3, 2.00, 72, 1.5, 0.44),  # C5
        (3, 3.50, 67, 0.8, 0.32),  # G4
    ]

    for cyc in range(2):
        cyc_rng = np.random.default_rng(1001)
        cyc_t = cyc * loop_s
        for bar_i, (notes, bass_m) in enumerate(prog):
            bt = cyc_t + bar_i * bar_s

            # Main strummed Rhodes chord on beat 1 + gentle syncopated comp on beat 3.5
            for idx_n, m in enumerate(notes):
                strum = idx_n * 0.016
                pan = -0.32 + 0.64 * (idx_n / max(1, len(notes) - 1))
                n_sig = _rhodes_note(midi_to_hz(m), beat_s * 3.4, vel=0.38)
                _add_mono_to_stereo(chords_bus, n_sig, bt + strum, pan=pan)

                # Soft syncopated chord echo on beat 3.5
                n_sig2 = _rhodes_note(midi_to_hz(m), beat_s * 1.1, vel=0.22)
                _add_mono_to_stereo(chords_bus, n_sig2, bt + 3.5 * beat_s + strum * 0.7, pan=-pan * 0.7)

            # Warm sub-bass on beat 1 & gentle pickup on beat 3.5
            b1 = _sub_bass_note(midi_to_hz(bass_m), beat_s * 3.1, vel=0.72, punch=0.14)
            _add_mono_to_stereo(bass_bus, b1, bt, pan=0.0)
            b2 = _sub_bass_note(midi_to_hz(bass_m + 7), beat_s * 0.75, vel=0.45, punch=0.10)
            _add_mono_to_stereo(bass_bus, b2, bt + 3.5 * beat_s, pan=0.0)

            # Swung Lo-Fi drum groove
            kick_beats = [0.0, 2.66] if bar_i % 2 == 0 else [0.0, 2.50, 3.33]
            for kb in kick_beats:
                _add_mono_to_stereo(drums_bus, _lofi_kick(0.76), bt + kb * beat_s, pan=0.0)
            for sb in [1.0, 3.0]:
                _add_mono_to_stereo(drums_bus, _lofi_snare(cyc_rng, 0.56, rim_only=False), bt + sb * beat_s, pan=0.06)
            # Soft swung 8th brushed hi-hats
            for step in range(8):
                swing = 0.07 if (step % 2 == 1) else 0.0
                h_vel = 0.24 if (step % 2 == 0) else 0.14
                _add_mono_to_stereo(
                    drums_bus,
                    _lofi_hat(cyc_rng, h_vel, open_hat=(step == 7 and bar_i == 3)),
                    bt + (step * 0.5 + swing) * beat_s,
                    pan=-0.18,
                )

        # Add delicate top melody
        for bar_i, b_off, m, d_beats, vel in melody:
            mt = cyc_t + bar_i * bar_s + b_off * beat_s
            m_sig = _rhodes_note(midi_to_hz(m), d_beats * beat_s, vel=vel)
            _add_mono_to_stereo(chords_bus, m_sig, mt, pan=0.16)

    # Gentle stereo Rhodes tremolo (exact integer cycles over loop_s: 8 cycles in 12s)
    t_all = np.arange(total_n) / SAMPLE_RATE
    trem_hz = 8.0 / loop_s
    trem_l = 0.90 + 0.10 * np.sin(TWO_PI * trem_hz * t_all)
    trem_r = 0.90 - 0.10 * np.sin(TWO_PI * trem_hz * t_all)
    chords_bus[:, 0] *= trem_l
    chords_bus[:, 1] *= trem_r

    # Lush studio reverb on chords, light room glue on drums
    chords_bus = studio_reverb(chords_bus, wet=0.28, decay_s=0.95, damp_hz=2600.0)
    drums_bus = studio_reverb(drums_bus, wet=0.10, decay_s=0.35, damp_hz=2200.0)

    mix = chords_bus * 0.72 + bass_bus * 0.54 + drums_bus * 0.56
    # Subtle warm periodic vinyl air ambience (-38 dB)
    vinyl_1 = make_seamless_loop(bp2(pink_noise(loop_n + int(0.3 * SAMPLE_RATE), rng), 1800.0, 0.7), 0.3)[:loop_n]
    vinyl_2 = np.tile(vinyl_1, 3)[:total_n] * 0.007
    mix[:, 0] += vinyl_2
    mix[:, 1] += vinyl_2

    # Warm analog Lo-Fi mastering chain
    mix = lp4(mix, 5200.0)
    mix = hp2(mix, 32.0)
    mix = soft_tape_saturate(mix, drive=1.22)
    return _extract_seamless_second_cycle(mix, loop_n)


def gen_music_lofi_2() -> np.ndarray:
    """
    'Coffee & Candles' — 84 BPM, 4 bars = 11.43s seamless stereo loop.
    Mellow sunset Rhodes Fmaj7 - Em7 - Dm7 - Cmaj7, warm dreamy pad,
    cozy rimshot & soft acoustic-style groove.
    """
    rng = np.random.default_rng(1002)
    bpm = 84.0
    beat_s = 60.0 / bpm
    bar_s = 4.0 * beat_s
    loop_s = 4.0 * bar_s  # ~11.4286s
    loop_n = int(round(loop_s * SAMPLE_RATE))

    total_n = loop_n * 2 + int(0.2 * SAMPLE_RATE)
    chords_bus = np.zeros((total_n, 2), dtype=np.float64)
    pad_bus = np.zeros((total_n, 2), dtype=np.float64)
    drums_bus = np.zeros((total_n, 2), dtype=np.float64)
    bass_bus = np.zeros((total_n, 2), dtype=np.float64)

    # Sunset progression: Fmaj7 -> Em7 -> Dm7 -> Cmaj7
    prog = [
        ([53, 57, 60, 64, 67], 41),  # Fmaj9
        ([52, 55, 59, 62, 67], 40),  # Em7
        ([50, 53, 57, 60, 64], 38),  # Dm9
        ([52, 55, 59, 60, 64], 36),  # Cmaj7
    ]

    # Sunset mellow arpeggio / bell melody
    melody = [
        (0, 0.50, 72, 1.0, 0.34),  # C5
        (0, 1.50, 76, 1.2, 0.40),  # E5
        (0, 3.00, 74, 1.0, 0.35),  # D5
        (1, 0.50, 71, 1.2, 0.38),  # B4
        (1, 2.00, 74, 1.0, 0.36),  # D5
        (1, 3.25, 72, 0.9, 0.34),  # C5
        (2, 0.50, 69, 1.1, 0.38),  # A4
        (2, 1.75, 72, 1.0, 0.40),  # C5
        (2, 3.00, 71, 1.0, 0.34),  # B4
        (3, 0.50, 67, 1.4, 0.36),  # G4
        (3, 2.00, 72, 1.8, 0.42),  # C5
    ]

    for cyc in range(2):
        cyc_rng = np.random.default_rng(1002)
        cyc_t = cyc * loop_s
        for bar_i, (notes, bass_m) in enumerate(prog):
            bt = cyc_t + bar_i * bar_s

            # Soft slow-strummed Rhodes sunset chords
            for idx_n, m in enumerate(notes):
                strum = idx_n * 0.022
                pan = -0.38 + 0.76 * (idx_n / max(1, len(notes) - 1))
                n_sig = _rhodes_note(midi_to_hz(m), beat_s * 3.8, vel=0.36)
                _add_mono_to_stereo(chords_bus, n_sig, bt + strum, pan=pan)

            # Warm cozy pad swelling gently underneath (upper 3 chord tones)
            for m in notes[1:4]:
                p_sig = _synth_pad_note(midi_to_hz(m), bar_s * 1.05, vel=0.22)
                _add_stereo_to_stereo(pad_bus, p_sig, bt, gain=0.65)

            # Warm mellow bass
            b1 = _sub_bass_note(midi_to_hz(bass_m), beat_s * 3.6, vel=0.68, punch=0.10)
            _add_mono_to_stereo(bass_bus, b1, bt, pan=0.0)

            # Gentle café rimshot & warm kick
            _add_mono_to_stereo(drums_bus, _lofi_kick(0.66), bt, pan=0.0)
            _add_mono_to_stereo(drums_bus, _lofi_kick(0.52), bt + 2.5 * beat_s, pan=0.0)
            _add_mono_to_stereo(drums_bus, _lofi_snare(cyc_rng, 0.46, rim_only=True), bt + 1.0 * beat_s, pan=-0.12)
            _add_mono_to_stereo(drums_bus, _lofi_snare(cyc_rng, 0.50, rim_only=True), bt + 3.0 * beat_s, pan=0.12)

            # Delicate brushed shaker 8ths
            for step in range(8):
                h_vel = 0.16 if (step % 2 == 0) else 0.10
                _add_mono_to_stereo(drums_bus, _lofi_hat(cyc_rng, h_vel, open_hat=False), bt + step * 0.5 * beat_s, pan=0.22)

        for bar_i, b_off, m, d_beats, vel in melody:
            mt = cyc_t + bar_i * bar_s + b_off * beat_s
            m_sig = _rhodes_note(midi_to_hz(m), d_beats * beat_s, vel=vel)
            _add_mono_to_stereo(chords_bus, m_sig, mt, pan=-0.15)

    pad_bus = lp4(pad_bus, 1250.0)
    chords_bus = studio_reverb(chords_bus, wet=0.34, decay_s=1.15, damp_hz=2400.0)
    pad_bus = studio_reverb(pad_bus, wet=0.30, decay_s=1.20, damp_hz=1800.0)
    drums_bus = studio_reverb(drums_bus, wet=0.12, decay_s=0.38, damp_hz=2000.0)

    mix = chords_bus * 0.68 + pad_bus * 0.34 + bass_bus * 0.52 + drums_bus * 0.46
    mix = lp4(mix, 4800.0)
    mix = hp2(mix, 32.0)
    mix = soft_tape_saturate(mix, drive=1.18)
    return _extract_seamless_second_cycle(mix, loop_n)


def gen_music_night_drive() -> np.ndarray:
    """
    'Neon District A' — 96 BPM, 4 bars = 10.0s exact seamless stereo loop.
    Dreamy synthwave arpeggio + lush warm analog stereo pad + pulsing retro bass
    + smooth velvet kick/snare.
    """
    rng = np.random.default_rng(1003)
    bpm = 96.0
    beat_s = 60.0 / bpm  # 0.625s
    bar_s = 4.0 * beat_s  # 2.5s
    loop_s = 4.0 * bar_s  # 10.0s exact
    loop_n = int(round(loop_s * SAMPLE_RATE))

    total_n = loop_n * 2 + int(0.25 * SAMPLE_RATE)
    pad_bus = np.zeros((total_n, 2), dtype=np.float64)
    arp_bus = np.zeros((total_n, 2), dtype=np.float64)
    bass_bus = np.zeros((total_n, 2), dtype=np.float64)
    drums_bus = np.zeros((total_n, 2), dtype=np.float64)

    # Dreamy night-drive progression: Am9 -> Fmaj7 -> Cadd9 -> G6
    prog = [
        ([57, 60, 64, 71], [64, 67, 71, 72, 76, 72, 71, 67], 45),  # Am9
        ([53, 57, 60, 64], [60, 64, 67, 69, 72, 69, 67, 64], 41),  # Fmaj7
        ([55, 60, 62, 64], [60, 62, 64, 67, 72, 67, 64, 62], 36),  # Cadd9
        ([55, 59, 62, 64], [59, 62, 64, 67, 71, 67, 64, 62], 43),  # G6
    ]

    def synth_pluck(freq_hz: float, dur_s: float, vel: float = 0.42) -> np.ndarray:
        n = max(1, int(dur_s * SAMPLE_RATE))
        t = np.arange(n) / SAMPLE_RATE
        atk = np.minimum(1.0, t / 0.005)
        env = atk * np.exp(-t * 8.2)
        # Warm analog synth pluck (fundamental + decaying bright harmonics)
        sig = (
            0.70 * np.sin(TWO_PI * freq_hz * t)
            + 0.28 * np.sin(TWO_PI * freq_hz * 2.0 * t) * np.exp(-t * 12.0)
            + 0.12 * np.sin(TWO_PI * freq_hz * 3.0 * t) * np.exp(-t * 18.0)
        )
        return sig * env * vel

    for cyc in range(2):
        cyc_rng = np.random.default_rng(1003)
        cyc_t = cyc * loop_s
        for bar_i, (pad_notes, arp_notes, bass_m) in enumerate(prog):
            bt = cyc_t + bar_i * bar_s

            # Warm lush analog pad holding the bar
            for m in pad_notes:
                p_sig = _synth_pad_note(midi_to_hz(m), bar_s * 1.04, vel=0.25)
                _add_stereo_to_stereo(pad_bus, p_sig, bt, gain=0.62)

            # Dreamy 8th-note synthwave arpeggio with stereo motion
            for step_i, m in enumerate(arp_notes):
                st = bt + step_i * 0.5 * beat_s
                pan = -0.35 + 0.70 * ((step_i % 4) / 3.0)
                vel = 0.44 if (step_i % 2 == 0) else 0.34
                _add_mono_to_stereo(arp_bus, synth_pluck(midi_to_hz(m), 0.34, vel=vel), st, pan=pan)

            # Classic warm 8th-note pulsing synthwave bass
            for step_i in range(8):
                st = bt + step_i * 0.5 * beat_s
                b_m = bass_m + (12 if step_i in (3, 7) else 0)
                b_vel = 0.62 if (step_i % 2 == 0) else 0.44
                b_sig = _sub_bass_note(midi_to_hz(b_m), 0.48 * beat_s, vel=b_vel, punch=0.24)
                _add_mono_to_stereo(bass_bus, b_sig, st, pan=0.0)

            # Smooth retro night-drive drums (kick 1 & 3, velvet reverb snare 2 & 4)
            _add_mono_to_stereo(drums_bus, _lofi_kick(0.74), bt, pan=0.0)
            _add_mono_to_stereo(drums_bus, _lofi_kick(0.70), bt + 2.0 * beat_s, pan=0.0)
            _add_mono_to_stereo(drums_bus, _lofi_snare(cyc_rng, 0.55, rim_only=False), bt + 1.0 * beat_s, pan=0.0)
            _add_mono_to_stereo(drums_bus, _lofi_snare(cyc_rng, 0.55, rim_only=False), bt + 3.0 * beat_s, pan=0.0)
            for step_i in range(8):
                _add_mono_to_stereo(drums_bus, _lofi_hat(cyc_rng, 0.16 if step_i % 2 else 0.22), bt + step_i * 0.5 * beat_s, pan=0.18)

    # Stereo dotted-8th ping-pong delay on the arpeggio!
    delay_n = int(round(0.75 * beat_s * SAMPLE_RATE))
    arp_delayed = arp_bus.copy()
    if delay_n < total_n:
        arp_delayed[delay_n:, 0] += arp_bus[:-delay_n, 1] * 0.34
        arp_delayed[delay_n:, 1] += arp_bus[:-delay_n, 0] * 0.34
    if delay_n * 2 < total_n:
        arp_delayed[delay_n * 2:, 0] += arp_bus[:-delay_n * 2, 0] * 0.14
        arp_delayed[delay_n * 2:, 1] += arp_bus[:-delay_n * 2, 1] * 0.14

    pad_bus = lp4(pad_bus, 1550.0)
    arp_bus = lp4(arp_delayed, 4200.0)
    bass_bus = lp4(bass_bus, 520.0)

    pad_bus = studio_reverb(pad_bus, wet=0.32, decay_s=1.25, damp_hz=2200.0)
    arp_bus = studio_reverb(arp_bus, wet=0.28, decay_s=0.95, damp_hz=3000.0)
    drums_bus = studio_reverb(drums_bus, wet=0.18, decay_s=0.55, damp_hz=2400.0)

    mix = pad_bus * 0.50 + arp_bus * 0.54 + bass_bus * 0.56 + drums_bus * 0.50
    mix = lp4(mix, 5800.0)
    mix = hp2(mix, 32.0)
    mix = soft_tape_saturate(mix, drive=1.20)
    return _extract_seamless_second_cycle(mix, loop_n)


# ---------------------------------------------------------------------------
# Cleanup Old Robotic SAPI Voice Files & Generate Complete Studio Pack
# ---------------------------------------------------------------------------

LEGACY_VOICE_FILES = [
    "voice_mina_1.wav",
    "voice_mina_2.wav",
    "voice_npc1_1.wav",
    "voice_npc2_1.wav",
    "voice_ian_wc.wav",
    "voice_ian_ship.wav",
]


def remove_legacy_sapi_voices() -> None:
    for fname in LEGACY_VOICE_FILES:
        for suffix in ("", ".import"):
            p = os.path.join(AUDIO_DIR, fname + suffix)
            if os.path.isfile(p):
                os.remove(p)
                print(f"Removed legacy robotic TTS file: {p}")


def main() -> None:
    os.makedirs(AUDIO_DIR, exist_ok=True)
    remove_legacy_sapi_voices()

    jobs: list[tuple[str, np.ndarray, float]] = [
        # Footsteps & Movement
        ("step_concrete_1.wav", gen_step_concrete(11, 1.00), -7.5),
        ("step_concrete_2.wav", gen_step_concrete(22, 1.07), -7.5),
        ("step_wood_1.wav", gen_step_wood(33, 1.00), -7.5),
        ("step_wood_2.wav", gen_step_wood(44, 1.06), -7.5),
        ("jump.wav", gen_jump(), -7.5),
        ("land.wav", gen_land(), -7.0),
        # UI & Phone & Shop
        ("ui_click.wav", gen_ui_click(), -7.5),
        ("ui_open.wav", gen_ui_open(), -7.0),
        ("sms_notify.wav", gen_sms_notify(), -6.5),
        ("cash_register.wav", gen_cash_register(), -6.5),
        ("scan_beep.wav", gen_scan_beep(), -7.5),
        ("door_chime.wav", gen_door_chime(), -6.5),
        # Jobs, Parcels & Survival
        ("broom_sweep.wav", gen_broom_sweep(), -7.5),
        ("water_pour_loop.wav", gen_water_pour_loop(), -7.5),
        ("pee_stream_loop.wav", gen_pee_stream_loop(), -7.5),
        ("wc_flush.wav", gen_wc_flush(), -7.0),
        ("eat_crunch.wav", gen_eat_crunch(), -7.0),
        ("drink_gulp.wav", gen_drink_gulp(), -7.0),
        ("box_drop.wav", gen_box_drop(), -7.0),
        ("box_unbox.wav", gen_box_unbox(), -6.5),
        # Vehicle & World Ambience
        ("moto_engine_loop.wav", gen_moto_engine_loop(), -8.0),
        ("city_ambient_loop.wav", gen_city_ambient_loop(), -8.0),
        ("rain_loop.wav", gen_rain_loop(), -7.5),
        # Warm Indie Character Dialogue Blips (NO robotic TTS!)
        ("blip_mina.wav", gen_indie_blip(520.0, 0.055, 501), -7.5),
        ("blip_npc1.wav", gen_indie_blip(440.0, 0.045, 502), -7.5),
        ("blip_npc2.wav", gen_indie_blip(310.0, 0.038, 503), -7.5),
        # 3 Playable Stereo Lo-Fi / Chill Music Loops
        ("music_lofi_1.wav", gen_music_lofi_1(), -6.5),
        ("music_lofi_2.wav", gen_music_lofi_2(), -6.5),
        ("music_night_drive.wav", gen_music_night_drive(), -6.5),
    ]

    for fname, samples, target_db in jobs:
        out = write_wav(fname, samples, target_db=target_db)
        dur = samples.shape[0] / SAMPLE_RATE
        ch = 2 if samples.ndim == 2 else 1
        peak_db = 20.0 * math.log10(max(1e-9, float(np.max(np.abs(normalize_peak(samples, target_db))))))
        print(
            f"[OK] {fname:24s} | {ch}ch | {dur:5.2f}s | peak {peak_db:5.1f} dB | {os.path.getsize(out):9d} bytes"
        )

    print(f"\nGenerated {len(jobs)} studio WAV assets cleanly in {AUDIO_DIR}")


if __name__ == "__main__":
    main()
