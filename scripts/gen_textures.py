#!/usr/bin/env python3
"""生成《玩具人出逃记》的程序化贴图（PIL + numpy，无外部素材、可复现）。

    python3 scripts/gen_textures.py        # → assets/tex/*.png

产出：
  tex_cardboard.png    瓦楞纸箱纹（噪声斑驳 + 竖向瓦楞 + 纤维点）—— 箱体
  tex_wood_floor.png   木地板（4 条板 + 木纹 + 板缝）—— 地板
  tex_crayon.png       男孩的蜡笔画（三只小人 + 太阳 + 箭头）—— 地上的纸
  tex_sticker_star.png 五角星贴纸（带白边、透明底）
  tex_soft_dot.png     柔光点（尘埃粒子用）
  tex_beam.png         光柱渐变（上亮下淡 + 两侧收边）
"""
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "tex")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(20261219)


def tile_noise(n: int, cutoff: float) -> np.ndarray:
    """循环可平铺的平滑噪声（FFT 低通），值域约 [-1, 1]。"""
    w = rng.standard_normal((n, n))
    f = np.fft.rfft2(w)
    ky = np.fft.fftfreq(n)[:, None]
    kx = np.fft.rfftfreq(n)[None, :]
    k = np.sqrt(kx ** 2 + ky ** 2)
    f /= np.sqrt(1.0 + (k * n / cutoff) ** 4)
    out = np.fft.irfft2(f, s=(n, n))
    out -= out.mean()
    return out / (np.abs(out).max() + 1e-9)


def save(arr: np.ndarray, name: str) -> None:
    """arr: HxWx3/4 float 0..1 → PNG。"""
    a = np.clip(arr, 0, 1)
    if a.shape[-1] == 4:
        img = Image.fromarray((a * 255).astype(np.uint8), "RGBA")
    else:
        img = Image.fromarray((a * 255).astype(np.uint8), "RGB")
    img.save(os.path.join(OUT, name))


def lerp(c0, c1, t):
    return np.array(c0)[None, None, :] * (1 - t[..., None]) + np.array(c1)[None, None, :] * t[..., None]


# ---------------------------------------------------------------- 瓦楞纸
def cardboard() -> None:
    n = 512
    mott = tile_noise(n, 18.0)          # 大块斑驳
    fine = tile_noise(n, 260.0)         # 细颗粒
    y = np.arange(n)[:, None]
    x = np.arange(n)[None, :]
    corr = np.sin(2 * np.pi * x * 32.0 / n) * 0.5 + 0.5   # 竖向瓦楞（32 条）
    fiber = np.where(tile_noise(n, 90.0) > 0.55, 1.0, 0.0)  # 零星纤维点

    t = np.clip(0.5 + 0.18 * mott + 0.08 * fine + 0.05 * (corr - 0.5) + 0.05 * fiber, 0, 1)
    base = lerp((0.74, 0.55, 0.32), (0.86, 0.68, 0.44), t)
    save(base, "tex_cardboard.png")


# ---------------------------------------------------------------- 木地板
def wood_floor() -> None:
    n = 512
    y = np.arange(n)[:, None].astype(np.float64)
    x = np.arange(n)[None, :].astype(np.float64)
    planks = 4
    ph = n / planks
    idx = (y // ph).astype(int) % planks
    tints = np.array([0.0, 0.035, -0.025, 0.02])[idx]        # 每块板一点色差
    gap = np.clip((np.minimum(y % ph, ph - y % ph)) / 2.5, 0, 1) ** 0.5   # 板缝 2.5px
    # 木纹：横向长波纹（每条板的相位不同）
    phase = np.array([0.3, 1.9, 3.1, 4.6])[idx]
    grain = (
        np.sin(2 * np.pi * (y * 6.0 / ph) + phase) * 0.5
        + np.sin(2 * np.pi * (x * 2.0 / n) + y * 0.11 + phase) * 0.35
        + np.sin(2 * np.pi * (x * 5.0 / n) + y * 0.27) * 0.15
    )
    noise = tile_noise(n, 120.0)
    t = np.clip(0.5 + 0.10 * grain + 0.05 * noise + tints, 0, 1)
    wood = lerp((0.60, 0.44, 0.30), (0.80, 0.62, 0.44), t)
    wood *= gap[..., None] ** 0.35
    save(wood, "tex_wood_floor.png")


# ---------------------------------------------------------------- 蜡笔画
def _crayon_line(d: ImageDraw.ImageDraw, pts, color, width=6, passes=3, jitter=2.0) -> None:
    for k in range(passes):
        off = rng.normal(0, jitter, (len(pts), 2))
        p = [(float(px + ox), float(py + oy)) for (px, py), (ox, oy) in zip(pts, off)]
        c = tuple(int(min(255, max(0, v + int(rng.integers(-12, 13))))) for v in color) + (235,)
        d.line(p, fill=c, width=width, joint="curve")


def _crayon_circle(d, cx, cy, r, color, width=6) -> None:
    pts = [(cx + r * np.cos(a), cy + r * np.sin(a)) for a in np.linspace(0, 2.5 * np.pi, 34)]
    _crayon_line(d, pts, color, width)


def _figure(d, cx, cy, s, body_color, head_r=26, tall=70) -> None:
    """一个蜡笔小人：头 + 身体 + 手 + 腿。"""
    _crayon_circle(d, cx, cy, head_r * s, body_color, 5)
    _crayon_line(d, [(cx, cy + head_r * s), (cx, cy + head_r * s + tall * s)], body_color, 6)
    _crayon_line(d, [(cx - 30 * s, cy + head_r * s + 26 * s), (cx + 30 * s, cy + head_r * s + 26 * s)], body_color, 5)
    _crayon_line(d, [(cx, cy + head_r * s + tall * s), (cx - 22 * s, cy + head_r * s + tall * s + 34 * s)], body_color, 5)
    _crayon_line(d, [(cx, cy + head_r * s + tall * s), (cx + 22 * s, cy + head_r * s + tall * s + 34 * s)], body_color, 5)
    # 两点眼睛
    d.ellipse([cx - 9 * s, cy - 7 * s, cx - 5 * s, cy - 3 * s], fill=body_color + (240,))
    d.ellipse([cx + 5 * s, cy - 7 * s, cx + 9 * s, cy - 3 * s], fill=body_color + (240,))


def crayon() -> None:
    W, H = 640, 480
    paper = np.ones((H, W, 3), dtype=np.float64) * np.array([0.985, 0.972, 0.93])
    img = Image.fromarray((np.clip(paper, 0, 1) * 255).astype(np.uint8), "RGB").convert("RGBA")
    d = ImageDraw.Draw(img, "RGBA")

    # 太阳（右上角，橙黄）
    _crayon_circle(d, 540, 82, 44, (240, 150, 40), 7)
    for a in np.linspace(0, 2 * np.pi, 9)[:-1]:
        _crayon_line(d, [(540 + 58 * np.cos(a), 82 + 58 * np.sin(a)), (540 + 86 * np.cos(a), 82 + 86 * np.sin(a))],
                     (245, 170, 50), 5)

    # 三只小人：纸人（浅蓝灰）· 木人（棕）· 金属人（深蓝灰）
    _figure(d, 150, 200, 1.0, (70, 120, 170))
    _figure(d, 300, 190, 1.12, (150, 90, 45))
    _figure(d, 450, 205, 1.0, (60, 70, 95))

    # 地面（绿蜡笔线）+ 一个小玩具箱（棕框）
    _crayon_line(d, [(40, 400), (600, 396)], (80, 150, 70), 8)
    _crayon_line(d, [(455, 320), (560, 318), (562, 398), (452, 398), (455, 320)], (170, 110, 50), 6)

    # 蜡笔箭头：从三只 → 右侧箱子
    _crayon_line(d, [(180, 320), (420, 300)], (200, 50, 40), 7)
    _crayon_line(d, [(395, 275), (425, 300), (392, 322)], (200, 50, 40), 7)

    # —— 蜡笔质感：纸纹 + 蜡粒侵蚀（把干净的线稿「磨」出颗粒与断续）——
    img = img.filter(ImageFilter.GaussianBlur(0.8))
    a = np.asarray(img).astype(np.float64) / 255.0
    n = tile_noise(1024, 240.0)[:H, :W]                      # 细蜡粒
    n2 = tile_noise(1024, 60.0)[:H, :W]                      # 大块涂抹/压痕
    pa = np.asarray(Image.open(os.path.join(OUT, "tex_crayon.png"))) if False else None
    alpha = a[..., 3]
    alpha = alpha * np.clip(0.42 + 0.5 * n + 0.25 * n2, 0.0, 1.0)
    paper_n = np.clip(tile_noise(1024, 90.0)[:H, :W], -1, 1) * 0.035
    paper = np.array([0.985, 0.972, 0.93])[None, None, :] + paper_n[..., None]
    rgb = a[..., :3] * alpha[..., None] + paper * (1.0 - alpha[..., None])
    save(rgb, "tex_crayon.png")


# ---------------------------------------------------------------- 贴纸 / 粒子 / 光柱
def sticker_star() -> None:
    S = 128
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    cx = cy = S / 2
    for scale, col in [(1.0, (255, 255, 255, 255)), (0.86, (250, 196, 52, 255)), (0.62, (255, 216, 96, 255))]:
        pts = []
        for i in range(10):
            r = (S * 0.46) * scale * (1.0 if i % 2 == 0 else 0.45)
            a = -np.pi / 2 + i * np.pi / 5
            pts.append((cx + r * np.cos(a), cy + r * np.sin(a)))
        d.polygon(pts, fill=col)
    img.save(os.path.join(OUT, "tex_sticker_star.png"))


def soft_dot() -> None:
    S = 64
    y, x = np.mgrid[0:S, 0:S]
    r = np.sqrt((x - S / 2 + 0.5) ** 2 + (y - S / 2 + 0.5) ** 2) / (S / 2)
    a = np.clip(1.0 - r, 0, 1) ** 2.2
    arr = np.zeros((S, S, 4))
    arr[..., :3] = 1.0
    arr[..., 3] = a
    save(arr, "tex_soft_dot.png")


def beam() -> None:
    W, H = 96, 256
    y, x = np.mgrid[0:H, 0:W]
    top = 1.0 - (y / (H - 1.0))                       # 上亮下淡
    side = np.cos((x / (W - 1.0) - 0.5) * np.pi) ** 1.6  # 两侧收边
    a = np.clip(top ** 1.15 * side, 0, 1) * 0.85
    arr = np.zeros((H, W, 4))
    arr[..., :3] = np.array([1.0, 0.96, 0.82])[None, None, :]
    arr[..., 3] = a
    save(arr, "tex_beam.png")


# ---------------------------------------------------------------- 箱上标签 / 胶带
def label_toys() -> None:
    """手写「TOYS」标签（Marker Felt，像小孩/家长用马克笔写的），贴在箱外壁。"""
    from PIL import ImageFont

    W, H = 384, 224
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # 底：一块微微歪的旧纸
    paper = np.ones((H, W, 3)) * np.array([0.975, 0.955, 0.90])
    paper += np.clip(tile_noise(512, 200.0)[:H, :W], -1, 1)[..., None] * 0.02
    pil_paper = Image.fromarray((np.clip(paper, 0, 1) * 255).astype(np.uint8), "RGB").convert("RGBA")
    mask = Image.new("L", (W, H), 0)
    ImageDraw.Draw(mask).rounded_rectangle([4, 4, W - 5, H - 5], radius=18, fill=255)
    img.paste(pil_paper, (0, 0), mask)
    d.rounded_rectangle([4, 4, W - 5, H - 5], radius=18, outline=(120, 100, 78, 170), width=3)
    try:
        f1 = ImageFont.truetype("/System/Library/Fonts/Supplemental/MarkerFelt.ttc", 118)
        f2 = ImageFont.truetype("/System/Library/Fonts/Supplemental/MarkerFelt.ttc", 40)
        d.text((30, 34), "TOYS", font=f1, fill=(48, 36, 26, 235))
        d.text((250, 158), "paper", font=f2, fill=(150, 70, 40, 210))
    except Exception as e:      # 没装字体就退化为网格，不至于失败
        print("label font fallback:", e)
        d.rectangle([40, 70, 340, 160], outline=(60, 45, 30, 230), width=6)
    img.save(os.path.join(OUT, "tex_label.png"))


def tape() -> None:
    """打包胶带：半透明米黄条，带一点纵纹。"""
    W, H = 256, 64
    n = tile_noise(256, 90.0)[:H, :W]
    arr = np.zeros((H, W, 4))
    arr[..., 0] = 0.96
    arr[..., 1] = 0.90
    arr[..., 2] = 0.68
    arr[..., 3] = np.clip(0.42 + 0.16 * n, 0.18, 0.62)
    # 两端锯齿（撕断的胶带）
    x = np.arange(W)[None, :]
    edge = (np.sin(x * 0.9) * 3.0).astype(int)
    yy = np.arange(H)[:, None]
    mask = ((yy > edge) & (yy < H - edge)).astype(float)
    arr[..., 3] *= mask
    save(arr, "tex_tape.png")


def main() -> None:
    cardboard()
    wood_floor()
    crayon()
    sticker_star()
    soft_dot()
    beam()
    label_toys()
    tape()
    total = sum(os.path.getsize(os.path.join(OUT, f)) for f in os.listdir(OUT) if f.endswith(".png"))
    print(f"生成 {len([f for f in os.listdir(OUT) if f.endswith('.png')])} 张贴图 → {OUT} ({total / 1024:.0f} KB)")


if __name__ == "__main__":
    main()
