# 玩具人出逃记 Paper·Wood·Metal — M1 美术验证房

3D 玩具屋微缩景（diorama）+ 单人三只切换解谜（Lost Vikings 范式）。
当前进度：**M1 美术验证房** —— 玩具箱一房，三只主角已换成 Tripo 生成的 1K 贴图 GLB，带程序化「玩具感」动效。

- 设计稿：`docs/design-v0.2.md` · 开发日志：`docs/devlog.md`
- 引擎：Godot 4.7.2（GDScript，GL Compatibility，可导出 Web）
- 已验证：逻辑测试 35/35 ✅ · 输入链路（含相机相对）✅ · 相机（旋转/俯仰/平移/缩放/触屏双指）✅ · Web 导出（index.pck 5.7MB）+ 浏览器实跑 ✅

## 运行

```bash
# 桌面打开
godot --path .

# 无头逻辑测试（23 项）
godot --headless --path . --script res://tests/test_m0.gd

# 输入链路冒烟（注入 D 键，纸人应右移并转身）
godot --headless --path . --script res://tests/test_input.gd

# 截图（非无头）
godot --path . --resolution 1280x720 --script res://tests/capture.gd -- "$PWD/screenshots/m1_initial.png" [slip|win]
godot --path . --resolution 900x900  --script res://tests/capture_chars.gd -- "$PWD/screenshots/m1_char"   # 三只近景

# Web 导出 + 本地预览
godot --headless --path . --export-release "Web" build/web/index.html
cd build/web && python3 -m http.server 8765   # 打开 http://localhost:8765/index.html
```

## 操作

| 按键 | 动作 |
|---|---|
| WASD / 方向键 | 移动当前角色 |
| 空格 | 跳；纸人在空中**长按** = 滑翔 |
| E | 情境互动（溜缝 / 生长 / 攀藤） |
| 1 · 2 · 3 | 切换角色（未操控的两只原地定格） |
| 长按 Q / Tab | 视角连续旋转（逆时针 / 顺时针 120°/s；WASD 始终是屏幕方向） |
| 左键拖动 | 横向 = 旋转视角，纵向 = 调俯仰（往下拖更俯视；22°~85°） |
| 右键 / 中键拖动 | 平移镜头（限制在房间范围内） |
| 滚轮 / 触控板双指捏合 / 双指滑动 | 拉近 / 拉远（距离 7~30） |
| 触屏 | 单指 = 拖动旋转；双指捏合 = 缩放；双指拖动 = 平移 |
| Z / X | 俯仰 − / +（按住连续 40°/s） |
| C | 视角复位（目标点 / 旋转 / 俯仰 / 距离全回默认） |
| R | 重置本房间（含视角复位） |

## 通关流程（玩具箱）

1. **纸人**：走到箱内右前角"缝"下 → E 溜缝 → 落到箱盖上 → 走到盖沿跳下、长按空格滑翔到地面
2. **木人**：走到箱底后角的土堆 → E 生长（长出藤梯）→ 走到右侧藤下 → E 攀藤出箱
3. **金属人**：太重爬不了藤 → 走到箱内左后角的**压力板**上 → 右侧小门翻下变成斜坡 → 走门出去
4. 三只都站上右侧**橙色地毯** → 通关

## 目录

```
src/main.gd            场景搭建 / 状态机 / 互动 / HUD（纯代码建场景）
src/toy_char.gd        CharacterBody3D 控制器（移动 / 跳跃 / 滑翔 / 程序化动效 / 相机相对输入）
src/camera_rig.gd      轨道相机（yaw + 固定俯仰 38° + 距离 16.5，阻尼；Tab/Q/拖动/C）
assets/models/         ch_paper.glb / ch_wood.glb / ch_metal.glb（Tripo，2K 贴图）
assets/fonts/CJK.ttf   嵌入字体子集（Web 必需，否则中文变豆腐块）
tests/test_m0.gd       无头逻辑测试（20 项）
tests/capture.gd       截图探针（整房）
tests/capture_chars.gd 三只主角近景截图
tests/capture_anim.gd 程序化动效 20 帧序列（做 GIF）
tests/capture_views.gd 四个机位截图（0/90/180/−90）
tests/capture_cam_states.gd 相机状态截图（俯仰低/高、拉近、平移）
tests/test_input.gd 输入冒烟（注入按键 → 位移 + 朝向）
tests/inspect_models.gd GLB 包围盒/材质探查
scripts/subset_font.py 重新生成中文字体子集（Noto Sans SC，SIL OFL）
docs/design-v0.2.md    设计稿 v0.2
docs/devlog.md         开发日志
art/                   概念图与 Tripo 中间产物（含 backup_2k/；本地，.gitignore / .gdignore）
screenshots/           本地截图（不进包）
```

## 已知约定 / 坑

- **GLB 朝向**：Tripo 出的三只默认朝 ±X，进游戏统一 `rotation.y = -90°` 才面对镜头（+Z）。
- **GLB 缩放**：模型 height=1.0、原点在脚底 → `scale = 角色高`；胶囊碰撞不变。
- **贴图 1K**：GLB 内嵌图已降到 1024² JPEG；改完要 `rm -rf .godot && --import` 重导（2K 原版在 `art/tripo/backup_2k/`）。降采样后须把 `images[].mimeType` 改成 `image/jpeg`，否则 Godot 解出 .png 却装 JPEG 报 Not a PNG file。
- **动效层级**：`Model`（包裹层，动效写这里）→ `Mesh`（GLB，静态 yaw -90° + scale）。不要直接改 Mesh 的 transform。
- **art/ 必须 .gdignore**：否则概念图/截图会被打进 `.pck`（曾 68MB → 13.1MB）。
- **四面墙都截面化**：可见矮唇 0.36 + 四角细立柱（微缩展示盒），碰撞仍是全高隐形墙——镜头转到 90°/180°/−90° 也能看清箱内。
- **镜头**：`CamRig/Cam`（rig 在 src/camera_rig.gd，操作手感同 Magic_Machines 的 camera_rig）；转视角后 WASD 由 `toy_char.cam_yaw` 换算成相机相对方向。
- **箱盖半透明（alpha 0.32）+ 箱内 OmniLight**：保证俯视可读性。
- **screenshots/ 与 build/ 放了 .gdignore**：防止截图被当资源打进 `.pck`。
- 改了任何显示中文的文案后，重跑 `python3 scripts/subset_font.py /tmp/mm_font/NotoSansSC-Regular.ttf` 再 `godot --headless --path . --import`。
- 谜题元素全部是确定性状态机；不用刚体物理算谜题。