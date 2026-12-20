# 手机触屏（无键盘）适配方案 · v0.1 草案

> ✅ **已实现**（见 devlog 阶段 15 / `src/touch_hud.gd`）。落地版本与草案的差异：①②③ 按用户反馈定型 —— 角色切换改到**左上角**、用英文 **Paper / Wood / Metal + 图标**（折角纸片 / 年轮圆片 / 六角螺母）；**互动与跳都在右下角、一上一下**两个圆（跳在下、更大），「跳」按住或双击后按住都能滑翔；「互动」保留随情境亮/灰并显示动作名。布局预览里的旧版 mock 只作对照，实际外观见 `screenshots/touch_1_start.png`。

> 目标：手机上用浏览器打开 https://ukifubye.github.io/paper-wood-metal/ ，**不用键盘**也能把两关完整玩通（横屏、单手两指）。
> 只出方案，未改代码。布局预览：`docs/mockups/mobile-touch-mock.html`

---

## 1. 现状盘点（代码事实）

| 项 | 现在什么样 | 结论 |
|---|---|---|
| 移动 | `toy_char.gd:54-60` 直接 `Input.is_key_pressed(KEY_W/A/S/D)` | ❌ 无摇杆/触摸入口 |
| 跳 / 滑翔 | `toy_char.gd:75` `Input.is_key_pressed(KEY_SPACE)`（`jump_edge` + `space_down` 两个语义：点按跳、按住滑翔） | ❌ 需要「按下」和「按住」两种触摸语义 |
| 镜头旋转 | 鼠标左键拖 + `camera_rig.gd:89-95` Q/E/Z/X 直读 | ❌ 单指拖动不转镜头（`camera_rig._handle_screen_touch` 只在 ≥2 指时起作用） |
| 双指缩放 | `camera_rig.gd:236-280` 已经做了（捏合 + 双指上下滑） | ✅ 可保留 |
| 屏幕按钮 | 只有「提示 H」（`main.gd:729`，`Button`，设了 `pressed` 信号） | 🟡 触屏能点（Godot 默认 `emulate_mouse_from_touch`），但**切人/互动/跳/镜头模式都没有按钮** |
| 画布/滚动 | shell 里已有 `touch-action:none`、`user-scalable=no`、`viewport` meta、进度条 | ✅ 页面不会被双指放大/滚动 |
| HUD 定位 | 绝对坐标：`_hud_status.position=(24,14)`、`_tip_btn.position=(1140,648)`；`stretch/aspect="expand"` | ⚠️ 手机多是 19.5:9 / 20:9，「expand」会让画布比 1280 更宽 → 右下角按钮会飘离右边缘。新 UI 必须用 anchor/百分比 |
| 包体 | `index.wasm` 39.5MB + `index.pck` 6.6MB | ⚠️ 4G 上首屏 10–25s（有进度条无文字），要顺带说一句「首次加载约 10–30 秒」 |
| 3 个 GLB | 2K 贴图 ×3 | ⚠️ 手机上显存/解码压力，可做低清变体（可选） |
| 竖屏 | 无处理，画面会被压成一小条 | ❌ 需要「请横屏」遮罩 |

---

## 2. 触屏操控映射（核心表）

| 手指 | 对应键位 | 落到代码 |
|---|---|---|
| 左下**浮动摇杆**（按哪儿哪儿是圆心，半径 ~64px@720 基准） | WASD（相机相对） | `InputState.move: Vector2` → `toy_char` 和键盘值 OR |
| 右半屏**空白处单指拖** | 鼠标左键拖（旋转 yaw / 俯仰 pitch） | `cam_rig.yaw_desired += -dx*sens`、`cam_rig.tilt_by(dy*sens)` |
| 双指捏合 / 双指上下滑 | 滚轮 / 双指 | 已有，不动 |
| 「跳」大圆：**点一下** | 空格（边沿） | `jump_edge` |
| 「跳」大圆：**按住不放** | 空格按住 | `InputState.jump_held` → `space_down` 判定处 |
| 「F」圆按钮 | F | 调 `main.try_interact()`；**按钮文案自动变成眼前能做的事**（「F · 拔掉插销」「F · 钻抽屉」），没得做 → 灰掉 |
| 摇杆上方 3 个小方块（纸/木/铁） | 1 / 2 / 3 | 调 `main.set_active(k)`；当前角色高亮（脚下光环/头顶箭头已有） |
| 右上「镜头 ⟳」 | C | 切 `MODE_GLOBAL / MODE_FOLLOW` |
| 右上「复位」 | V | `cam_rig.reset_view()` |
| 右上「提示」 | H | `toggle_tips()`；面板里「再看一条」按钮已存在，触屏可点 |
| 右上「☰」 | Esc / R / M / F1 的收纳 | 暂停面板：继续 · **重开本关** · 静音 · 键位说明（放 `HELP_FULL` 文本） |

**设计原则（呼应「别给太多提示」）**：不加任何新文字提示。唯一的"引导"就是 **F 按钮亮起/文案变化**——它只在玩家自己走到能互动的东西旁边时才亮，等于把"这儿可以互动"的发现权留给玩家，同时彻底解决了「站差半步按 F 没反应、以为 F 坏了」的问题（键盘玩家也可以同步受益）。

---

## 3. 布局（横屏）

```
┌────────────────────────────────────────────────────────────┐
│ [当前:纸人 1·2·3]                               镜头⟳ 复位 提示 ☰ │
│                                                            │
│                            (画面)                           │
│                                                            │
│  [纸][木][铁]                                              │
│                                                     (F·拔掉插销) │
│   ( 摇杆 )                                          ( 跳 / 长按滑翔 ) │
└────────────────────────────────────────────────────────────┘
 左 3.5% / 底 8%：摇杆         右 5% / 底 9%：跳          右侧 25~45%：F
```

- 摇杆区 = **左 40% 屏宽**（不止那个圆，是整片区域都能按，圆只是视觉）；
- 镜头拖动区 = **右 60% 屏宽 的空白处**（按钮自己吃掉触摸，不冲突）；
- 拇指热区都在底角；顶部只放 4 个小 chip（高度 ~34px@720）。
- 预览与可点原型：`docs/mockups/mobile-touch-mock.html`（能试横/竖屏、F 亮/灰、拖摇杆）。

---

## 4. 实现方案（Godot 侧）

**M1 · 输入抽象（必须先做，改动最小）** — 新文件 `src/input_state.gd`
```gdscript
class_name InputState
static var move: Vector2 = Vector2.ZERO      # 摇杆（-1..1，已归一）
static var jump_held: bool = false           # 触摸按住「跳」
```
- `toy_char.gd`：`v += InputState.move`（和键盘的 `v` 相加后统一 `normalized()`）；`space_down = Input.is_key_pressed(KEY_SPACE) or InputState.jump_held`。
- `camera_rig.gd`：加 `func add_yaw_delta(dy) / add_pitch_delta(dp)` 两个小方法，供触摸拖动调用（复用现有 `yaw_desired` / `tilt_by`）。
- 全部键盘路径保持不变 → 桌面体验零风险，`test_input.gd` 继续过。

**M2 · `src/touch_hud.gd`（新文件，CanvasLayer）**
- 开关判定：**收到第一个 `InputEventScreenTouch`** 才 `visible = true`（web 上 `OS.has_feature("mobile")` 不可靠；桌面浏览器永远不会显示这些按钮）。调试：URL 带 `?touch=1` 强制打开（或用命令行 `--touch-demo`）。
- 布局全用 anchor（`anchor_right = 1, anchor_bottom = 1` + 百分比 offset），不写死像素；顺带把现有 `_tip_btn` 也改成锚定右下角。
- 摇杆：`Control`（左 40%）里 `_gui_input` 跟踪 index → 输出 `InputState.move`；死区 0.15；松手归零；knob 回中。
- 跳：`button_down → jump_held = true`、`button_up → false`；同时在按下的那一帧给 `main.try_jump()`（或直接改 `InputState.jump_pressed_frame` 让 `toy_char` 认边沿）—— 保证「点一下跳、按住滑翔」都对。
- F：`pressed → main.try_interact()`；每帧读 `main.context_action()`（见下），有值 → 亮 + 文案；空 → 置灰。
- 切人 3 个 chip：`pressed → main.set_active(k)`；`main._update_hud()` 里同步高亮。
- 镜头拖动：右 60% 的 `Control` 捕 `InputEventScreenDrag(index==0)` → `cam_rig.add_yaw_delta(-dx*0.25)` 等。
- **主程序侧新增 2 个小接口**（`main.gd`）：
  - `func context_action() -> String`：把 `_interact_l2` 里那串「最近机关」判定抽成 `_nearest_action(c) -> String`（`"drawer"/"take"/"gap"/"plug"/"pot"/"vine"`），再映射成中文标签表；第一关同理（`"拔掉插销"/"趴下钻进去"/"长藤"`）。`_interact_l2` 改成用它，避免两套判定。
  - `func try_jump()` 或 `InputState.jump_pressed` 边沿。
- 竖屏：`get_viewport().get_visible_rect()` 高 > 宽 → 显示「请把手机转过来 ⟳」遮罩并隐藏所有按钮。

**M3 · 抛光**
- `☰` 暂停面板（继续 / 重开本关 `reset_room()` / 静音 `audio.toggle` / 键位说明 `HELP_FULL`）——把 `R` 从键盘挪进菜单，避免误触。
- 现有 HUD 三件（状态行、键位行、提示按钮）改成锚定布局，手机横屏 19.5:9 也不错位。
- 首次加载：`index.html` shell 的 `#status` 区域加一句「正在加载…首次约 10–30 秒」；itch 上传后确认服务器对 wasm 开了 gzip（39.5MB → ~12MB）。

**M4 · 真机验收**
- iPhone Safari（真机）+ Android Chrome（真机）+ Chrome DevTools 设备模拟（触摸）。
- 可选优化（视真机帧率）：`ch_*.glb` 出 1K 贴图变体，触摸设备上换用（省显存/解码）。

---

## 5. 验收清单

- [ ] 摇杆：单指拖 → 角色按**屏幕方向**走（镜头转过 90° 后仍然对）；松手立刻停
- [ ] 摇杆 + 「跳」同时按（多指）不打架
- [ ] 「跳」点一下 = 跳；**按住不放**、纸人腾空 → 张开滑翔（屏幕上要有滑翔姿态/风声）
- [ ] 「F」：走到插销/门缝/盆栽/抽屉/断口/插头/藤旁边 → 按钮亮 + 文案对；走开 → 灰
- [ ] 「F」按空 = 无反应且不报错
- [ ] 3 个 chip 切人正常，高亮跟着走
- [ ] 右半屏空白处单指拖 → 镜头转/俯仰；双指捏合 → 缩放；两者不互相干扰
- [ ] 右上 4 个：镜头模式 / 复位 / 提示（面板内「再看一条」可点）/ ☰
- [ ] 竖屏出现「请横屏」遮罩；转横屏自动恢复
- [ ] 桌面浏览器（键鼠）**看不到**这些触屏按钮，原玩法不受影响；`test_m0` 78 + `test_l2` 64 + `test_input` 仍全绿
- [ ] 页面不滚动、不被双指放大；竖屏切横屏后画布重新铺满
- [ ] 真机：中端 Android 30fps+；首次加载有进度条与文字提示

---

## 6. 工作量与顺序

| 阶段 | 内容 | 估时 |
|---|---|---|
| M1 | `input_state.gd` + toy_char / camera_rig 接入 | 0.5h |
| M2 | `touch_hud.gd`（摇杆 + 4 按钮 + chip×3 + 拖动区 + 竖屏遮罩）+ `context_action()` 重构 | 2–3h |
| M3 | 暂停面板、HUD 锚定、加载文案 | 1h |
| M4 | 真机验收 + 修手感（灵敏度/半径/按钮大小） | 1h |
| 合计 | | **半天** |

**风险**：① iOS Safari 上 Godot Web 的触摸事件已知能用，但**双指手势要防止误触 Safari 的返回/缩放**——`touch-action:none` 已在 shell 里，主要还是实机验证。② 摇杆灵敏度与按钮尺寸要在真机上定（方案里给的是初值）。③ 触屏按钮与 3D 场景的输入抢占必须测：按钮按下时不能同时触发镜头拖动。
