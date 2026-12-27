# 字体与授权

| 文件 | 字体 | 来源 | 授权 | 用在哪 |
|---|---|---|---|---|
| `CJK.ttf` | Noto Sans SC（子集，1034 字） | Google / Adobe | SIL OFL 1.1 | 全部 UI 文字 |
| `Title.ttf` | 猫啃波波黑 Bold KN Bobohei Bold（子集：仅「玩具人出逃记」6 字） | 猫啃网 maoken-fonts/KNBobohei | SIL OFL 1.1（见 `licenses/OFL-KNBobohei.txt`） | 标题页主标题（逐字手绘化排版） |
| `TitleLatin.ttf` | Baloo 2 ExtraBold（可变字体固定到 wght=800，子集：ASCII） | EkType / Google Fonts | SIL OFL 1.1（见 `licenses/OFL-Baloo2.txt`） | 标题页英文名 TOYS RUN |

重新生成标题字体子集（改了主标题文案要重跑）：

```bash
python3 scripts/subset_title_font.py build/fontsrc/KNBobohei-Bold.ttf 'build/fontsrc/Baloo2[wght].ttf'
godot --headless --path . --import
```

（`build/fontsrc/` 是原始字体缓存，不进仓库：猫啃波波黑 Bold、Baloo2[wght].ttf。）
