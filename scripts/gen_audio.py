#!/usr/bin/env python3
"""合成《玩具人出逃记》全部音频（11 个 SFX + 1 首循环 BGM）。纯 numpy、无外部素材、固定随机种子可复现。

    python3 scripts/gen_audio.py        # → assets/audio/sfx_*.wav、bgm_toybox.wav

合成工具（Loop / env_adsr / bell / pad_note / bass_note / reverb / lowpass / finish）与
~/magic_machines/scripts/gen_bgm.py 是同一套写法（自家项目，可复用）。
全部 22.05 kHz / 16 位 / 单声道；SFX 每个几 KB，BGM 约 1 MB。
"""
import os
import sys
import wave

import numpy as np

SR = 22050
OUT_DIR = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "audio")


# ------------------------------------------------------------------ 基础工具
def midi_hz(n: float) -> float:
    return 440.0 * 2.0 ** ((n - 69.0) / 12.0)


def t_axis(dur: float) -> np.ndarray:
    return np.arange(int(round(dur * SR))) / SR


def sweep(f0: float, f1: float, dur: float, curve: float = 1.0):
    """频率 f0→f1 的扫频：返回 (t, phase)。"""
    t = t_axis(dur)
    f = f0 + (f1 - f0) * (t / dur) ** curve
    return t, 2 * np.pi * np.cumsum(f) / SR


def lp_noise(x: np.ndarray, cut: float) -> np.ndarray:
    """频域一阶低通（循环，首尾连续）。"""
    spec = np.fft.rfft(x)
    fr = np.fft.rfftfreq(len(x), 1.0 / SR)
    return np.fft.irfft(spec / np.sqrt(1.0 + (fr / cut) ** 4), n=len(x))


class Loop:
    """固定长度的循环缓冲，写入时自动环绕（尾音绕回开头 → 循环无缝）。"""

    def __init__(self, seconds: float):
        self.n = int(round(seconds * SR))
        self.buf = np.zeros(self.n, dtype=np.float64)

    def add(self, start_s: float, sig: np.ndarray, gain: float = 1.0) -> None:
        start = int(round(start_s * SR)) % self.n
        sig = sig * gain
        i = 0
        while i < len(sig):
            take = min(len(sig) - i, self.n - start)
            self.buf[start:start + take] += sig[i:i + take]
            i += take
            start = 0


def env_adsr(n: int, a: float, d: float, s: float, r: float) -> np.ndarray:
    t = np.arange(n) / SR
    dur = n / SR
    e = np.where(t < a, t / max(a, 1e-6), 1.0)
    e = np.where((t >= a) & (t < a + d), 1.0 - (1.0 - s) * (t - a) / max(d, 1e-6), e)
    e = np.where(t >= a + d, s, e)
    return e * np.clip((dur - t) / max(r, 1e-6), 0.0, 1.0)


def bell(freq: float, dur: float) -> np.ndarray:
    """八音盒铃音：简单 FM（2:1），快衰减。"""
    t = t_axis(dur)
    mod = np.sin(2 * np.pi * freq * 2.0 * t) * 1.4 * np.exp(-5.0 * t)
    return np.sin(2 * np.pi * freq * t + mod) * np.exp(-3.4 * t) * 0.5


def pad_note(freq: float, dur: float, rng: np.random.Generator, bright: float = 0.5) -> np.ndarray:
    """垫音：3 个略失谐的加法合成音（前 8 个谐波），慢起慢收。"""
    n = int(dur * SR)
    t = np.arange(n) / SR
    out = np.zeros(n)
    for detune in (-0.07, 0.0, 0.07):
        f = freq * (1.0 + detune * 0.01)
        ph = rng.uniform(0, 2 * np.pi)
        for h in range(1, 9):
            out += np.sin(2 * np.pi * f * h * t + ph * h) * (bright ** (h - 1)) / h
    out *= 1.0 + 0.06 * np.sin(2 * np.pi * 0.35 * t + rng.uniform(0, 6.28))
    return out * env_adsr(n, 0.9, 0.5, 0.8, 1.2) * 0.12


def bass_note(freq: float, dur: float) -> np.ndarray:
    n = int(dur * SR)
    t = np.arange(n) / SR
    out = np.sin(2 * np.pi * freq * t) + 0.3 * np.sin(2 * np.pi * freq * 2 * t) * np.exp(-3 * t)
    return out * env_adsr(n, 0.015, 0.18, 0.65, min(0.15, dur * 0.35)) * 0.5


def shaker(rng: np.random.Generator) -> np.ndarray:
    n = int(0.06 * SR)
    t = np.arange(n) / SR
    noise = np.diff(rng.standard_normal(n), prepend=0.0)
    return noise * np.exp(-38.0 * t) * 0.2


def reverb(buf: np.ndarray, seconds: float, wet: float, rng: np.random.Generator) -> np.ndarray:
    n = len(buf)
    ir_n = int(seconds * SR)
    t = np.arange(ir_n) / SR
    ir = rng.standard_normal(ir_n) * np.exp(-3.2 * t / seconds)
    ir = np.diff(ir, prepend=0.0) * 0.5 + ir * 0.5
    ir /= np.sqrt(np.sum(ir ** 2))
    irp = np.zeros(n)
    irp[:ir_n] = ir[:n]
    wet_sig = np.real(np.fft.ifft(np.fft.fft(buf) * np.fft.fft(irp)))
    return buf * (1.0 - wet) + wet_sig * wet


def lowpass(buf: np.ndarray, cutoff: float) -> np.ndarray:
    spec = np.fft.rfft(buf)
    freqs = np.fft.rfftfreq(len(buf), 1.0 / SR)
    return np.fft.irfft(spec / np.sqrt(1.0 + (freqs / cutoff) ** 4), n=len(buf))


def finish(buf: np.ndarray, peak: float = 0.7, fade_ms: float = 4.0) -> np.ndarray:
    buf = buf - np.mean(buf)
    buf = np.tanh(buf * 1.1) / np.tanh(1.1)
    buf = buf / max(1e-9, np.max(np.abs(buf))) * peak
    k = int(SR * fade_ms / 1000.0)            # 首尾各 4ms 淡入淡出，避免「咔」的爆音
    if k > 1 and len(buf) > 2 * k:
        buf[:k] *= np.linspace(0.0, 1.0, k)
        buf[-k:] *= np.linspace(1.0, 0.0, k)
    return buf


def save_wav(path: str, buf: np.ndarray) -> None:
    os.makedirs(os.path.dirname(path), exist_ok=True)
    pcm = (np.clip(buf, -1, 1) * 32767).astype("<i2")
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())


# ------------------------------------------------------------------ SFX
def sfx_switch() -> np.ndarray:
    """切角色：玩具电子「哔—哔」（方波，上行两音）。"""
    def blip(f: float, dur: float) -> np.ndarray:
        t = t_axis(dur)
        sq = np.sign(np.sin(2 * np.pi * f * t)) * 0.55 + 0.45 * np.sin(2 * np.pi * f * 2 * t)
        return sq * np.minimum(1.0, t / 0.004) * np.exp(-t / 0.045) * 0.5

    return finish(np.concatenate([blip(880.0, 0.055), np.zeros(int(0.006 * SR)), blip(1318.5, 0.08)]), 0.5)


def sfx_jump() -> np.ndarray:
    """跳：短促上扬的「啵」。"""
    rng = np.random.default_rng(11)
    t, ph = sweep(300.0, 640.0, 0.16)
    tone = np.sin(ph) + 0.25 * np.sin(2 * ph)
    click = rng.uniform(-1, 1, len(t)) * np.exp(-t / 0.005) * 0.15
    return finish(tone * np.minimum(1.0, t / 0.006) * np.exp(-t / 0.055) + click, 0.5)


def sfx_land() -> np.ndarray:
    """落地：很轻的一声「咚」（玩具落地）。"""
    t, ph = sweep(150.0, 70.0, 0.12)
    return finish(np.sin(ph) * np.exp(-t / 0.028), 0.4)


def sfx_glide() -> np.ndarray:
    """纸人滑翔：1 秒无缝循环的柔风（低通噪声 + 2 个整周期的呼吸）。"""
    rng = np.random.default_rng(12)
    n = SR
    t = np.arange(n) / SR
    w = lp_noise(rng.standard_normal(n), 1100.0)
    w /= np.max(np.abs(w))
    w *= 1.0 + 0.3 * np.sin(2 * np.pi * 2.0 * t)      # 2 Hz × 1 s = 2 个整周期 → 首尾相接
    return finish(w, 0.45, fade_ms=0.0)


def sfx_slip() -> np.ndarray:
    """纸人溜缝：噪声下扫（高→低）+ 纸张抖动。"""
    rng = np.random.default_rng(13)
    dur = 0.5
    n = int(dur * SR)
    t = np.arange(n) / SR
    noise = rng.standard_normal(n)
    hi, lo = lp_noise(noise, 4200.0), lp_noise(noise, 650.0)
    mix = hi * (1 - t / dur) + lo * (t / dur)
    mix /= np.max(np.abs(mix))
    env = np.minimum(1.0, t / 0.012) * np.exp(-t / 0.17)
    flutter = 1.0 + 0.45 * np.sin(2 * np.pi * 22.0 * t) * np.exp(-t / 0.3)
    return finish(mix * env * flutter, 0.55)


def sfx_grow() -> np.ndarray:
    """木人生长：上行的「噜噜噜」颤音 + 碎叶沙沙。"""
    rng = np.random.default_rng(14)
    dur = 0.8
    n = int(dur * SR)
    t = np.arange(n) / SR
    f = 160.0 * (3.4 ** (t / dur))
    ph = 2 * np.pi * np.cumsum(f) / SR
    tone = np.sin(ph) + 0.3 * np.sin(2 * ph)
    env = np.minimum(1.0, t / 0.05) * np.clip((dur - t) / 0.25, 0.0, 1.0)
    trem = 1.0 + 0.5 * np.sin(2 * np.pi * 13.0 * t)
    leaves = lp_noise(rng.standard_normal(n), 5200.0)
    leaves /= np.max(np.abs(leaves))
    return finish((tone * trem * 0.6 + leaves * 0.35) * env, 0.55)


def sfx_climb() -> np.ndarray:
    """木人攀藤：三下上行的「蹬、蹬、蹬」。"""
    rng = np.random.default_rng(15)
    dur = 0.55
    n = int(dur * SR)
    buf = np.zeros(n)
    m = int(0.16 * SR)
    tt = np.arange(m) / SR
    for i, f0 in enumerate([400.0, 520.0, 660.0]):
        st = int(i * 0.12 * SR)
        seg = np.sin(2 * np.pi * f0 * tt) * np.exp(-tt / 0.03) + rng.standard_normal(m) * np.exp(-tt / 0.015) * 0.45
        buf[st:st + m] += seg
    return finish(buf, 0.5)


def sfx_plate() -> np.ndarray:
    """金属人踩压力板：低频「咚」+ 机械「咔」。"""
    rng = np.random.default_rng(16)
    t, ph = sweep(155.0, 55.0, 0.28)
    thud = np.sin(ph) * np.exp(-t / 0.06)
    click = rng.uniform(-1, 1, len(t)) * np.exp(-t / 0.004) * 0.4
    return finish(thud + click, 0.6)


def sfx_gate() -> np.ndarray:
    """右侧小门翻下：木头吱呀 → 0.72s 处「咚」落地。"""
    rng = np.random.default_rng(17)
    dur = 0.95
    n = int(dur * SR)
    t = np.arange(n) / SR
    f = 150.0 + 60.0 * np.sin(2 * np.pi * 1.6 * t) + 40.0 * t
    ph = 2 * np.pi * np.cumsum(f) / SR
    creak = (np.sign(np.sin(ph)) * 0.35 + np.sin(ph) * 0.5) * (1.0 + 0.4 * np.sin(2 * np.pi * 28.0 * t))
    creak *= np.clip(t / 0.05, 0.0, 1.0) * np.clip((0.78 - t) / 0.15, 0.0, 1.0)
    buf = creak * 0.55
    t2 = np.arange(int(0.25 * SR)) / SR
    thud = np.sin(2 * np.pi * 70.0 * t2) * np.exp(-t2 / 0.05) * 0.9
    st = int(0.72 * SR)
    seg = min(len(thud), n - st)
    buf[st:st + seg] += thud[:seg]
    return finish(buf + lp_noise(rng.standard_normal(n), 2500.0) * 0.1 * np.clip(t / 0.05, 0, 1) * np.clip((0.8 - t) / 0.2, 0, 1), 0.6)


def sfx_win() -> np.ndarray:
    """通关：八音盒琶音 C-E-G-C-E + 暖和弦垫。"""
    buf = np.zeros(int(2.4 * SR))
    for i, m in enumerate([72, 76, 79, 84, 88]):
        b = bell(midi_hz(m), 1.9)
        st = int(i * 0.105 * SR)
        buf[st:st + len(b)] += b * (0.8 if i < 4 else 0.55)
    t = np.arange(len(buf)) / SR
    chord = sum(np.sin(2 * np.pi * midi_hz(m) * t) for m in (60, 64, 67, 72)) * 0.055
    chord *= np.clip((t - 0.42) / 0.35, 0.0, 1.0) * np.exp(-np.clip(t - 0.42, 0.0, None) / 0.7)
    return finish(buf * 0.5 + chord, 0.72)


def sfx_reset() -> np.ndarray:
    """重置（R）：两声下行的轻音。"""
    def blip(f: float, dur: float) -> np.ndarray:
        t = t_axis(dur)
        return np.sin(2 * np.pi * f * t) * np.minimum(1.0, t / 0.005) * np.exp(-t / 0.05) * 0.5

    return finish(np.concatenate([blip(700.0, 0.07), np.zeros(int(0.008 * SR)), blip(420.0, 0.11)]), 0.45)


# ------------------------------------------------------------------ BGM：玩具箱主题
def sfx_shock() -> np.ndarray:
    """电击「嗞啦」：高频噪声 + 抖动锯齿嗡。"""
    rng = np.random.default_rng(21)
    dur = 0.42
    n = int(dur * SR)
    t = np.arange(n) / SR
    buzz = np.sign(np.sin(2 * np.pi * 105.0 * t + 0.9 * np.sin(2 * np.pi * 41.0 * t)))
    noise = lp_noise(rng.standard_normal(n), 7000.0)
    noise /= np.max(np.abs(noise))
    mix = (noise * 0.55 + buzz * 0.25) * (1.0 + 0.6 * np.sin(2 * np.pi * 47.0 * t))
    env = np.minimum(1.0, t / 0.006) * np.exp(-t / 0.12)
    return finish(mix * env, 0.6)


def sfx_fan() -> np.ndarray:
    """风扇转动的循环风声（无缝 loop：整数周期正弦 + 周期噪声 + 叶片 10Hz 调制）。"""
    rng = np.random.default_rng(22)
    dur = 1.2
    n = int(dur * SR)
    t = np.arange(n) / SR
    hum = 0.5 * np.sin(2 * np.pi * 95.0 * t) + 0.28 * np.sin(2 * np.pi * 190.0 * t + 0.4)
    freqs = np.arange(60.0, 6000.0, 20.0) / dur          # 每 dur 秒整数个周期 → 首尾严丝合缝
    amps = 1.0 / np.sqrt(freqs / 60.0)
    ph = rng.uniform(0.0, 2 * np.pi, freqs.size)
    noise = (amps[None, :] * np.sin(2 * np.pi * freqs[None, :] * t[:, None] + ph[None, :])).sum(axis=1)
    noise /= np.max(np.abs(noise))
    mod = 1.0 + 0.22 * np.sin(2 * np.pi * 10.0 * t)
    buf = (hum * 0.5 + noise * 0.6) * mod
    return finish(buf, 0.5, 0.0)                         # fade_ms=0：循环音不能有淡入淡出


def bgm_toybox() -> np.ndarray:
    """「纸箱里的小早晨」：C 大调 · 84 BPM · 8 小节 · 22.9 秒循环。八音盒 + 软垫音 + 轻沙锤。"""
    rng = np.random.default_rng(20261219)
    bpm = 84.0
    beat = 60.0 / bpm
    bar = beat * 4
    bars = 8
    loop = Loop(bar * bars)
    prog = [
        (48, [60, 64, 67]),   # C
        (45, [57, 60, 64]),   # Am
        (41, [57, 60, 65]),   # F
        (43, [55, 59, 62]),   # G
        (48, [60, 64, 67]),   # C
        (40, [59, 64, 67]),   # Em
        (41, [57, 60, 65]),   # F
        (43, [55, 59, 62]),   # G
    ]
    for i, (root, chord) in enumerate(prog):
        t0 = i * bar
        for note in chord:
            loop.add(t0, pad_note(midi_hz(note), bar + 1.2, rng, 0.5), 0.85)
        loop.add(t0, bass_note(midi_hz(root), bar * 0.92), 0.8)
        arp = [chord[0] + 12, chord[1] + 12, chord[2] + 12, chord[1] + 12]
        for k in range(8):
            loop.add(t0 + k * beat / 2, bell(midi_hz(arp[k % 4]), 1.4), 0.085 + (0.03 if k % 4 == 0 else 0.0))
            loop.add(t0 + k * beat / 2, shaker(rng), 0.16 if k % 2 == 0 else 0.09)
    # 主题旋律（C 大调五声：C D E G A）
    melody = [
        (0, 0.0, 76), (0, 1.5, 79), (0, 2.0, 76), (0, 3.0, 72),
        (1, 0.0, 79), (1, 1.0, 81), (1, 2.0, 79), (1, 3.0, 76),
        (2, 0.0, 77), (2, 1.0, 81), (2, 2.0, 79), (2, 3.5, 76),
        (3, 0.0, 74), (3, 2.0, 79),
        (4, 0.0, 76), (4, 1.5, 79), (4, 2.0, 84), (4, 3.0, 79),
        (5, 0.0, 76), (5, 1.0, 79), (5, 2.0, 74), (5, 3.0, 76),
        (6, 0.0, 77), (6, 1.0, 81), (6, 2.0, 79), (6, 3.0, 77),
        (7, 0.0, 79), (7, 2.0, 72),
    ]
    for bar_i, beats, note in melody:
        loop.add(bar_i * bar + beats * beat, bell(midi_hz(note), 1.9), 0.22)
    buf = loop.buf
    buf = reverb(buf, 2.0, 0.3, rng)
    buf = lowpass(buf, 7000.0)
    return finish(buf, 0.72, fade_ms=0.0)


def report(name: str, buf: np.ndarray) -> None:
    seam = abs(buf[0] - buf[-1])
    rms = float(np.sqrt(np.mean(buf ** 2)))
    print(f"{name:18s} {len(buf) / SR:5.2f}s  peak={np.max(np.abs(buf)):.2f}  rms={rms:.3f}  seam={seam:.4f}")


def main() -> int:
    sfx = {
        "sfx_switch.wav": sfx_switch(),
        "sfx_jump.wav": sfx_jump(),
        "sfx_land.wav": sfx_land(),
        "sfx_glide.wav": sfx_glide(),
        "sfx_slip.wav": sfx_slip(),
        "sfx_grow.wav": sfx_grow(),
        "sfx_climb.wav": sfx_climb(),
        "sfx_plate.wav": sfx_plate(),
        "sfx_gate.wav": sfx_gate(),
        "sfx_win.wav": sfx_win(),
        "sfx_reset.wav": sfx_reset(),
        "sfx_shock.wav": sfx_shock(),
        "sfx_fan.wav": sfx_fan(),
    }
    for fname, buf in sfx.items():
        save_wav(os.path.join(OUT_DIR, fname), buf)
        report(fname, buf)
    bgm = bgm_toybox()
    save_wav(os.path.join(OUT_DIR, "bgm_toybox.wav"), bgm)
    report("bgm_toybox.wav", bgm)
    total = sum(os.path.getsize(os.path.join(OUT_DIR, f)) for f in list(sfx) + ["bgm_toybox.wav"])
    print(f"total {total / 1024:.0f} KB → {OUT_DIR}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
