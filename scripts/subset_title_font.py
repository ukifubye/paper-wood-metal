#!/usr/bin/env python3
"""生成标题页专用子集字体：

    python3 scripts/subset_title_font.py <KNBobohei-Bold.ttf> <Baloo2[wght].ttf>

  assets/fonts/Title.ttf       猫啃波波黑 Bold，只留主标题「玩具人出逃记」6 个字（KN Bobohei，OFL 1.1）
  assets/fonts/TitleLatin.ttf  Baloo 2 固定到 ExtraBold(wght=800)，只留 ASCII（SIL OFL 1.1）

改主标题文案时重跑本脚本（把新字加进 CN_TEXT）。
"""
import sys
from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont

CN_SRC = sys.argv[1] if len(sys.argv) > 1 else "build/fontsrc/KNBobohei-Bold.ttf"
LAT_SRC = sys.argv[2] if len(sys.argv) > 2 else "build/fontsrc/Baloo2[wght].ttf"
CN_TEXT = "玩具人出逃记"
CN_OUT = "assets/fonts/Title.ttf"
LAT_OUT = "assets/fonts/TitleLatin.ttf"


def do_subset(font, text, out):
    opts = subset.Options()
    opts.layout_features = ["kern", "liga"]
    opts.name_IDs = ["*"]
    opts.notdef_outline = True
    s = subset.Subsetter(opts)
    s.populate(text=text)
    s.subset(font)
    font.save(out)
    return len(set(TTFont(out).getBestCmap()))


# ---- 中文主标题 ----
f = TTFont(CN_SRC)
n = do_subset(f, CN_TEXT, CN_OUT)
miss = [c for c in CN_TEXT if ord(c) not in TTFont(CN_OUT).getBestCmap()]
print("Title.ttf 字符数:", n, "缺字:", miss)

# ---- 英文副标题：Baloo 2 → ExtraBold 静态实例 → ASCII 子集 ----
g = TTFont(LAT_SRC)
if "fvar" in g:
    g = instantiateVariableFont(g, {"wght": 800})
n2 = do_subset(g, "".join(chr(c) for c in range(0x20, 0x7F)), LAT_OUT)
print("TitleLatin.ttf 字符数:", n2, "族名:", TTFont(LAT_OUT)["name"].getDebugName(4))
