# 开发日志 Devlog — 《玩具人出逃记 Paper·Wood·Metal》

> 3D 单人三只切换解谜（Lost Vikings 范式）× 玩具屋微缩景 ｜ 引擎 Godot 4.7.2 ｜ 仓库 `~/paper-wood-metal`
> 设计稿：`docs/design-v0.2.md` ｜ 里程碑：M0 灰盒 → M1 美术验证 → M2 美术管线 → M3 六室全通 → M4 打磨

## 2026-12-19 · 阶段 0：立项 & 设计稿 v0.2 定稿

- **灵感**：男孩家里三个玩具人 —— paperman（滑翔、溜缝）/ woodman（可燃、植物）/ metalman（导电、导热、可塑）—— 觉醒意识，用各自的材质天性互相配合，逃出这个家。
- **拍板 6 件事**：单人切换（Lost Vikings 范式）｜ 3D ｜ 温馨童趣 + 结局「自由的甜」｜ 定名《玩具人出逃记 Paper·Wood·Metal》｜ 男孩不出镜 ｜ 网页 demo 优先。
- **设计稿 v0.2**（`docs/design-v0.2.md`，全文已写入 Notion 项目页）：
  - 4 条设计支柱：材质即规则 / 能力即弱点、三人成环 / 玩具屋微缩景 / 温柔的无罚
  - 三主角能力表（正向能力 + 材质弱点 + 招牌动词 + Tripo 友好外形规约）
  - 谜题语法矩阵：8 类元素（风/电/火/水/土/磁/压板/缝隙）× 3 材质
  - 六个房间大纲（约 27 个谜题 + 结局）：玩具箱 → 书桌 → 厨房 → 洗衣房 → 客厅 → 玄关
  - 第一间房「玩具箱」完整脚本：无文字教学「切换 · 溜缝 · 滑翔 · 生长 · 压重」
  - 里程碑 M0–M4；Tripo 25,000 积分预算（预计用 ~14,400，留 ~10,600 余量）
- **Notion**：Projects DB 新建项目页「Game Design: Paper-Wood-Metal」，写入设计稿全文。

## 2026-12-19 · 阶段 1：M0 灰盒切片（玩具箱房跑通）

- **工程**：Godot 4.7.2 / GDScript / GL Compatibility（可 Web 导出）；**纯代码建场景**，不拖 .tscn：
  - `src/main.gd`：房间几何、玩具箱、台灯补光、HUD、状态机、E 互动
  - `src/toy_char.gd`：CharacterBody3D 控制器（WASD、跳、纸人长按滑翔）
- **玩具箱通关链**：纸人溜缝上箱盖（y=2.72）→ 滑翔落地；木人在土堆 E 生长藤梯 → 攀藤出箱；金属人踩压力板 → 右侧小门翻成斜坡（rotZ=-95°）→ 三只走进出口地毯 → 通关。
- **可读性三处调整**：前墙截面化（只露矮唇，碰撞仍 2.2 高）｜ 箱盖半透明 alpha 0.32 + 箱内 OmniLight ｜ 小门改装到右侧（GateHinge / GateKnob）。
- **HUD**：情境式中文提示（随角色/位置变化）；操作提示条一行。
- **验证**：headless 逻辑测试 **17/17** ✅ ｜ 桌面截图 ✅ ｜ Web 导出 + 浏览器实跑 ✅
- **体积 / 字体**：`screenshots/`、`build/` 加 `.gdignore`（.pck 588KB → 114KB）；中文字体用嵌入子集 `assets/fonts/CJK.ttf`（Noto Sans SC 327 字，118KB）——Web 上不再豆腐块。

## 2026-12-19 · 阶段 2：美术管线（即梦 → Tripo → GLB）

- **即梦 2K 概念图**：每只 3 候选 × 3 只共 9 张；用户选定 **纸人=候选1（大头折纸）/ 木人=候选3（大头）/ 金属人=候选2**。
  - 中间试过「纸人扁平纸片版」i2i 3 张，用户最终改回大头折纸版。
- **Tripo3D Studio（网页端积分，单图直生）**：每只 智能网格 P2.0（4 候选，100 分）→ 4 候选灰模截图比对选优 → 2K 贴图（10 分/只）→ 导出 GLB（Radix 下拉改 GLB，非默认 FBX）。
  - 登录态 / 下拉 / 导出对话框的坑都写进 `dreamina-tripo-3d-pipeline` 技能。
- **成品**（`assets/models/`）：

| 文件 | 候选 | 面数 | tris | 大小 | 贴图 |
|---|---|---|---|---|---|
| `ch_paper.glb` | 候选1 | 6,656 | 10,940 | 4.9 MB | 2K |
| `ch_wood.glb` | 候选1 | 5,951 | 10,853 | 4.3 MB | 2K |
| `ch_metal.glb` | 候选2 | 7,060 | 12,338 | 5.8 MB | 2K |

  - 三只均 height=1.0 归一化、原点在脚底 → 实例化时 `scale = 角色高`。
- **积分**：22,130 → 21,800（本轮共 330 分）。

## 2026-12-19 · 阶段 3：M1 美术验证房（GLB 接入 M0 房间）

- **入库**：`assets/models/ch_{paper,wood,metal}.glb` → `godot --headless --import`（生成 .scn + 2K basecolor .ctex）。
- **接入**：`main.gd` 新增 `CHAR_MODELS` 字典 → 优先实例化 GLB（`scale = 胶囊高`，`yaw = -90°`），缺失自动回退胶囊灰盒。
- **发现**：三只 Tripo 模型默认朝 ±X（包围盒 x 0.43 vs z 0.57）→ 统一 `rotation.y = -90°` 后正面朝 +Z（镜头方向），三只脸都正对镜头。
- **测试**：`test_m0.gd` 17 → **20 项**（新增「三只都挂载 GLB 模型」×3）全过 ✅。
- **截图**：`screenshots/m1_initial.png / m1_slip.png / m1_win.png` + 近景 `m1_char_1..3.png`：三只正面清晰、材质一眼可分、落地与比例正常。
- **通关文案**改为「玩具箱通关 · 按 R 重开」。
- **Web 导出**：`build/web/index.pck` **13.1 MB**（+模型与 2K 贴图，原 114KB）；浏览器实跑：渲染正常、中文正常、CDP 真键盘按「3」切到金属人 ✅。
- **顺手**：`art/` 加 `.gdignore`（否则 9+ 张 2K 概念图被打进 pck：68MB → 13.1MB）。

## 下一步

- M2 美术管线：8 个核心机关 + 家具 Tripo 化；灯光 / 镜头定稿（目标：一房实机截图能当宣传图）
- 或 M1 扩展：书桌房灰盒（电 / 风 / 抽屉缝）
- 待定：三只的动效（Tripo 绑定+动画 vs 程序化 Tween）；贴图压 1K 进一步缩小 Web 包

## 2026-12-19 · 阶段 4：M1 收尾 —— 贴图压到 1K + 三只程序化动效

- **贴图 1K**：用 godot-web-game-dev 的 `glb_downscale_jpeg.py` 把三只 GLB 内嵌 2048² PNG → 1024² JPEG(q85)（4.8→0.8MB / 4.2→0.5MB / 5.7→0.8MB）
  - 坑：GLB 里 `images[].mimeType` 仍是 image/png → Godot 解出 `.png` 实为 JPEG → import 报 "Not a PNG file" → 把 mimeType 改成 image/jpeg 重导才通过
  - `rm -rf .godot && godot --headless --import` 清缓存重导；2K 原版备份在 `art/tripo/backup_2k/`
  - 结果：`index.pck` **13.1MB → 5.6MB**（wasm 39.5MB 不变）；1K 贴图肉眼无差别
- **程序化「玩具感」动效**（不花 Tripo 积分；按设计稿，Tripo 绑定+动画留作备用）
  - 结构：Model（包裹层：bob / pitch / roll / facing）→ Mesh（GLB，静态 yaw -90° + scale=角色高）
  - 朝向跟随移动方向（`lerp_angle(dir.x, dir.z)`）；走路：纸人轻快碎步+前倾 ／ 木人左右摇摆大步 ／ 金属人顿挫机械步
  - 待机微晃（纸轻摆 · 木呼吸 · 金属微颤）；滑翔：纸人前倾 0.55rad + 轻飘摆；空中随升降仰俯
  - 未操控 / 冻结 → 缓缓回静止站姿（原地定格）；R 重置 → `reset_anim()`
  - 测试：`test_m0.gd` 20 → **23 项**（+朝向跟随 / 走路摆动 / reset_anim）；新增 `tests/test_input.gd`（注入 D 键 → 纸人 +1.91m、朝向 π/2 ✓）
  - 预览：`tests/capture_anim.gd` → `screenshots/anim_walk.gif`（20 帧 3 列）+ `anim_walk_sheet.png`
- **Web 实跑复验**：1K 模型渲染正常；CDP 按 3 → 金属人；按住 D → 金属人走到右墙、提示变「太重爬不了藤——找箱里的压力板」✓
  - 坑：后台标签页 `visibilityState=hidden` 时 rAF 被节流，看起来像“按键没反应”——`Page.bringToFront` 后再测

## 2026-12-19 · 阶段 5：可旋转视角（对齐 Magic_Machines 的相机手感）

- 新增 `src/camera_rig.gd`（结构照搬 Magic_Machines 的 camera_rig：目标点 + yaw + 固定俯仰 38° + 距离 16.5，FOV 40；指数阻尼 1−exp(−10·Δt)，帧率无关）
  - **Tab 顺时针 90° ／ Q 逆时针 90°**（四个正交机位，落点自动吸附 90° 网格）；**C 视角复位**；**左键拖动**自由旋转（0.22°/px，同 Magic_Machines），松手吸附到最近 90°
  - 相机 = `TARGET + 球面方向(yaw, pitch) × DIST`
- **相机相对输入**：main 每帧把 `cam_rig.yaw_rad()` 喂给三只的 `cam_yaw`，toy_char 用 fwd/right 换算 → 转 90° 后 W 仍是屏幕上方（与 Magic_Machines 同一套公式）
- **改了房间可读性（转视角的前提）**：原来只有前墙是截面矮唇，其余三面是 2.2 高实墙 → 转到 90°/180°/−90° 时箱内三只会被墙挡住
  - 现在四面墙都是「矮唇 0.36 + 隐形全高碰撞」，加 4 根细立柱撑箱盖（微缩展示盒框架）→ 四个机位都能看到箱内三只
- 测试：test_m0 23 → **28 项**（+ 相机 rig 建立 / +90° 到位 / +X 侧机位 / 背面 180° / C 复位）；test_input 增加「相机 yaw=90° 按 W → 世界 −X」(dx=−1.99, dz=0.00)
- 截图：`tests/capture_views.gd` → screenshots/view_{0,90,180,−90}.png + views_sheet.png
- Web 实跑：Tab×2 → 0→90→180、Q → 90、C → 0（截图相关性比对确认）；拖拽在 Web 高分屏下相对像素会偏快约一倍（与 Magic_Machines 一致，接受）
- 坑：浏览器后台标签页 rAF 被节流会像"按键没反应"——每步前 `Page.bringToFront`

## 2026-12-19 · 阶段 5b：相机补全 Magic_Machines 全套手感（俯仰 / 连续旋转 / 右键平移 / 滚轮·捏合缩放）

用户反馈 4 点 → 全部照 Magic_Machines（MM）的 camera_rig 补齐：

- **`src/camera_rig.gd` 重写**：目标点 / yaw / pitch / dist 全带指数阻尼（1−exp(−12Δt)）；去掉 90° 吸附（原「四个机位」设计改成 MM 那种自由手感）
- **俯仰**：左键拖动纵向 = tilt（0.18°/px，往下拖更俯视）；Z/X 按住连续俯仰 40°/s；限幅 22°~85°
- **连续旋转**：长按 Q（逆时针）/ Tab（顺时针）120°/s —— 在 `_process` 里 `Input.is_key_pressed` 轮询累加 `yaw_desired`（同 MM 写法），不再是单次 90° 跳格
  - 注：本作 **E = 互动**（设计稿），所以持续旋转放在 Q + Tab；若要 Q/E 成对需把互动挪键
- **右键 / 中键拖动平移**：`pan_drag()` 把像素位移按相机距离换算成地面位移（`units_per_px = 2·dist·tan(fov/2)/vp_h`，用相机 basis 的 right/fwd），限制在 PAN_X −4.6~4.8 / PAN_Z −2.4~2.6；阈值 6px（同 MM 的 DRAG_THRESHOLD）
- **缩放**：滚轮 0.88/格（7~30）；`InputEventMagnifyGesture`（触控板捏合，factor>1 拉近）、`InputEventPanGesture`（触控板双指滑动）、触屏双指（ScreenTouch/ScreenDrag 跟踪两点：捏合缩放 + 中点位移平移，双指时忽略模拟鼠标）
- **C 复位**：目标点 + 旋转 + 俯仰 + 距离全部回默认（同 MM 的 reset）
- HUD 第二行提示：`视角：长按 Q/Tab 旋转 · 左键拖动 转/俯仰 · 右键拖动平移 · 滚轮缩放 · Z/X 俯仰 · C 复位`（字体子集 484→555 字）
- 测试：test_m0 28 → **35 项**（+ 纵向拖动调俯仰 / 俯仰上下限 / 滚轮拉近 / 缩放下限 / 右键平移 / C 复位全部）；test_input 加「长按 Q 20 帧 → yaw_desired=−24.2°（非 90° 格）」PASS
- 浏览器隔离复验（每步前 C 复位再测单项）：Tab 长按 → 中间角度（非 90 整）；滚轮 → 与 zoom_in 参考一致；右键拖 → 与 pan_exit 参考一致；左键纵向拖 → 与 pitch22 参考一致
- 截图：`tests/capture_cam_states.gd` → screenshots/cam_{pitch22,pitch75,zoom_in,pan_exit}.png + cam_states_sheet.png

## 2026-12-19 · 迁移：仓库落到 Godot 里新建的 `Paper-Wood-Metal` 工程

- 用户新建了 Godot 工程 `~/paper-wood-metal`；把 `~/toy_escape` 整体迁入（含 `.git` 历史、`art/`、`build/`、`screenshots/`），旧目录已移除（单一来源）
- **合并 project.godot**：保留原配置 + 采用新工程模板的 `window/stretch/mode="canvas_items"` / `aspect="expand"`（Web/窗口缩放时 HUD 等比），补 `config/description`、`config/icon`（沿用模板 icon.svg）
  - 模板里的 `3d/physics_engine="Jolt Physics"` **没跟**——保持一致，避免滑翔/跳跃手感与既有测试漂移
- 保留模板自带 `.editorconfig` / `.gitattributes`；`.gitignore` 加 `android/`
- 验证：删 `.godot` 重新 `--import` → test_m0 **35/35**、test_input PASS、1280x720 截图正常、Web 导出 `index.pck` 5.71MB

## 2026-12-19 · 阶段 6：音效 + Web 上线（GitHub Pages）

**音效（全部程序合成，零素材版权问题）** —— `scripts/gen_audio.py`（numpy，固定种子可复现，合成工具同 Magic_Machines 的 gen_bgm.py）
- 11 个 SFX（22.05kHz/16bit/mono）：`switch` 切人「哔—哔」· `jump` · `land` · `glide`（1s 无缝循环风，低通噪声）· `slip` 溜缝（噪声下扫+纸抖）· `grow` 生长（上行颤音+碎叶）· `climb` 攀藤三蹬 · `plate` 压板（咚+咔）· `gate` 小门（吱呀→0.72s 咚）· `win` 八音盒琶音 C-E-G-C-E · `reset`
- BGM：`bgm_toybox.wav`「纸箱里的小早晨」C 大调 84BPM 8 小节 22.9s 循环（八音盒+垫音+轻沙锤，Loop 环绕叠加保证循环无断口）
- `src/audio.gd`：8 路 SFX 池 + `play(name, pitch, vol_db)`；**按角色变音高**（纸 1.25 / 木 1.0 / 金属 0.72）；滑翔风声循环（glide_changed 信号开关）；BGM 循环（-15dB）；**M 静音**（HUD 显示「静音」）
- `toy_char.gd` 加信号 `jumped / landed / glide_changed`，main 里连到 audio
- 测试 35 → **40 项**（音频总管 / 11 SFX / BGM / 静音开关）；test_input PASS
- pck 5.71 → 6.0MB

**上线**
- GitHub 仓库：<https://github.com/ukifubye/paper-wood-metal>（public；`git gc` 后 push 从 28MB→20MB）
- `.github/workflows/deploy-web.yml`（照搬 Magic_Machines）：push main → setup-godot 4.7.2 + templates → `--export-release Web` → upload-pages-artifact → deploy-pages
- Pages 启用：`gh api -X POST repos/.../pages -f build_type=workflow` → https://ukifubye.github.io/paper-wood-metal/
- 线上复验：页面加载 → 点一下解锁 WebAudio → 按 2 → 「当前：木人」✓，三只可见，无乱码 ✓
- itch.io：没有 butler/凭证，**无法自动上传**；已备好 `build/paper-wood-metal-web.zip`（16MB）待手动上传（或 `butler push build/paper-wood-metal-web.zip ukifubye/paper-wood-metal:html5`）
- 坑：push 时 github.com HTTPS 偶发 `Empty reply from server` → `git gc` 打包后再 push 一次就通

## 2026-12-19 · 阶段 7：玩具箱房的「美术氛围」第一版

目标：让画面从「功能演示」变成「有早晨、有男孩痕迹的玩具角」。

**光照 / 环境**
- Environment：暖米底 `Color(0.86,0.795,0.72)`、ambient 0.36 暖色、**tonemap FILMIC + exposure 0.88**、adjustment contrast 1.12 / saturation 1.12
- **坑（重要）：Compatibility 渲染器开 glow → 整屏过曝**（实测 46.8% 像素 >0.99，均值 0.969；关掉后回到 6.6%）。逐项开关对比（tests/probe_env.gd）确认是 glow + adjustment_brightness 的锅 → 不开 glow
- 主光：暖晨光 `Color(1.0,0.945,0.865)` energy 1.08、`rotation(-42,-56,0)`（低角度 → 长影子）、shadow_blur 1.5；**新增冷色天光补光 `SkyFill`**（`(0.74,0.84,1.0)` × 0.36，无影）做冷暖对比、暗部不死黑
- 保留箱内 `BoxLight` OmniLight

**几何与材质**
- 地板：1 块隐形碰撞板 + **8 条木地板条**（`tex_wood_floor`，每条 uv 取 1/4 高 = 一块板，uv 偏移各不同避免重复）；四边 **墙裙踢脚线** 把地板框成微缩景底座
- 玩具箱：箱底 + 4 面矮唇上 **瓦楞纸贴图**（`tex_cardboard`，uv 2.0×0.6）；门板 → 木纹；箱盖仍 alpha 0.32 半透明
- 新增 `_add_box(..., tex, uv_scale, uv_off)` 贴图参数；新增 `_quad()` 面片工具（加色/不透明两种材质）

**`_build_atmosphere()` 氛围层（全纯视觉）**
- **光柱**：缝里漏进来的晨光 = 两片交叉加色面片 `BeamA/BeamB`（`tex_beam`，alpha 0.28）+ 地面光斑 `BeamPool`（`tex_soft_dot` alpha 0.32）
- **尘埃**：`CPUParticles3D` 70 颗（9s 生命、盒状发射 0.45×1.15×1.3、微重力漂移、加色 billboard 柔光点）
- **男孩的痕迹**：地上蜡笔画 `CrayonSheet`（`tex_crayon`：三只小人 + 太阳 + 箭头指向箱子，蜡笔颗粒感 = 线稿 × 噪声侵蚀）；**`TOYS` 手写标签**（Marker Felt，贴箱前唇外侧）；**星星贴纸** ×3（箱外壁 ×2 + 前唇 ×1）；打包**胶带** ×2（前/后唇顶面）
- **小摆件**：箱内积木 ×2（红/蓝，带转角）、纸团；箱外小皮球；地毯加 2 条浅色条纹
- 面片类 cast_shadow 开（否则纸看着像浮着）

**生成脚本** `scripts/gen_textures.py`（PIL + numpy，固定种子）：瓦楞纸 / 木地板 / 蜡笔画 / 星星贴纸 / 柔光点 / 光柱 / TOYS 标签 / 胶带 → `assets/tex/`（8 张，663KB）
- 蜡笔画第一版太「矢量干净」→ 加了纸纹 + 蜡粒侵蚀（alpha × 噪声）后才像小孩画的

**验证**：test_m0 40 → **42 项**（+光柱/光斑、+尘埃/蜡笔画/TOYS 标签 存在断言）；test_input PASS；pck 6.0 → 6.48MB；`tests/capture.gd` → screenshots/art_v4.png；before/after 对比图 screenshots/art_before_after.png

## 2026-12-20 · 阶段 8：键位调整（F 互动 / Q·E 旋转）+ C 切镜头模式（全局 ↔ 跟随）+ 更近的镜头

用户三条反馈：

1. **E 还给相机旋转，互动改 F**
   - `camera_rig._process`：`Q` 逆时针、**`E` 顺时针**（120°/s 长按连转，Tab 保留为顺时针别名）
   - `main._unhandled_input`：`KEY_E → try_interact` 改成 **`KEY_F`**；HUD 提示 / 三条操作提示（F：溜缝 / F：生长 / F：攀藤）全改；HUD 第二行加「F 互动」
2. **镜头能拉更近 + 双指缩放更明显**
   - `DIST_MIN` **7.0 → 3.0**（全局与跟随模式都能贴近看角色）
   - `zoom_by_pan` 系数 **0.05 → 0.5**（原系数一次双指滑动只缩 3%，玩家会觉得没反应；现在约 30%）
   - 双指捏合 `MagnifyGesture → zoom(1/factor)`、双指上下滑 `PanGesture → zoom_by_pan`、触屏双指捏合/上下滑 都在（测试里直接用 `_unhandled_input` 注入两种手势断言 dist 变小）
3. **C = 切换镜头模式（原来 C 的「视角复位」挪到 V）**
   - `camera_rig.toggle_mode()`：`MODE_GLOBAL`（全局，绕房间中心）↔ `MODE_FOLLOW`（从后方跟随当前角色）
   - 跟随模式：目标点每帧贴 `chars[active_kind]` + `FOLLOW_HEIGHT 0.75`；切进时俯仰 → 26°、距离 → 5.0（yaw 沿用当前值 = 站在角色身后）；**切进时记住全局机位，回全局时还原**
   - 跟随时 1/2/3 切角色 → 镜头平滑跟到新角色；右键平移在跟随模式下忽略
   - `reset_view()`（V）同时回全局；`reset_room()`（R）也调它
   - HUD 状态行加「· 跟随镜头」指示
   - main 每帧 `cam_rig.follow = chars[active_kind]`

**测试**：test_m0 42 → **53 项**（+E 键不再互动 / F 键触发溜缝 / DIST_MIN≤3.5 / 捏合手势拉近 / 双指滑动缩放 / C 进跟随 / 目标贴纸人 / 切木人跟过去 / 跟随距离 <8 / 再 C 回全局 / 回全局目标点回中心）；test_input 加「长按 E 20 帧 → yaw_desired=+28.0（与 Q 的 −27.2 反向）」

**截图**：`tests/capture_follow.gd` → screenshots/cam2_{follow_paper,follow_metal,global_close}.png（+ cam2_sheet.png）

## 2026-12-20 · 阶段 9：纸人「溜缝」改成「趴下钻门缝」（不再跑到箱盖上）

用户反馈：纸人钻缝跑到箱盖顶上不直观。

- **同一扇右侧小门**（金属人踩压力板会翻成斜坡的那扇）：门板底边从 y=0.2 抬到 **y=0.56**（比箱底 0.30 高 0.26）→ 门底下多出一道可见的**门缝**，缝里放了加色微光 `GapGlow`（吸引注意）
  - 铰链仍在 (−0.88, 0.2)：门板翻开 −95° 后斜坡起点 x≈−0.52，和箱沿(−0.75)之间 0.23 的缺口 < 胶囊半径 0.34 → 金属人照样能走出去（tests/probe_metal_exit.gd 探针：x 走到 1.03 OUT）
- **`_try_crawl()` 替换原来的 `_try_slip()`**（tween 时间线，约 1.8s）：
  1. 走到门缝前 0.22s → 2. **趴下**：`Model.rotation.x → 78°`（前倾贴地）+ `Model.position.y → 0.16`（别陷进地板），facing 朝 +X
  3. **匍匐**：`_wiggle` 循环 tween 让 `rotation:z` ±0.14 左右扭；位置 `CRAWL_IN(-1.42,0.3)` → `CRAWL_MID(-0.62,0.3)`（正卡在缝里）→ `CRAWL_OUT(-0.10,0.0)`（落地箱外）
  4. **站起**：rotation.x/y 归零 → `_on_crawl_done()` 清 `_wiggle`、恢复 `scripted_pose=false`
- `toy_char.gd` 加 `scripted_pose` 标志：被 freeze 时若在脚本演出就不跑 `_rest_pose()`（否则每帧把趴姿抹回站姿）
- 滑翔（空中长按空格）保留为纸人被动能力：箱外提示改成「纸人出来了！空中长按空格 = 滑翔」（本房不再强制教滑翔，留给书桌房从桌面滑下来）
- HUD 提示：箱内 →「纸人：右侧小门底下有条门缝，趴下就能钻过去」/ 门前 →「F：趴下钻缝（从门底下的缝爬出去）」
- 测试：53 → **54 项**（趴下时 rotX≈78° / 爬到箱外 x=−0.10,y=0.00 / 站起姿势复位）；新增 `tests/capture_crawl.gd` 7 帧动作序列 → screenshots/crawl_{0..6}.png + crawl_sheet.png

## 2026-12-20 · 阶段 10：第一关重做——「一扇门 · 三把锁」+ 提示收进 H 面板 + 错误反馈

用户反馈：第一关体验没特色，作为新手引导 demo 要更体现三只的材质特性、要给解谜探索空间、提示词收进 tips 按钮。选定方案 A。

**关卡结构（重做）**：三条平行的出箱路 → **一扇门上的三把锁**，三只缺一不可（Lost Vikings / Gobliiins 式依赖链）
- **① 插销（纸人）**：门板外侧靠下加一根带红线头的木插销 `LatchBolt`（挂在 `_hinge` 上）+ 门框上的木托 `LatchChock`；`_pull_latch()` tween 抽掉 + 掉在门外地上的 `LatchFallen`；`latch_open` 标志
- **② 压力板（金属人）**：`plate_pressed` 改成**持续受力**语义（每帧 `_metal_on_plate()`）；金属人在板上且 `latch_open` → `_open_gate()`；一离板 `_close_gate()` 门板 0.3s 弹回（`_gate_tweak` 独立 tween，不跟主 `_tween` 抢）；没拔插销时踩板 → `_gate_rattle()` 门板只颤 −7° 再弹回
- **③ 藤（木人）**：`SOIL_POS` 从箱底后角移到**门内侧墙角**(-1.62, 0.30, -1.72)；`_build_vine` 重写：6 段圆柱沿门框爬到门轴 + 2 个 `TorusMesh` 藤箍套住 `GateHingeRod`（新加的门轴木棍）+ 2 片叶；`_grow_vine` 后门翻下时 `gate_propped=true` → 不再弹回；木人不再「攀藤出箱」（删 `_climb_wood`）
- **错误反馈**：`_knock()` 木人/金属人在门缝前按 F 撞门退半步 + toast「太厚了，钻不进这道门缝」；纸人/木人站压力板 → `_dip_plate()` 只沉 0.012 + 「太轻了——压力板只沉了一点点」；金属人没拔插销踩板 → 「门板只颤了一下——像是从门外被什么卡住了」；松脚弹回 → 「一松脚，门板就弹回去了」
- **提示系统**：删掉底部大字 HUD hint → 右下角「提示 H」按钮（`_make_button` + `StyleBoxFlat` 圆角样式）+ `H` 键；`Panel` 面板 4 层渐进（目标 / 观察 / 天性 / 下一步），`已看 n / 4 条`，「再看一条」按钮，`Esc` 收起；`_tip_next_step()` 按当前状态给一句具体做法；四层看完按钮变「收起」；`reset_room` 归零
- **HUD 精简**：`HELP_COMPACT` 一行 + `F1` 展开 `HELP_FULL`；底部只留 `_toast()` 短反馈（2-3 秒淡出，只报现象不报解法）
- **新增工具**：`tests/capture_r1.gd`（7 张状态截图：开局 / 插销 / 门翻下 / 门弹回 / 藤 / 门被扣住 / 提示面板）；`tests/probe_metal_exit.gd` 跟新规则（先 `latch_open` + `_grow_vine` 再踩板）
- **字体**：新文案重跑 `scripts/subset_font.py`（727 字）+ `--import`

**测试**：54 → **78 项**（插销锁门 → 踩板只颤 → 纸人拔插销 → 踩板门翻下 → 松脚弹回 → 长藤 → 门被扣住不再弹回；撞门/太轻/门颤/弹回/插销掉地 5 条错误反馈；提示 4 层 + 计数 + 收起 + 重置）

**截图**：screenshots/r1_{0_start,1_latch,2_gate_open,3_gate_back,4_vine,5_propped,6_tips}.png → 目检：插销（红线头）清晰、藤沿门框爬到门轴被两个箍套住、提示面板文字完整无豆腐块

## 2026-12-20 · 阶段 11：第二关「书桌 · 电与风」（+ 多关卡结构）

用户说「做」之后按 `docs/level2-plan.md` 实现：

**结构改造（最贵的一块）**：`main.gd` 原来只会建玩具箱（一关硬编码）。
- 新增 `level` / `_lvl`（`Level` 节点，关卡几何全挂在它下面）；`_ready()` = `环境+相机 → _lvl → _build_chars → _build_hud → goto_level(1)`
- `goto_level(n)`：清空 `_lvl`（`remove_child` + `queue_free`）→ `_reset_level_state()` 清两关状态 → 按关建场景（1=玩具箱 / 2=书桌）→ `cam_rig.set_home(...)` → 角色回 `_spawn_of(k)` → `set_active(1, true)`
- `reset_room()` 现在就是 `goto_level(level)`；通关层 `_win_title/_win_sub` 按关换文案；第一关通关后 **空格** → `goto_level(2)`
- `camera_rig` 新增 `home_target/home_pitch/home_dist/pan_x/pan_z` + `set_home()`（`reset_view` / `_clamp_target` 全按本关的家）
- `_check_win` / `try_interact` / `_tip_layers` / `_tip_next_step` 全按 `level` 分发
- 关卡 1 的全部 `_add_box(self…)` 改成 `_add_box(_lvl…)`；测试改 `main._lvl.get_node(...)`

**第二关（`_build_desk()`）**：桌面 12×3.2（z −1.6..1.6，y=0）+ 桌裙桌腿 + 6 本立着的书墙（隐形边界）+ 前面敞开（桌沿）；桌沿外 z 3.0..5.4 有一张**椅子**（座面顶 y=−1.0，出口）；`Drawer` 节点（面板 + 黑缝 `DrawerSlit` + 托盘 `DrawerTray` + 电池 `Battery`，拉开 tween +0.75）；电池盒 + 两截断线（`WireA/WireB` + 两个铜线头 + `GapSpark` 打火）；小风扇（`FanHead` 圆盘 + 3 片 `FanBlades` + `WindDust` 粒子 + `WindBeam` 气带）；台灯（`LampShade` + `LampLight` OmniLight 1.35）；插线板 + 插头 `Plug`；**台灯的电线** 9 段 `_tube` 圆柱——横过桌面（x=3.6 处带电、带露铜 `CordBare` + 电弧 `CordArc`）→ 翻过桌沿垂到椅面 → 绕回插线板；涂鸦本（`NotebookArt` 复用蜡笔贴图）+ 铅笔 + 橡皮

**逻辑**：`plugged / drawer_open / battery_in / circuit_on / fan_on`
- `_check_l2(delta)`：扇叶旋转；`paper.in_wind = fan_on and _in_wind()`；带电电线危险带（|x−3.6|<0.3）：木人免疫、纸人 `_shock_paper` 弹开、金属人 `_shock_metal` 僵 1.5s；重角色进风区 toast「太重了，风托不起来」；掉下桌（y<−1.25）回出生点
- `_interact_l2` 按距离分派：抽屉缝（纸人 → `_crawl_drawer`；别人 `_knock`「太厚了」）→ 取电池 `_take_battery` → 断口 `_gap_action`（金属人 `_conduct_metal` 弯身 42° + 抖动 tween + 扇叶/粒子/音效；再按 F `_release_metal`）→ 插头 `_plug_action`（木人 toggle `_set_plugged`；纸人/金属人触电）→ 滑索 `_rope_action`（木人恒可、金属人要断电、纸人「抓不住」）
- `toy_char`：新增 `in_wind / wind_lift(24) / wind_push(2.6)`；滑翔判定 `velocity.y < 0 or in_wind`；滑翔且在风里 → `velocity.y += 24*dt`（封顶 1.35）、`velocity.z = max(velocity.z, 2.6)`
- 音效：`gen_audio.py` 加 `sfx_shock`（嗞啦）、`sfx_fan`（无缝循环风声 1.2s，整数周期正弦 + 周期噪声）；`audio.gd` 加 13 个 SFX + `set_fan()` 循环播放器

**测试**：新增 `tests/test_l2.gd` **57 项**（初始 / 木人撞抽屉 / 纸人钻抽屉 rotX>55° / 抽屉Δz / 托盘+电池 / 取电池 / 纸人弹开 / 木人电过不去 / 金属人接通 fan_on + frozen / 风可视化 / in_wind / 重角色「太重」/ 松手风停 / 再接通 / **乘风滑翔实测到椅面**（真按空格，最高 y>0.4）/ 没风飘不过去回起点 / 金属人碰插头僵住 / 木人拔插头（台灯灭 + 电弧灭）/ 金属人踩带电电线触电 / 木人滑索 / 金属人断电后滑索 / 通关 + 标题 / R 重置 / 切回第一关 / 第一关通关按空格进第二关）。`test_m0.gd` 78 项仍全过（SFX 11→13）

**截图**：`tests/capture_l2.gd` → screenshots/l2_{0_start,1_drawer,2_fan,3_glide,4_unplugged,5_chair,6_tips}.png + l2_sheet.png

## 2026-12-20 · 阶段 12：第二关试玩反馈三改（椅子拉远 / 滑索动作 / 房间背景连续）

1. **椅子和桌子太近**：没风也能滑翔过去、木人还能直接跳过去 → 风扇形同虚设。
   - 椅子整体挪远：座面 z 3.0..5.4 → **6.9..9.9**（前沿离桌沿 5.3），加两张后腿；`L2_EXIT_MIN/MAX` 跟着改（z 7.0..9.8）；`L2_ROPE_END` → (2.0,−1.0,7.4)
   - `toy_char` 滑翔下沉上限 **−1.6 → −2.6**（原来滑翔比 2.76:1，从桌沿跳下能飘 4.8m；现在约 1.4:1，助跑+滑翔最远 ≈4.3m，够不着）
   - 风区 z 上限 4.4 → **8.8**（`wind_push` 2.6→2.4），纸人被托到 y≈1.35 一路送过 5.3 的空隙、落进椅面
   - 电线（滑索）重新走线：从桌沿一路垂到 z≈8.2 的椅面再绕回来插进插线板（15 段 `_tube`）
   - 相机 home 拉远：target (0.4,−0.45,3.6) / pitch 40 / dist 25，pan_z 到 6.8；地板 `FloorFar` 铺到 30×30
   - 新测试：`没风时纸人助跑滑翔也够不着 → 掉下去回桌上`（真按 S+空格）
2. **滑索没有动作**：`_slide_rope` 加演出 —— `scripted_pose` + 面朝下滑方向 + 身体前倾 8° + `_wiggle` 循环让 `model.rotation.z` ±0.24 左右**晃**（吊在电线上的摆荡）；路点沿电线的弧线下垂（4 段，先慢后快再缓冲）；落地 `land` 音 + `_on_rope_done` 收尾。测试断言「滑索时最大摆角 > 0.14 弧度」+「落地后姿势复原」。
3. **房间连续感**：第二关地板上（桌后/左后）加入 **背景玩具箱（箱体 + 半透盖 + 4 立柱）+ 橙地毯（带条纹）+ 地上的蜡笔画 + 皮球** → 两关同一个男孩房间：第一关=地板上玩具箱旁，第二关=同一间房的书桌。测试断言背景节点存在。

**测试**：test_l2 57 → **60 项**；test_m0 78 项仍全过；`capture_l2.gd` 跟着改机位并新增 `l2_5a_ropeslide.png`（滑索半途）

## 2026-12-20 · 阶段 13：空间重构（第一关＝书桌上方搁板）+ 下桌改「盆栽的藤」（不再有电线连到椅子）

用户两个空间上的质疑：① 第一关的橙地毯和第二关起点什么关系？更像第一关在书桌后面高一点的架子上、跳下来到桌上。② 电线为什么连到椅子上？不合理。

**① 第一关搬到书桌上方那层搁板**
- `_build_desk` 里加 `ShelfBoard`（z −2.4..−1.2，顶面 y=1.60）+ 两个托架 `ShelfBracketL/R`；搁板上：**玩具箱**（`BgBoxBody` 3.2×1.4×0.8 + 半透盖 `BgBoxLid` + 4 立柱）、**第一关的出口小垫子** `BgMat`、**蜡笔画** `BgCrayon`、**皮球** `BgBall`、两头立着 4 本书 `BgShelfBook*`；搁板后/两侧加隐形边界 `ShelfBoundBack/L/R`
- **`L2_SPAWN` 改到搁板上**（y=1.60，x −2.0..−0.6，z ≈ −1.43，站在玩具箱前面）→ 第二关开场就在第一关的舞台上，往前走掉下 1.6 到桌面（关卡衔接变成一次"跳下来"）。玩具箱要先浅到 0.8 深，才留出站人的位置（一开始放 1.1 深把三只埋进箱子里了，截图看不见人）
- 相机 home 改 (0.35,0.35,3.3) / pitch 38 / dist 24.5（把搁板+书桌+椅子一起框住）

**② 电线不再连到椅子 → 下桌用「盆栽的藤」**
- 删掉电线垂到椅子的 5 段：现在台灯电线（从灯横过桌面 x=3.6 带电 → 右前插线板）只在桌面 + 桌沿垂一小段松圈（台灯自己的线，合理）
- 桌上右侧加**小盆栽**（`DeskPot` + `DeskPotSoil` + `DeskSprout`，位置 (4.05, 0, 1.10)，在带电电线右侧）；`_grow_desk_vine()`：木人在盆栽 F → `DeskVine`（8 段 `_tube`，从花盆翻过桌沿垂到 `L2_VINE_END` (2.0,−1.0,7.4) 椅面）从盆里长出来（scale 0.02→1）
- `_slide_vine()` 顶替 `_slide_rope()`：沿用"吊着晃"的演出（scripted_pose + rotation.z ±0.24 + 5 段路点 + land 音）；只有木人/金属人能滑（纸人「抓不住——她一跳就飘了」），**金属人得先断电**（断电仍需：盆栽在带电电线右侧，只有木人（绝缘）能先跨过去；金属人跨不过 → 去不了盆栽 → 滑藤也不行）
- `_interact_l2` 改成**最近机关**判定（抽屉 / 取电池 / 断口 / 插头 / 盆栽 / 藤，各带半径，取最近的）—— 盆栽、插头、藤三个锚点挤在同一块区域，固定顺序会互相抢
- 提示第 4 层与第 2 层文案跟着改

**测试**：test_l2 60 → **64 项**（出生在搁板 y=1.6 / 搁板+玩具箱+小垫子存在 / 纸人碰盆栽没反应 / 木人长藤 / 纸人抓不住藤 / 木人顺藤滑+摆角 / 落地姿势复原 / 金属人断电后顺藤滑）；test_m0 78 项、test_input 仍过；字体子集重跑（803 字）
**截图**：`capture_l2.gd` 改（`l2_5a_vineslide.png` 替代 ropeslide）

## 2026-12-20 · 阶段 14：第二关目的地的标识（橙坐垫 + 靶心 + 小旗 + 光柱）

用户反馈：第二关椅子当目的地却没有任何标记（第一关有面小旗子），要有明显的标识设计。

**做法**（语言与第一关一致：橙色 + 奶白 + 一面小旗；再加一点"着陆点"的读法）：
- 椅面上铺**橙红坐垫** `ChairCushion`（2.3×0.05×1.6，Color(0.92,0.42,0.26)——比原来的椅面棕更红更跳）
- **奶白边框** 4 条（`CushionEdgeF/B/L/R`）+ 中心**靶心**（两个 `CushionDisc` 圆柱：奶白圆环 r=0.52 + 橙圆心 r=0.34）
- **小旗** `ChairFlagPole` + `ChairFlagPivot/ChairFlag`（0.62×0.38 橙红旗面）：`rotation:y` ±18°/−14° 循环 → 迎风飘，远处也动
- **呼吸光斑** `ChairGlow`（加色 soft_dot，alpha 0.22↔0.52）+ **两片交叉光柱** `ChairBeamA/B`（tex_beam 加色面片，2.0×2.6，alpha 0.18↔0.40）→ 从书桌那头一眼看到"那儿是终点"
- 所有 tween 用 `节点.create_tween()`（跟着节点生死，切关卡不报"target freed"）

**踩的坑**：写 `var btw := bmn.create_tween().set_loops(0)`（`bmn` 来自 `for bmn in [a,b]` 是 Variant）→ GDScript `Parse Error: Cannot infer the type of "btw"` → **脚本编译失败，capture/test 直接卡住**（进程不退出，看起来像"卡死"）。修法：`var btw: Tween = bmn.create_tween()` 再单独 `btw.set_loops(0)`。以后用循环变量调 tween 一律显式标类型。

**截图**：`screenshots/s14_chair_marker.png`（上＝书桌那头远看；下＝椅子近景：坐垫+边框+靶心+小旗+光柱）；已挂到本小节（scripts/notion_devlog_images.py 新增 MAPPING 一行）

## 2026-12-20 · 阶段 15：手机触屏适配（横屏、无键盘可玩）

用户两条设计意见：① 角色切换放**屏幕左上角**，用英文 **Paper / Wood / Metal** + 简洁图标（注意视觉风格）；② **跳 / 互动都在右下角、一上一下两个圆**，互动保留「亮/灰」，跳「长按，或双击后保持长按」都能滑翔。

**输入抽象（M1）** — 新 `src/input_state.gd`：`static var move: Vector2`、`static var jump_held: bool`、`reset()`。
- `toy_char.gd`：`v += InputState.move`（与键盘相加后统一归一）；`space_down = Input.is_key_pressed(KEY_SPACE) or InputState.jump_held` → 「点按跳 / 按住滑翔 / 双击后按住滑翔」三种都成立（边沿 + 按住语义天然覆盖）。**键盘路径零改动**。
- 转镜头不用新代码：右半屏空白处单指拖 → 引擎「触摸模拟鼠标左键」→ `camera_rig` 原有的左键拖动旋转；双指缩放/平移也是原有的。

**触屏 UI（M2）** — 新 `src/touch_hud.gd`（CanvasLayer, layer 20，全 anchor/百分比布局）：
- 出现条件：`DisplayServer.is_touchscreen_available()`（手机/平板开局即显示）或收到第一个 `InputEventScreenTouch`；桌面键鼠永远不显示。调试 `godot --path . -- --touch`。
- 左上三块 `Chip`（自定义 `_draw`）：**Paper**＝折角纸片 + 折痕、**Wood**＝年轮圆片 + 裂纹、**Metal**＝六角螺母 + 中孔；英文名在图标下；当前角色橙底 + 亮色，其余暗底；点一下 `main.set_active(k)`。
- 左下 `StickZone`（Control 盖住左半屏 26%–100% 高、46% 宽）：按下处＝圆心（浮动摇杆），半径 74、死区 0.18，输出 `InputState.move`；松手归零。底座 148、摇杆头 62。
- 右下 `VBoxContainer` 贴右下：**上＝互动**（Ø96）、**下＝跳**（Ø124，副标「按住滑翔」）。互动键每帧读 `main.context_action()` → 有值：亮橙 + 「互动\n拔插销」；无值：`disabled` + 灰。跳：`button_down/up` 写 `InputState.jump_held`。
- 右上 4 个小 chip：**镜头 全局/跟随**（文字跟着 `cam_rig.mode` 变）· **复位** · **提示** · **☰**。
- 竖屏：`is_portrait(vp)` → 整屏遮罩「请把手机横过来 / 这个游戏的画面是横屏的」；提示面板 / 菜单 / 通关时自动收起按钮并 `InputState.reset()`。

**主程序侧**：
- `context_action() -> String`：把 L2 的「最近机关」抽成 `_l2_action_key(c)`（`_interact_l2` 也改用它，一套判定两处用），映射成中文动作名（钻抽屉 / 取电池 / 接电 / 拔插头 / 插插头 / 让藤长出来 / 顺藤滑下）；L1：钻门缝 / 拔插销 / 长藤。**只描述能试什么，不剧透结果**（按错仍由原 toast 反馈）。
- `set_touch_mode(on)`：隐藏键盘键位行 / 状态行 / 旧「提示 H」按钮，提示面板改居中 + 出现「收起」按钮，`再看一条` 去掉 "H"。
- `_layout_hud()`：toast / 提示按钮 / 提示面板 / 菜单 / 通关遮罩 按 `get_viewport().get_visible_rect().size` 重排（`stretch/aspect=expand` 下 19.5:9 手机画布比 1280 宽，原来写死的右下角按钮会飘）。`size_changed` 时重排。
- ☰ 菜单 `_build_pause_panel`：继续游戏 / 重开本关 / 静音 / 触屏说明（手机上没 R、M、F1 可按）。
- 通关：`_win_bg.mouse_filter = IGNORE`；触屏文案「点一下屏幕 → 下一站：书桌（2）」；`main._input` 接 ScreenTouch → `goto_level(2)`（不能放 `_unhandled_input`：`camera_rig` 会先把 ScreenTouch 标成 handled —— 踩过）。

**验证**：
- `tests/test_touch.gd` **49 项**全过（默认不显示 → 首个触摸才出现 / 三角色块英文名 + 高亮 / 点 Wood 切人 / 摇杆推→纸人往屏幕右走 & 松手停 / 点一下跳 / 按住滑翔 / 松开不滑翔 / 双击后按住也能滑翔 / 互动的亮灰文案 + 执行（长藤、长藤第二关）/ 镜头·复位 / ☰ 开关 / 提示面板触屏文案 + 收起按钮 / 通关文案 + 点屏幕进第二关 / 竖屏判定 / 关掉恢复键位行）。
- `test_m0` 78/78、`test_l2` 64/64、`test_input` PASS（键盘零回归）。
- **真机级验证**：本地 `http.server` + Chrome CDP `Emulation.setDeviceMetricsOverride(844×390, mobile)` + `setTouchEmulationEnabled(maxTouchPoints=5)` → 开局自动出现触屏 UI（不用先摸一下）；`Input.dispatchTouchEvent` 点 Wood 块 → 高亮切换 + 角色换人 ✓；按住摇杆右拖 → 摇杆底座/摇杆头出现并被推右，木人走到门缝前，互动键自动变「互动 钻门缝」✓。
- 截图：`screenshots/touch_1_start.png`、`touch_2_act.png`、`touch_3_desk_act.png`、`touch_5_stick.png`、`touch_4_portrait.png`，拼图 `s15_touch_sheet.png`（已挂 Notion）；`tests/capture_touch.gd`（`--resolution 1000x460`）。
- 字体子集重跑：858 字。
- 坑：① `camera_rig._unhandled_input` 对 ScreenTouch 调 `set_input_as_handled()` → 父节点的 `_unhandled_input` 收不到，触屏的「点屏幕下一关」要写在 `main._input`。② 通关遮罩 `ColorRect` 默认 `mouse_filter=STOP` 会吃掉点击 → 置 IGNORE。③ `for bm in [...]` 的 Variant 循环变量上链式 `.create_tween().set_loops(0)` 会 `Parse Error: Cannot infer type`（详见阶段 14）。

## 2026-12-20 · 阶段 15 补记：互动按钮文案固定「互动」

用户反馈：按钮上跟着场景写「互动 钻门缝 / 让藤长出来」等于替玩家做题，还是剥夺探索乐趣 → **文案永远就是「互动」两个字，只保留亮/灰**。

- `src/touch_hud.gd`：`_set_act(ready: bool)`（不再接收 label）→ `disabled = not ready`、`text = "互动"`；`_process` 传 `main.context_action() != ""`。`context_action()` 保留，但只用来判「此刻有没有得互动」。
- 顺手修：`_act_ready` 初值应为 `true`，否则 `_build()` 末尾第一次 `_set_act(false)` 会被「状态没变」的早退跳过 → 按钮开局没置灰。
- 测试：`test_touch` 49 → **51 项**（新增/改写断言：文案恒为「互动」、亮/灰随情境）；`test_m0` 78/78、`test_l2` 64/64、`test_input` PASS。
- 截图：`s15b_touch_sheet.png`（开局灰 / 第一关门缝前亮 / 第二关盆栽旁亮 / 摇杆按住）——已挂 Notion。

## 2026-12-20 · 阶段 16：图标化按钮 + 字体修复 + 提示面板自适应 + 菜单（保存/载入/退出/全屏）

四条用户反馈：① 右上按钮纯文字不好看 → 每个加图标；② 有汉字不显示（如右上「菜单」）→ 全面排查；③ 提示面板四层全展开文本溢出黑框；④ 菜单要有保存游戏/载入游戏/退出游戏（存本地）+ 设置里有全屏显示勾选。

**① 右上按钮 → `ToolBtn`（自绘矢量图标 + 文字）**
- `src/touch_hud.gd` 新增内部类 `ToolBtn extends Button`：`_draw()` 里画图标 + `draw_string` 文字，`refit()` 按文字宽度算按钮宽（图标 22px + 6 间距 + 文字 + 两侧 14）。
- 图标：**相机**（机身 + 镜头圈 + 取景器）= 全局/跟随 · **回转箭头**（3/4 弧 + 箭头）= 复位 · **灯泡**（泡 + 灯座 + 三道光）= 提示 · **三条横线** = 菜单。文字依次「全局/跟随」「复位」「提示」「菜单」。
- 顺带：竖屏遮罩第二行去掉 `⟳`；通关触屏文案的 `☰` 改成「菜单」两个字。

**② 汉字不显示 → 根因是「源字体里没有的字」**
- 排查脚本（一行 Python）：把 `src/**/*.gd` 里出现过的字符 与 `assets/fonts/CJK.ttf` 的 cmap 对比 → 缺失的是 `☰ ⟳ 💡`（Noto Sans SC 无此字形，子集时被丢掉 → 运行时回退默认字体 → Web 上就是豆腐块）。`菜`/`单` 本身都在。
- 处理：`☰`/`⟳` 全部改成自绘图标或纯文字；`scripts/subset_font.py` 末尾加「⚠️ 源字体里没有、会变豆腐块的字」告警（现在只剩注释/标点表里的 `↶ ↺ ⎌ ☰ ✗ 💡`，都不在 UI 上）。
- 新增回归测试：`tests/test_menu.gd` 里遍历场上所有 Label/Button 的文本（含菜单、提示面板、触屏 UI），逐字 `main._font.has_char(c)` → **缺字 0**（菜单/提示/触屏 92 条文本）。

**③ 提示面板溢出 → 面板跟着文本长**
- `_refresh_tips()` 改成：`_font.get_multiline_string_size(txt, LEFT, 516, 17).y` 量文本高度 → 设置 `_tip_text.size`，页脚（已看 n/N + 再看一条 + Esc）跟着下移，`_tip_panel.size.y = 52 + 文本高 + 62`；面板加宽到 560、文本宽 516。触屏模式下居中（`_layout_hud`）。
- 触屏下四层看完时「收起」只留右上角一个（底下那个重复的隐藏）。
- 测试断言：两关四层全展开时 文本底 ≤ 面板高 − 40、按钮底 ≤ 面板高 − 4（第一关 245≤257、第二关 273≤282）。

**④ 菜单：保存 / 载入 / 全屏显示 / 重开本关 / 退出游戏 / 静音**
- `_build_pause_panel` 重做（460×542）：继续游戏 · 保存游戏 · 载入游戏 · 小标题「设置」+ `CheckButton` 全屏显示 · 重开本关 · 退出游戏 · 静音 · 底部小字说明（触屏/键盘两版）。
- 存档：`SAVE_PATH = user://save.json`；`save_game()` 存 `{v, level, active, l1{latch_open,vine_grown,gate_open,gate_propped}, l2{drawer_open,battery_in,plugged,desk_vine}, pos{1,2,3:[x,y,z]}}`；`load_game()` = `goto_level(level)`（先把机关复原）→ `_apply_saved_state(d)` 把进度摆回去：插销隐藏+落地、藤 scale=1、门轴 `rotation.z = GATE_OPEN_DEG`、抽屉 z=0.75 + 托盘可见、电池隐藏 + 火花亮、`_set_plugged()`、桌藤可见 + scale=1、三只位置、当前角色。
- **Esc 也能开菜单**（键盘玩家没 ☰ 按钮）：`KEY_ESCAPE` → 有提示面板先收面板，否则 `toggle_pause()`。`HELP_COMPACT` 加了「Esc 菜单」。
- 全屏：`is_fullscreen()`（web 读 `!!document.fullscreenElement`，桌面读 `window_get_mode`）+ `_menu_fullscreen(on)`（web `requestFullscreen/exitFullscreen`，桌面 `window_set_mode`）；每次开菜单用 `set_pressed_no_signal` 同步勾选状态。
- 退出：桌面 `get_tree().quit()`；web `window.close()` + 关不掉就 toast 提示先保存。

**验证**：`tests/test_menu.gd` **29 项**全过（菜单按钮齐全 / Esc 开关菜单 / 第一关存档→重开→载入：4 个状态 + 3 个外观 + 位置 + 当前角色 / 第二关：抽屉 0.75 + 托盘 + 电池 + 插头拔掉台灯灭 + 桌藤 / 无存档 load 返回 false / 全屏勾选同步 + 切换不报错 / 提示面板两关不溢出 / 界面汉字字形全覆盖）；`test_m0` 78、`test_l2` 64、`test_touch` 51、`test_input` PASS。字体子集重跑 886 字。
**截图**：`iter16_1_tools.png`（带图标的一排）· `iter16_2_menu.png`（菜单+全屏勾选）· `iter16_3_tips_l2.png`（第二关四层提示不溢出）→ 拼图 `s16_iter_sheet.png`（已挂 Notion）。
**坑**：内部类 `extends Button` 里不能定义 `var icon`（Button 原生已有 `icon` 属性 → `Parse Error: Member "icon" redefined`），改用 `glyph`。

## 2026-12-20 · 阶段 17：左上角角色栏换成「卡片」（不再是一行纯文字）

**反馈**：主画面左上角的纯文字不直观，要把「1/2/3 切换角色」和「当前角色」这两件事用视觉分开说清。

**做法**：新建 `src/role_bar.gd`（`RoleBar extends Control`，自绘），替代原来的 `当前：纸人      1 纸人 · 2 木人 · 3 金属人` 一行字。
- 三张卡片横排（118×94，间距 10）：左上角**键帽数字 1 / 2 / 3** · 中间**矢量图标**（折角纸片 / 年轮圆片 / 六角螺母，和触屏同一套图形）· 下面**中文名**（纸人 / 木人 / 金属人）。
- **当前角色那张**：纸色亮底（0.985,0.93,0.80）+ 橙边 2.5px + 整张卡外扩 6px · 深色键帽 + 亮数字 · 右上角橙底**「当前」标签** · 名字下面多一行**天性**（纸人 滑翔·钻缝 / 木人 生长·绝缘 / 金属人 导电·压重）。
- **另外两张**：深棕半透底（alpha 0.80）+ 细边 + 整体缩进去 + 图标压暗、淡键帽、无「当前」标签、无天性行。
- 底下一整条圆角小条：`按 1 / 2 / 3 切换角色　·　跟随镜头 · 静音`（后两项只有生效时才出现）——把「怎么切」和「当前是谁」在空间上分开：切换规则在条上，当前身份在卡片上。
- 鼠标点卡片直接切人（`picked` 信号 → `set_active(k)`，和按 1/2/3 同一条路）；`_hud_help` 下移到 y=154 让位；`set_touch_mode(true)` 时整栏隐藏（触屏用左上角色块）。
- 触屏角色块同步加语言：当前那块右上角一个 28×14 橙底「当前」小标签（图标缩 0.92、中心下移到 0.45h 给它让位，不压图标）。
- 删除 `_hud_status`（原纯文字行），`_update_hud` 改成 `_role_bar.set_active(active_kind)` + `set_status("跟随镜头 · 静音")`。

**验证**：`tests/test_menu.gd` 29 → **36 项**（角色栏可见性 / set_active 同步「当前」/ 点第 3 张卡=按 3 / 按 2 同步 / 角色栏自绘文字字形全覆盖 / 触屏模式隐藏、回键鼠模式显示）；`test_m0` 78、`test_l2` 64、`test_touch` 51 全过；字体子集 896 字。
**截图**：`iter17_1_desktop_paper.png`（当前=纸人全屏）· `iter17_2_desktop_metal.png` · `iter17_3_l2_wood.png` · `iter17_4_touch_chip.png` → 拼图 `s17_role_sheet.png`（已挂 Notion）。

## 2026-12-20 · 阶段 18：手机自动全屏 + 菜单字号 + 提示牌重做 + 触屏手势落实 + 第一关玻璃盒 / 塑料门 / 大插销

五条反馈一起做：

**① 菜单的「全屏显示」太小 → 挪到最底、字号最大；进游戏自动全屏横屏**
- `_build_pause_panel` 改成按 `touch_mode` 重建（`set_touch_mode` 里检测到模式变了就重建）：触屏面板 620 宽、按钮字号 26、行高 66；键鼠 460 / 18 / 50。菜单顺序：继续游戏 → 保存 → 载入 → 重开本关 → 退出游戏 → 静音。
- 最后一行是 `CheckButton`「全屏显示」：触屏字号 **36**、行高 84；键鼠 22。
- `_web_auto_fullscreen()`：JS 里 `go()` 做 `requestFullscreen()` + `screen.orientation.lock('landscape')`，加载即试一次，再挂 `pointerdown/keydown/touchend` 首次手势重试（浏览器规定全屏必须用户手势触发）。JS 用 `node --check` 过语法；置 `window.__pwAutoFs = true` 便于日后在真机核对。

**② 提示词太小太快 → 纸色提示牌 +「留到下一个动作」**
- `_toast` 底部改成一整块圆角牌：`_toast_bg`（米白底 0.985/0.935/0.815 + 橙边 3px + 投影 10）+ `_toast_lbl`（深棕 0.20/0.13/0.07，键鼠 26 / 触屏 30）。
- **不再计时消失**：`_toast_hold`（0.3s 保护）→ 之后只在「下一个动作」时淡出：键盘 W/A/S/D/方向/空格/F/1/2/3/R 新按下（`_input` 里 `TOAST_ACTION_KEYS`）；触屏 `InputState.poke_seq` 变化（点互动 / 跳 / 切人）或摇杆 / 跳从没按变按下。安全上限 `max(secs×4, 10)` 秒。相机键（Q/E/Z/X/C/V）不算动作。
- 排版：`_wrap_text()` 按字宽手动折行（上限 760、触屏视口窄时 `vp.x - 150`），`AUTOWRAP_OFF` + 行数 × 行高算高度。
- **坑**：Godot 的 autowrap `Label` 在文字/字号刚变的那一帧设 `size`，高度会被撑成 1548 px、`VERTICAL_ALIGNMENT_CENTER` 把字甩到屏外（截图里牌子是空的）。连设两次 size 也没用（同一帧）；最后改成代码手动折行 + `AUTOWRAP_OFF` 才稳。`_tip_text` 也顺手加了一次重复设 size。

**③ 触屏手势（单指转镜头 / 双指平移 / 双指捏合）落实**
- `camera_rig.gd` 触屏段重写：`_handle_screen_touch` / `_handle_screen_drag` 直接吃 `ScreenTouch` / `ScreenDrag`——**单指** → `rotate_drag(dx, dy)`；**双指中点** → `pan_drag(mid_delta)`；**双指间距** → `zoom(1/factor)`（远离拉近）。不再依赖「触摸模拟鼠标左键」（之前单指旋转靠这个，容易和第二根手指打架）。
- 新增 `ui_block: Callable`，由 main 注入 `TouchHud.ui_owns(pos)`：摇杆区（左半屏 0..0.46）、三张角色块、互动 / 跳、右上四个工具键、面板 / 竖屏遮罩、通关遮罩 → 落在这些上面起手的手指进 `_blocked_touches`，不当镜头手势。
- 触屏手势期间 `camera_rig` 忽略 `InputEventMouseButton/Motion`（否则模拟鼠标会叠加转镜头）；抬手后键鼠路径照旧。
- 新增 `tests/test_gestures.gd` **23 项**。

**④ 第一关插销更大更「卡住」**
- 奶白塑料粗栓 0.11×0.19×0.80（原 0.07×0.12×0.36）· 红塑料拉头 0.19×0.27·0.16 · **金黄挂锁**（锁体 0.14×0.40×0.36 + 锁孔 + Torus 锁梁绕 Z 转 90° 套在栓上）· **深灰卡座**（上下颚 + 底板夹住栓头）。
- 拉出方向改成朝 +z 抽离卡座（`_latch_home.z + 0.44`）；掉在地上的 `_latch_fallen` 同步放大 + 红头 + 挂锁。

**⑤ 第一关盒子 → 玻璃箱 + 塑料门**
- `_glass_mat()`（α 0.16、roughness 0.06、rim 0.55、双面）：四面墙整面玻璃（原来只有 0.36 高的纸板矮唇）+ 门顶玻璃门楣；箱盖整块玻璃（α 0.14，去掉原右侧缺口）；四角立柱与箱盖四周改白塑料包边。
- `_plastic_mat()`（roughness 0.26、specular 0.85、rim 0.25）：门板塑料蓝 (0.22,0.56,0.86) + 凸起塑料筋 + 亮黄把手 + 灰塑料门轴（去掉 `tex_wood_floor` 木纹）。

**验证**：`test_m0` 78 / `test_l2` 64 / `test_touch` 51 / `test_menu` 53（+17：提示牌留驻·淡出·字号·不出屏，菜单触屏字号与全屏项位置）/ `test_gestures` 23 / `test_input` PASS；字体子集 931 字；Web 导出 pck 6,747,812，zip 16,922,228 B 同步桌面。
**截图**：`iter18_1_l1_default.png`（玻璃盒）· `iter18_2_latch_close.png` · `iter18_4_door_wide.png` · `iter18_5_touch_menu.png` · `iter18_6_touch_toast.png` · `iter18_7_desktop_toast.png` → 拼图 `s18_iter_sheet.png`（已挂 Notion）。

## 2026-12-20 · 阶段 19：左下键帽条 + 操作设置（自定义按键）+ 紫标记 + 去掉挂锁

**① 键位提示行挪到左下角、改成「键帽」图形**（原来在左上角角色栏下面、纯文字）
- 新文件 `src/key_hints.gd`（`KeyHints extends Control`，自绘）：每个键画一块圆角键帽（深棕底 + 亮边 + 底部一层「厚度」）+ 字；**空格画成宽键帽 + 自绘 ␣ 符号**（不再写「空格」两个字）；分组之间是小圆点。
- 面板位置 `(24, vp.y - 高 - 18)`，在 `_layout_hud` 里跟着窗口走；触屏模式隐藏。
- 文案按顺序：`[上][左][下][右] 移动 · [␣] 跳/滑翔 · [F] 互动 · [R] 重置 · [H] 提示 · [C] 镜头模式 · [1][2][3] 切人 · [Esc] 菜单`。**去掉了「（纸人长按滑翔）」**，`跳` 统一写成 `跳/滑翔`（F1 完整键位表、触屏跳按钮、提示面板第 4 层、通关副标题也跟着统一）。
- `_hud_help` 现在只当 F1 展开的完整键位表用（默认隐藏，展开时贴在键帽条上方，两行）。

**② 操作设置（自定义按键）** — Esc 菜单里「静音」下面新增一项，位于菜单靠下、全屏显示上面（触屏菜单没有这一项：手机没键盘）
- 新文件 `src/keybinds.gd`：`ACTIONS` 12 个动作（上/下/左/右、跳/滑翔、互动、切纸人/木人/金属人、重开本关、提示面板、镜头模式）+ 默认键码；`key(id)` 读、`set_key(id, kc)` 写（**目标键被别的动作占用时两边对调**）、`reset_all()`、`save()/load` 存 `user://controls.cfg`；`key_name(kc)` 映射成键帽短名（空格 / Esc / 上 下 左 右 / 回车 / 退格…）。
- 改键面板 `_build_keys_panel`：两列 6 行（动作名 + 键位按钮）、提示行、固定键说明、底部「恢复默认」「返回」。点键位按钮 → 按钮变「按新键…」并禁用其它按钮 → `_input` 里接住下一次按键（`Esc` 取消）→ 立刻写盘 + 刷新键帽条。改键面板开着时 `_unhandled_input` 不触发游戏动作，`Esc` 回菜单面板。
- 接线：`toy_char.gd` 移动 / 跳（`Keybinds.key(...)`，方向键保留为别名）；`main._unhandled_input` 的 1/2/3、F、空格、R、H、C 全改走 Keybinds；`camera_rig` 交出 `KEY_C`（改由 main 处理，避免双切换）。
- 提示牌「下一个动作」判定 `_is_gameplay_key()`：9 个玩法动作 + 方向键/空格别名；转镜头键不算。

**③ 当前角色标记：黄色 → 紫色；脚下实心圆盘 → 空心光环**
- 新 `_marker_mat()`（albedo 0.58/0.30/0.92 + 自发光 0.45/0.20/0.85 ×0.55）。
- 脚下 `Ring` 从 `CylinderMesh`（实心盘）换成 `TorusMesh`（inner = r×1.55、outer = r×1.55+0.075、y=0.035）→ 空心紫色光环；头顶 `Arrow` 锥同材质紫色。

**④ 去掉门栓上的黄色挂锁**（锁体 / 锁孔 / 锁梁 / 掉在地上那把锁），保留奶白塑料粗栓 + 红塑料拉头 + 深灰卡座。

**验证**：新增 `tests/test_keys.gd` **36 项**（默认键位 / 键帽 token（W A S D 各自键帽、空格宽键帽+␣、无「空格」文字、文案含「跳/滑翔」无「跳」）/ 键帽条在左下角 / 菜单有「操作设置」且位置靠下 / 改键面板 12 项 / 改键 F→G 生效且键帽条同步 / 重键对调 / 新键驱动切人·镜头模式 / Esc 取消 / 面板开着 Esc 回菜单 / 恢复默认 / 存盘重读 / 新键仍收提示牌 / 字形覆盖）；`test_m0` 78、`test_l2` 64、`test_touch` 51、`test_menu` 53、`test_gestures` 23、`test_input` PASS；字体子集 949 字。
**截图**：`iter19_1_desktop_hints.png`（左下键帽条 + 紫标记）· `iter19_2_marker_close.png`（紫色光环 + 锥近景）· `iter19_3_keys_panel.png`（操作设置面板，正在设「互动」）· `iter19_4b_latch_zoom.png`（无挂锁的插销）· `iter19_5b_jump_crop.png`（触屏「跳/滑翔」按钮）→ 拼图 `s19_iter_sheet.png`（已挂 Notion）。

## 2026-12-20 · 阶段 20：全屏开关放大（自绘滑动开关）+ 首次触摸强制全屏

**① 菜单「全屏显示」的开关太小 → 换成自绘大开关**
- 新文件 `src/switch_btn.gd`（`SwitchBtn extends Button`，自绘）：左边文字 + 右边滑动开关（椭圆轨道 + 白色圆形滑块，开时轨道橙色、滑块靠右并带一个深色小对勾）。
- 触屏：字号 36、轨道 96×52、滑块直径 42（原来 CheckButton 的勾选图标只有十几像素，手机 ×0.66 后看不清）；键鼠：22、64×34。
- 用法和原来一样：`_menu_fullscreen(on)` 接 `switched` 信号；`toggle_pause()` 里用 `set_on_no_signal(is_fullscreen())` 同步状态。

**② 首次触摸强制全屏（横屏）**
- `_web_auto_fullscreen()` 的 JS 重写：`go()` 里先试 `requestFullscreen()`（成功 → `screen.orientation.lock('landscape')`）；加载时试一次；之后在 **capture 阶段** 监听 `pointerdown / touchstart / touchend / pointerup / click / keydown`（`{capture:true, passive:true}`，抢在引擎 consume 事件之前），玩家第一次点屏幕任何位置就进全屏 + 锁横屏；**真的进去了才撤监听**（被拒绝则在下一触摸继续重试）；另挂 `fullscreenchange / webkitfullscreenchange` 兜底补一次 orientation lock；留 `window.__pwAutoFs`、`window.__pwGo` 供真机核对。JS 用 `node --check` 过语法。

**验证**：`test_menu` 53 → **56 项**（开关是 SwitchBtn、标签「全屏显示」、`.on` 状态与 `is_fullscreen()` 一致、触屏轨道 ≥90×48 / 占满行宽、点一下翻转）；`test_m0` 78、`test_l2` 64、`test_touch` 51、`test_gestures` 23、`test_keys` 36、`test_input` PASS；字体子集 962 字。
**截图**：`iter20_1_touch_menu_switch.png`（触屏菜单）· `iter20_2_switch_zoom.png`（开关放大）→ `s20_iter_sheet.png`（已挂 Notion）。

## 2026-12-20 · 阶段 21：竖屏遮罩的字放大

- 原因：竖屏时 `canvas_items + expand` 把画布撑成 1280×2681，再缩到手机屏宽（≈0.33 倍）→ 原来固定 34 号字只剩 ~10 CSS px。
- 改法：`TouchHud._fit_rotate_text(vp)` 按画布宽度算字号——标题 `clampf(w * 0.085, 64, 220)`（1280 画布 → 109，390 宽手机 ≈ 33 px，约占屏宽 70%）、副标题 `w * 0.045`（≈20 px）、图标 `w * 0.24`；视口变了才重算（`_rot_vp` 记录）。
- 新增自绘 `RotIcon`（竖着的手机轮廓 + 听筒/主页键 + 绕转 3/4 弧箭头 + 箭头三角），放在文字上方。
- 主标题颜色提到 (1.0,0.95,0.84)，副标题 (0.82,0.72,0.56)（原来偏暗）。
- 验证：`test_touch` 51 → **56 项**（标题 ≥96 画布像素、折算 390 宽手机 ≥30 CSS px、副标题 ≥17 px、图标 ≥200、宽画布仍 ≥96）；其余测试照旧。截图 `iter21_portrait.png`（420×880 竖屏实拍）已挂 Notion。

## 2026-12-20 · 阶段 22：第三关「屋里 · 鱼缸与窗」（夜里）

定稿见 `docs/level3-plan.md`（先定稿再开工）。第二关结束在书桌前的椅子上，这一关是**离开房间**：门打不开 → 只能翻窗。主题 **水**（木人浮 / 金属人沉 / 纸人怕水）+ **磁**（金属人是铁，会被磁吸住）。

**场景（`_build_room3()`，地板 y=−2.7 延续第二关）**
- 22×12 的夜里的儿童房：三面墙 + 踢脚线；左墙**房门**（球形把手离地 3.6、门底塞门垫）；后墙**书桌 + 书墙 + 蜡笔画**；**椅子**（起点，座面 y=−1.0）+ 椅背 + 四条腿；**地毯 + 条纹**；第一关那个**玩具箱**；积木 ×2、皮球、拖鞋 ×2、绘本（都是地板上的小地形/矮台阶）。
- 右墙：**鱼缸柜**（沿墙 4.6 长，台面 y=−0.9）——A 码头（z 1.0..1.6）+ 缸口（z 1.6..4.6 / x 9.1..10.5，缸底 −1.75，水面 −1.05，两片侧玻璃）+ B 码头（z 4.6..5.6）；缸内白砂 / 蓝色水体（α0.28）/ 水面（α0.52，轻微起伏）/ 沉木 / 水草 ×3 / **缸内台阶**（B 端，帮金属人爬出）/ **滤筒 + 黄色开关**（`Pump3`）/ **气泡**（`TankBubbles3`，关泵即停）/ **两条小鱼**（摆尾、来回游）/ **鱼缸灯**（冷蓝绿 OmniLight，屋里唯一亮源，夹在 A 码头柜沿）/ **泡沫板**（`FloatBoard3`，1.1×0.7，板面 = 水面）。
- 窗：白窗框 + 两扇推拉玻璃（A 扇有白边、可滑开 0.62）+ 室内侧**磁吸纱窗**（半透明网 + 四边深灰磁条 + 6 个磁块）+ 窗外**月光 OmniLight**（纱窗塌了能量 0.55→2.3）。
- **雨棚**（x 11..14.5，顶面 −0.55）+ 三面隐形挡板 + 目的地标记（橙垫 + 奶白边 + 靶心 + 小旗 + 两片交叉光柱）。
- 上柜台阶：**矮脚凳**（顶 −1.9）→ **一摞绘本**（顶 −1.4）→ 柜面（−0.9），每级 ≤0.7。
- `_set_night(n == 3)`：第三关把主光 1.08→0.10（冷蓝）、天光 0.36→0.08、环境 0.36→0.16 并把背景压成深夜蓝。

**玩法（`_check_l3` / `_l3_action_key` / `_interact_l3`）**
- 状态：`pump_on` / `board_dock`（mid·A·B）/ `screen_state`（on·attached·fallen）/ `window_open`。
- `toy_char` 新增 `in_water / water_y / water_speed`：木人在水里浮到 `水面−0.42`、金属人浮到缸底、水里横向速度 ×0.72；**水里可以起跳蹬出来**（跳的瞬间清 `in_water`，main 只在 `velocity.y ≤ 0.05` 时才算「在水里」）。
- 纸人一沾水（y < 水面−0.12）→ 弹回最近的码头 + 「纸人一沾水就软了」。
- 金属人靠近还吸着的纱窗 → 自动吸附到 `L3_METAL_STUCK`（frozen）；木人按 F 拉 → 两 只抖 3 下 → 纱窗塌（旋转 74°、落到窗台）+ 月光变亮 + 金属人落地；纸人按 F → 「力气太小」。
- 推窗：纱窗塌了之后，金属人按 F 推开（`_win_sash` z 4.575→5.195），木人/纸人 → 「窗轨太涩了」。
- 推板：只有木人在水里能推；泵关着才能推（关泵要求人在缸底 y<−1.5，木人浮着够不着 → 「够不着」）；板上有纸人 → **摆渡**（板 + 纸人 + 木人 z 一起 +2.0，中间板上下轻晃 0.035）。
- 掉出场景（y<−3.6）→ 回椅子。
- 存档新增 `l3` 段（关泵 / 板码头 / 纱窗塌 / 窗开），读档把外观摆回去；`load_game` 允许 level 1–3；通关后空格 / 点屏幕按 `level < 3` 进下一关；`_win_title` 第三关「逃出房间！」、副标题「下一站：屋外（待续）」。
- 提示 4 层 + `_tip_next_step` 第三关 10 个分支；`context_action` 第三关文案（推门 / 按水泵开关 / 推板 / 推板过缸 / 拉金属人一把 / 推窗）。

**验证**：新增 `tests/test_l3.gd` **73 项**（初始状态与节点齐全 / 夜里主光环境压暗 + 鱼缸灯亮 + 月光被滤 / 机位 / 提示层 / 三级台阶高度 ≤0.9 / 试门 / 纸人落水弹回码头 / 木人浮 与 金属人沉 / 泵开着推不动板 & 木人够不着泵 / 金属人缸底关泵（气泡停）/ 木人推板到 A 码头 / 纸人踩板不被水打湿、纸人推不动 / 摆渡过缸（板与纸人一起到 B）/ 木人从水面跳得出缸、金属人从缸内台阶跳得出缸 / 金属人被吸住 / 纸人拉不动 / 木人拉塌纱窗 + 月光变亮 + 金属人落地 / 纸人推不动窗、金属人推开 / 三只到雨棚通关 + 标题副标题 / 掉出场景回椅子 / 重进第三关复位 / 存档读档（关泵·板·纱窗·窗）/ 字形齐全）。全量回归：m0 78、l2 64、touch 56、menu 56、gestures 23、keys 36、input PASS；字体子集 1008 字。
**截图**：`l3_0_start`（开局·夜里的房间）/ `l3_1_tank`（木人浮在水面 + 泡沫板 + 鱼缸灯）/ `l3_2_metal_bottom`（金属人沉在缸底滤筒旁）/ `l3_3_screen_stuck`（金属人被纱窗磁条吸住）/ `l3_4_screen_fallen`（纱窗塌了、月光进来）/ `l3_5_window_open`（窗扇推开）/ `l3_6_awning`（雨棚目的地）→ 拼图 `s22_l3_sheet.png`（已挂 Notion）。

## 2026-12-22 · 阶段 23：互动提示 —— 靠近可互动物 → 轮廓高亮 + 互动键发光

**需求**：角色靠近可互动的物体时给一个提示——① 目标可互动物体的**轮廓高亮**；② 手机上**「互动」按钮发光高亮**；③ 电脑上屏幕底部的 **「F」按键高亮发光**。只说「这里能按 F」，不写动作名、不剧透解法（延续「不改，太多提示就没意思」的底线）。

**统一判定（`src/main.gd`）**
- 新增 `interact_key()`：当前角色此刻按 F 会做/会尝试的那件事的 key（`""`=没有）。第一关逻辑抽成 `_l1_action_key(c)` → `crawl / latch / vine`；第二关用 `_l2_action_key`；第三关用 `_l3_action_key`。`busy` / `won` / 无角色时返回 `""`。
- `context_action()` 改成基于 `interact_key()`（文案输出与之前逐字相同），三处（按 F 做什么 / 触屏文案 / 高亮目标）永远一致。

**3D 轮廓高亮（新 `src/interact_glow.gd` + main 驱动）**
- Shader `unshaded, cull_front, depth_draw_never`：`VERTEX += NORMAL * grow * (0.72 + 0.28*power)`，`ALBEDO = glow_color * (0.86 + 0.5*power)`。挂在网格的 `material_overlay` 上 → 一圈外扩的背面外壳，看起来就是物体轮廓外面的一圈金光，不染色本体。
- `InteractGlow.make_mat(grow)` / `apply(root, mat, out)`（递归收集 MeshInstance3D，跳过半透明玻璃/水面/面片）/ `clear(out)`。
- main：`_hl_targets(key)` 映射（L1 门板 GateHinge / 插销 / 土堆 Soil；L2 抽屉 / 电池 / 断口两头 GapEndA·B / 插头 / 盆栽+嫩芽 / 桌上藤；L3 房门 Door3 / 水泵滤筒 / 泡沫板 / 纱窗 / 可滑窗扇 `_win_sash`）；`_hl_grow(key)` 0.025~0.14（大物件粗一点）；`_update_interact_glow(delta)` 每帧：key 变了就换目标、`power = 0.65 + 0.35*sin(t*5.2)` 呼吸；`touch_mode / tips_open / pause_open / won / busy` 时不亮；`goto_level` 调 `_hl_reset()`。

**键鼠：F 键帽发光（`src/key_hints.gd`）**
- token 给互动键加 `hot_id: "interact"`；`set_hot(on)` + `_process` 推进 `hot_pulse`；`_draw_keycap_hot()`：暖橙键面（亮金↔浅橙随呼吸）、亮边框、`shadow_size` 7→14 的外圈光晕、文字改深棕；其它键帽仍是暗色。

**触屏：互动按钮发光（`src/touch_hud.gd`）**
- 新 `_st_act_glow`（亮金底 + 4px 亮边 + `shadow_color` 光晕）；`_set_act(ready)` 可用→`_st_act_glow`、不可用→`_st_off`（并换深/浅字色）；`_pulse_act_glow()` 每帧改 `shadow_size 8→20`、`shadow_color` alpha、`bg_color` 呼吸。
- 触屏模式下 3D 轮廓关掉（`_update_interact_glow` 在 `touch_mode` 时把 key 视为空）——小屏上轮廓看不清，按钮发光更直接。

**验证**：新增 `tests/test_glow.gd` **52 项**（开局无高亮 / 三关每个 key 的描边目标正确 / 靠近亮且网格都挂同一材质 / 离开摘干净无残留 / `busy` 灭 / 切关清零 / 通关灭 / 窗开了不再亮 / 键帽条 `hot_on` 与 `hot_id` 标记 / 触屏 `_st_act_glow` + 呼吸 `shadow_size` 变化 + 离开回灰 / 未知 key 不返回目标）。全量回归：m0 78、l2 64、l3 73、touch 56、menu 56、gestures 23、keys 36、input PASS。无新增中文文案 → 字体子集不用重做（字形测试仍过）。
**像素级 A/B**：门板 / 抽屉的「有 vs 无高亮」帧对比确认确有像素差（门板 1147 px、抽屉 474 px）；vision 复核八格拼图：第 1 格（开局）无描边作对照，2–7 格目标均亮、第 8 格触屏「互动」按钮发光。
**截图**：`g2_0_l1_idle` / `g2_1_l1_gate` / `g2_2_l2_pot` / `g2_3_l2_drawer` / `g2_4_l3_pump` / `g2_5_l3_board` / `g2_6_l3_door` / `g2_7_touch_act` → 拼图 `s23_glow_sheet.png`（已挂 Notion）。
**备注**：`docs/claude-code-design-review-2026-12-22.md`（Claude Code 的设计评估）里 P0「靠近可互动物没提示」与本阶段对应（只给「能按 F」不给解法）；其余条目（夜关暗部对比、README 过期、六间房体量）README 已顺手更新。

## 2026-12-22 · 阶段 24：P1 两条 —— 键位行补「转视角」+ 第三关暗部提亮

来自 Claude Code 设计评估（`docs/claude-code-design-review-2026-12-22.md`）的两条 P1，只做这两条：

1. **键位行加「转视角」**：`_key_hints_tokens()` 在「移动」后面插入 `{"k": "Q/E"} + {"t": "转视角"}`（Q/E 是固定键，不随改键变）。加了这一项后键帽条宽到 1120 px，在 1280 宽下压到了右下「提示」按钮（test_keys 的「不压到提示按钮」断言失败）→ 把 `key_hints.gd` 的间距收紧一档：`GAP_K 4→3`、`GAP_T 8→6`、`GAP_SEP 12→7`，整条回到 1008 px（右缘 1032 < 极限 1080，「提示」按钮在 1140）。字形已有（转/视/角都在字体子集里）。
2. **第三关暗部提亮**：`_set_night(true)` 的值从 ambient 0.16 / sun 0.10 / sky_fill 0.08 / bg (0.09,0.11,0.17) / 环境光色 (0.55,0.66,0.95)
   → **ambient 0.24 / sun 0.20 / sky_fill 0.16 / bg (0.11,0.13,0.21) / 环境光色 (0.60,0.70,0.97)**（太阳色也稍亮一点 0.66,0.75,1.0）。
   仍保持 test_l3 的夜晚断言（sun < 0.3、ambient < 0.25、鱼缸灯 > 1.5、月光 < 1.0）。开局画面平均亮度 35 → 53（+52%），家具/地板/椅子/书桌/玩具箱一眼能辨；仍是深蓝夜色（vision 复核：明显更好读、仍像夜里、不发灰）。

**验证**：test_keys 36、test_l3 73、test_m0 78、test_menu 56、test_touch 56、test_glow 52 全过；字形检查 转/视/角 都在。
**截图**：`p1_1_l1_hints.png`（键位行含 Q/E 转视角）、`p1_2_l3_start.png`（提亮后夜景）、`p1_3_l3_sill.png`（提亮后窗台近景）→ 拼图 `s24_p1_sheet.png`（键位行放大 / 夜·提亮前 / 夜·提亮后 / 提亮后近景，已挂 Notion）。

## 2026-12-22 · 阶段 25：删掉右下角多余的「提示 H」按钮

**原因**：左下角键位行里已经有 `[H] 提示`（阶段 24 加完「Q/E 转视角」后那一行也完整了），右下角那块大按钮重复、多余，而且占地方。

**改动（`src/main.gd`）**
- 删掉 `var _tip_btn`、`_build_hud()` 里的 `_make_button(layer, "提示  H", …)`、`set_touch_mode()` 里对它的显隐、`_layout_hud()` 里对它的定位。
- 提示面板（`_tip_panel`）与 `toggle_tips()` 保留：键鼠按 **H** 打开（键位行里写着），触屏走右上**灯泡**图标按钮，面板里的「再看一条 H」按钮照旧。
- `tests/test_touch.gd` 两条断言改成：键鼠模式下键帽条在且 `_tip_btn` 已不存在（`main.get("_tip_btn") == null`）；触屏模式下键帽条隐藏、提示走右上灯泡。

**验证**：全量测试 m0 78 / l2 64 / l3 73 / glow 52 / touch 56 / menu 56 / gestures 23 / keys 36 / input PASS；截图确认右下角按钮消失、按 H 仍能弹出提示面板。

## 2026-12-22 · 阶段 26：第三关上柜台面重做（可推积木）+ 堵掉纸人绕过鱼缸的两条路

**试着玩出来的两个问题**
1. 木人 / 金属人**根本跳不上鱼缸柜台面**：原来地板→矮脚凳 0.80，实测爬升能力 纸人 0.85 / 木人 0.70 / 金属人 0.25 → 木人和金属人都卡在第一步（金属人连 0.3 的坎都上不去）。
2. 纸人**不需要任何帮助就能过缸**：① 从鱼缸侧面的薄边沿（0.1 宽）或柜后靠墙那条（0.4 宽）走过去；② 直接跳过缸、落到对岸水面 → 旧逻辑按 z 判断「送回最近的码头」→ 直接送到 B 码头（= 过了）。

**改法（按用户思路：地上散积木、金属人推到鱼缸侧面垫成小台阶；边沿保留但很薄易滑；横跳落水一律回起跳点）**

*一、台阶重排：6 级 × 0.30，从地板一路到柜台面*
- 数值：`L3_STOOL_POS`（矮脚凳顶）→ (8.74, **−1.20**, 1.45)、`L3_BOOKS_POS`（绘本摞顶）→ (8.13, **−1.50**, 1.45)，两个都转成「薄在 x、宽在 z」；桌腿 `DeskLeg3R` 挪到 z 0.85 让路。
- **三块可推积木**（`PushBlock30/31/32`，`_l3_blocks`）：尺寸 0.62×h×0.62，h = **0.30 / 0.60 / 0.90**（红/蓝/黄），初始散在 (6.9,3.4) / (4.3,3.6) / (2.4,2.2)。顶面就是上柜第 1/2/3 级；理想台阶位 `L3_BLOCK_SPOT` = x 6.32 / 6.95 / 7.58（z = 1.45，沿 +x 一级级上去）→ 绘本 8.13 → 矮脚凳 8.74 → 柜台面 x ≥ 9.0。
- **推积木（`_l3_push_blocks`）**：只有金属人推得动——按 `move_dir`（toy_char 新增：被挡住时 velocity 会变 0，所以另记一份输入方向）推，步长 = 金属人速度 × delta；`_l3_block_free` 用 xz 矩形挡住「房间边界 + 玩具箱/矮脚凳/绘本/皮球/桌腿/拖鞋/地上绘本 + 另两块积木」（`L3_BLOCK_SOLIDS`）。纸人/木人撞上去只 toast「积木纹丝不动——推不动，得靠金属人」（4 秒节流）。
- **抬金属人跳跃**：`CHAR_DEFS[3].jump 2.4 → 3.8`（实测最高点 **0.41**，> 最小方块 0.30；木人 4.9→0.64、纸人 5.4→0.78 不变）——否则「金属人推得动方块却跳不上方块」。
- **缸内两级台阶**（`TankStep3A/B`，顶 −1.45 / −1.15，各 0.30）+ 缸底 −1.75 → B 码头 −0.90，金属人也能自己爬出缸；`_l3_safe_dry` / `_check_l3` 里 `in_water` 改成「不在落地状态才算泡着」，并在 toy_char 里给金属人加了「沉底型」（water_y < −900 → 正常下落，不 lerp），这样缸里台阶不会把他拽回缸底。
- **窗台半级**：B 码头边加 `SillBox3`（顶 −0.55）→ 码头 −0.90 → 箱子 −0.55 → 窗台 −0.20，每级 0.35（金属人也上得去）。

*二、堵纸人绕路*
- **薄边沿打滑**（`_l3_ledge_dir` + `_check_l3` 每帧）：缸前那条 0.1 宽的薄沿（x 8.97–9.34，z 1.62–4.60）往 +x 滑、缸后靠墙那条 0.2 宽的窄台（把 `CabGap3` 收到 10.8..11.0 并补 `CabBackFill3` 10.6..10.8）往 −x 滑：站上去每 0.20 秒被推 0.16，很快掉进缸里 + 音效 + toast「鱼缸边沿太窄了，站不稳——会滑下去」。A/B 码头不算边沿。
- **落水回起跳点**：`_l3_paper_wet` 不再按 z 判断送哪个码头，改成送回 `_paper_dry_pos`（纸人上一次站稳的干地方：`is_on_floor` 且在 `_l3_safe_dry` 里——不在缸口/薄沿/缸后窄台一带）；toast 改「纸人一沾水就软了——回到刚才站稳的地方」。所以横跳过缸、从边沿滑下去，都只会回到自己起跳的那边。

**验证**：`tests/test_l3.gd` 扩到 **96 项**（新增：三块积木与高度、推不动→提示、金属人推得动、推到柜前就停、摆到位 stairs_built、金属人实跳 6 级台阶每级 +≥0.25、纸人也跳得上、纸人落水回 A 码头而不是 B、薄沿识别+打滑落水回码头、缸后窄台也算边沿、缸内两级台阶实跳、读档恢复积木位置；改：台阶高度断言 ≤0.30/≤0.35、金属人跳跃高度 0.41 > 0.30、木人浮/金属人沉落点、字形追加新词）。全量回归 m0 78 / l2 64 / l3 96 / glow 52 / touch 56 / menu 56 / gestures 23 / keys 36 / input PASS。字体子集 1008 → **1032** 字（新增 散窄想丝 等）。
**截图**：`l3b_0_start`（开局·散落的积木）/ `l3b_1_stairs`（积木→绘本→矮脚凳→柜台面，近景）/ `l3b_2_stairs_wide`（宽景）/ `l3b_3_tank_steps`（缸底两级台阶）/ `l3b_4_blocks_scattered`（散落积木近景）→ 拼图 `s26_l3fix_sheet.png`（已挂 Notion）。

## 2026-12-23 · 阶段 27：积木提示只说现象 + 每版都出 macOS 本地包

1. **提示不点名**：推積木撞不动时原来是「积木纹丝不动——%s推不动，得靠金属人」，把答案（金属人）直接说出来了。改成只说现象「**积木纹丝不动**」（toast 2.0 秒）；谁推得动留给玩家自己试（三只切换本来就是一键）。
2. **macOS 本地包**：新增 `export_presets.cfg` 的 `[preset.1] name="macOS"`（universal：arm64 + x86_64；bundle id `com.ukifubye.paperwoodmetal`；ad-hoc 签名 `codesign/codesign=1`；distribution_type=0）。godot 要求 arm64 导出必须开 ETC2/ASTC 纹理导入 → `project.godot` 的 `[rendering]` 加 `textures/vram_compression/import_etc2_astc=true`（Web 导出不受影响）。
   导出：`godot --headless --path . --export-release "macOS" build/mac/PaperWoodMetal.app` → 可执行文件 `Contents/MacOS/玩具人出逃记`（170 MB，pck 内嵌）→ `ditto -c -k --sequesterRsrc --keepParent PaperWoodMetal.app ../paper-wood-metal-macos.zip` → 拷到 `~/Desktop/Paperman/paper-wood-metal-macos.zip`（67.5 MB）。
   `scripts/release_all.sh` 一条命令出齐 Web + macOS 两个包并拷桌面（以后每版都跑这个）。本机启动验证：直接跑 .app 里的可执行文件，8 秒无报错退出码正常。ad-hoc 签名 → 第一次打开若被 Gatekeeper 拦（只有从网上下载才会带隔离属性），右键 → 打开 即可。

**验证**：test_l3 96（推积木两条断言改成 `last_toast == "积木纹丝不动"`）、test_glow 52 通过；Web 重新导出 + zip + 拷桌面；macOS zip 拷桌面；devlog 本段；README 加 macOS 构建/发布命令。

## 2026-12-23 · 阶段 28：把反馈牌（toast）的停留规则改回「只等下一个动作」——彻底删掉计时上限

**发现（玩家问「2.0 秒」是从哪来的）**：阶段 18 把提示牌改成「留到下一个动作」，但当时留了个兜底上限 `_toast_left = max(secs×4, 10)`——于是：
- 47 处 `_toast("…", secs)` 的 1.6 / 1.8 / 2.0 / 2.2 / 2.4 / 2.6 / 2.8 / 3.4 全部还留在调用点上，但它们**已经不再决定显示时长**，只是把上限从 10 秒抬到 13.6 秒（2.0 → 10 秒整）。玩家啥也不干，等 10 秒提示牌也会自己消失 → 和「直到下一个动作」的规则不一致。
- 机制本身是一致的：所有 47 条反馈走同一个 `_toast()`；「下一个动作」= 玩法键（方向/跳/互动/切人/重置，含方向键/空格别名，`_is_gameplay_key`）+ 触屏 poke（互动/跳/切人）+ 摇杆/跳从没按变按下；转镜头 Q/E/Z/X/C/V 不算；`_toast_hold 0.30s` 防「同一下按键立刻把它关了」。菜单/键位提示等其它 UI 是另一套，不受此规则管。

**改法**：
- `_toast(text: String)` —— 删掉 `secs` 参数与 `_toast_left` 变量；`_toast_tick` 里只剩 `poked or fresh_move` 触发淡出；`_toast_hold` 保护与 `TOAST_FADE` 不变。50 处调用点机械去掉 `, x.x`。
- 注释与 README 同步（「几秒淡出」→「一直留到下一个动作」）。
- `tests/test_menu.gd`：`_toast_tick(12.0)` 断言「撑到安全上限会自己淡出」改为「连走 120×0.5s＝60 秒不做动作，提示还在、没开始淡出」，再按 W 才淡出（56 → **58 项**）；`test_keys` 里 `_toast(..., 2.0)` 同步。
- 顺手修 `test_l3` 的抽风：金属人上柜台阶实跳的起点原来用块中心（6.32/6.95）——金属人半径 0.34 > 半块宽 0.31，站在一块顶面时中心不能贴着下一级立面（会重叠 0.02，偶尔起跳被弹回 → 「中→高 +0.00」）。起点改成 6.15 / 6.80 / 7.42 / 8.00 / 8.60，连跑 3 次 96/96。

**验证**：全量 test_m0 78 / test_l2 64 / test_l3 96 / test_glow 52 / test_touch 56 / test_menu 58 / test_gestures 23 / test_keys 36 / test_input PASS；Web + macOS 两个包重出并拷 ~/Desktop/Paperman（`bash scripts/release_all.sh`）。

**还没动、想先问的**：还有几条 toast 仍然在报解法（不是只报现象）——「水流太急，板被顶住了——先把水泵关掉」「够不着——得沉到缸底才按得到」「纸人推不动——得让浮在水上的木人来」「金属人沉在缸底，够不着水面上的板」「板已经在你这一头了——让纸人踩上去」「泡沫板靠到 A 码头了——让纸人踩上去」「渡过去了——纸人下板，三只都到 B 码头这边」「金属人被纱窗的磁条吸住了，得有人拉他一把」。要不要按「积木纹丝不动」的标准压成纯现象（只留前半句）？

## 2026-12-23 · 阶段 29：第三关（连带第二关）反馈文案全面「只说现象」——不再直接报答案

玩家：「第三关怎么可以有这么多提示，对玩家来说答案贴脸太无聊了。不要给玩家直接报答案！」→ 把上一阶段列出的 8 条 + 第三关其它带解法/点名的句子全部压成纯现象，第二关同类的「土没反应——好像只有木人认得它」一并改掉。

| 旧 | 新 |
|---|---|
| 水流太急，板被顶住了——先把水泵关掉 | 水流太急，板被顶住了 |
| 够不着——得沉到缸底才按得到 | 够不着 |
| 纸人推不动——得让浮在水上的木人来 | 纸人推不动 |
| 金属人沉在缸底，够不着水面上的板 | 够不着——板在水面上 |
| 板已经在你这一头了——让纸人踩上去 | 板已经靠在这头的码头了 |
| 泡沫板靠到 A 码头了——让纸人踩上去 | 泡沫板靠到 A 码头了 |
| 渡过去了——纸人下板，三只都到 B 码头这边 | 渡过去了——板靠到对岸的码头了 |
| 金属人被纱窗的磁条吸住了，得有人拉他一把 | 金属人被纱窗的磁条吸住了 |
| 磁条一松，整片纱窗塌了下来——月光照进来了 | 整片纱窗塌了下来——月光照进来了 |
| 窗扇滑开了——三只都翻出去，落到雨棚上 | 窗扇滑开了 |
| 水泵停了——水面静下来了 | 水泵停了，水面静下来了 |
| 把手太高拧不动——门底也被门垫塞死了 | 把手太高，拧不动 |
| 纸人力气太小，拉不动 | 拉不动——力气太小 |
| 鱼缸边沿太窄了，站不稳——会滑下去 | 鱼缸边沿太窄了，站不稳 |
| 纸人一沾水就软了——回到刚才站稳的地方 | 纸人一沾水就软了 |
| 土没反应——好像只有木人认得它（第二关） | 土没反应 |

没动的：纯现象/纯天性的（「积木纹丝不动」「窗轨太涩了，推不动」「太重了，风托不起来」等）；按 H 打开的四层渐进提示面板（目标/观察/天性/下一步，玩家主动按才出现）里的「下一步」仍然是逐步操作指引——如果也嫌贴脸，说一声就降级。

**验证**：test_l2 断言改 `last_toast == "土没反应"`（64/64）；全量 m0 78 / l2 64 / l3 96 / glow 52 / touch 56 / menu 58 / gestures 23 / keys 36 PASS；无新增字形（只删字）；Web + macOS 重出拷桌面；devlog 本段。

## 2026-12-23 · 阶段 30：试玩反馈迭代——菜单收进「设置」、提示一条一条看、鱼缸加长 / 板变小 / 窗加宽

**0. 菜单重排 + 「设置」子面板**
- 菜单顺序：`继续游戏 → 重开本关 → 保存游戏 → 载入游戏 → 设置 → 退出游戏`（退出在最底）；静音开关 / 全屏开关 / 操作设置从平铺列表里拿掉，统一进新面板 `_settings_panel`（静音 SwitchBtn、全屏 SwitchBtn、操作设置（仅键鼠）、返回）。
- `settings_open` 状态：`_open_settings / _close_settings`；Esc 先关设置再关菜单；`_close_keys_panel` 按 `settings_open` 决定回到设置还是菜单；打开菜单时重置设置状态。`_pause_mute()` → `_settings_mute(on)`（SwitchBtn 语义）；`_pause_mute_btn` 类型 Button → SwitchBtn。

**1. H 提示面板：一条一条看**
- 原来把已解锁的层全堆在一个 Label 里（`· 目标 …\n· 观察 …`），越长越乱。现在 `_refresh_tips` 只显示**最新一条**（`layers[n-1]`），文字放进独立卡片 `_tip_card`（内层圆角框），新解锁的一条整块盖掉上一条；计数改成「第 n / 4 条」，面板高度跟着这一条的高度走。

**2. 积木顶面泛白**
- 每块积木顶上叠的那块近白盖板（`PushBlock3xCap`，Color 0.96/0.93/0.84）删掉——顶面泛白就是它。

**3. 窗户太窄，金属人过不去**
- 旧：窗洞 4.25..5.55（1.3 宽）、窗扇 0.66 宽 → 滑开后开口只有 0.61 而金属人身宽 0.68 → 真的卡住。
- 新：窗洞 **4.0..6.0（2.0 宽）**，两扇各 0.90：可滑窗扇 `L3_WIN_SASH_Z 4.63` → `L3_WIN_SASH_OPEN_Z 5.53`，固定扇 `L3_WIN_FIX_Z 5.53` → 开口 ≈1.08。右墙、窗框、窗台（z 3.95..6.05）、纱窗（加宽到 2.02 + 4 颗螺栓）、磁吸位置（z 5.0）、月光同步挪到新窗中心。实测金属人从窗台直走出窗洞落到雨棚（x 11.6+，y −0.55）。

**4. 鱼缸加长 + 泡沫板变小 + 给金属人让出泳道**
- 鱼缸 3.0 → **5.2 m**：`L3_TANK_Z0 −0.6 / L3_TANK_Z1 4.6`；柜体 z −1.9..5.6；A 码头挪到 z −1.9..−0.6；B 码头不动（4.6..5.6，靠窗）。缸内（沙/水/水面/玻璃/缸壁/沉木/水草/两级出水台阶/滤筒/气泡/鱼/缸灯）全部按新长度重摆；上柜台阶整条（绘本摞、矮脚凳、三块积木理想位 `L3_BLOCK_SPOT`）挪到 **z = −1.25**（A 码头正中），散落点不变；L3_BLOCK_SOLIDS 增加小书桌矩形、改凳/书摞矩形；`_l3_stairs_built` 的 z 判定跟着改。
- 泡沫板 1.1×0.7 → **0.5×0.55**（`L3_BOARD_HX 0.25 / L3_BOARD_HZ 0.275`），贴前壁那侧 `L3_BOARD_X 9.35`，右边留出 **0.90 宽泳道**给金属人；`_paper_on_board()` 判定改用板半宽。
- 滤筒挪到 A 端贴壁 `L3_PUMP_POS (10.12, −1.68, −0.42)`（原来在缸中段，挡住金属人走道）；气泡跟着挪；出水两级台阶挪到泳道那侧（x 10.1，宽 0.70）；金属人从缸底沿泳道一路走到台阶前不再被板挡（实测）。
- 横跳不过去：A 码头边到 B 码头边 5.2 m，纸人实测最大跳 3.73 m 落水弹回 A 码头；`_l3_ledge_dir / _l3_safe_dry` 的 z 范围改成按 `L3_TANK_*` 常量算。卡片机位：`set_home(Vector3(4.0, −0.8, 2.4), 40, 28, …)`。

**5. 推板不再卡死**
- 旧：`my_dock` 按 z>3.1 判、板已在本头就「已经在这头了」推不动；板到 A 码头后木人再也推不走（对纸人是坏消息）。
- 新：`_l3_board_action` = **来回切换**：板在 B → 推一下滑到 A；板在 A → 推一下滑到 B（带纸人就是摆渡）；只有泵还开着时才「水流太急，板被顶住了」。开局板在 **B 那头**（`board_dock "B"`）→ 木人先把它推到 A 码头 → 纸人上板 → 木人再推 → 渡到 B。`_l3_ferry / _l3_ferry_done` 合并进 `_l3_board_action / _l3_board_docked(c, dock, carrying)`；存档 board_dock 只认 A/B（旧 mid 读回 B）。
- 文案同步（阶段 29 的「只说现象」口径）：「泡沫板滑到 A 码头了」「渡过去了——板靠到 B 码头了」；提示层第 4 层 / 观察层改写（「很长的鱼缸」「小小的泡沫板」「缸底滤筒冒泡」）。
- 小坑：纸人从板上走到 B 码头时 0.15 的台沿会卡住直走（capsule 不会自动上台阶）——跳一小下就上去（测试里就是这么走的）。

**验证**：test_l3 **96 → 108 项**（新：鱼缸≥5.0 / 板≤0.6 / 泳道≥0.89 / 窗洞≥1.9、板 A↔B 来回推、纸人从 A 码头走上板不湿、纸人从板跳上 B 码头、金属人穿窗落雨棚、金属人泳道通行）；test_menu **56 → 65 项**（菜单顺序、设置面板条目/开了返回/Esc 先退设置、触屏设置字号、触屏无操作设置）；test_keys / test_glow 坐标与菜单引用同步；全量 m0 78 / l2 64 / l3 108 / glow 52 / touch 56 / menu 65 / gestures 23 / keys 36 / input PASS。字体子集 1032 → **1038** 字（新增「冒」等）。
**截图**：`l3c_0_start`（长鱼缸开局）/ `l3c_1_stairs`（新 z 台阶）/ `l3c_2_tank`（鱼缸全景）/ `l3c_3_window`（宽窗）/ `l3c_4_menu` / `l3c_5_settings` / `l3c_6_tip1` / `l3c_7_tip2` / `l3c_8_tip_l3_4` → 拼图 `s27_iter_sheet.png`（已挂 Notion）。Web + macOS 重出拷桌面（`scripts/release_all.sh`）。

## 2026-12-23 · 阶段 31：标题页（landing）+ 选择关卡解锁进度 · 英文名 Toys Run

**需求**：游戏启动直接掉进第一关，没有 landing page。要一个大标题《玩具人出逃记》（英文名 **Toys Run**）的标题页，点「开始游戏」进第一关；加「选择关卡」，第一次玩只能进第 1 关，打通第 1 关后下次可以直接从第 2 关开始，依此类推。背景方案选定 **A：实时 3D 场景**（不用 AI 生图，画风天然一致、角色就是游戏里那三个模型）。

**做法**
- `src/main.gd`：新增标题页模块（`TITLE_CN = "玩具人出逃记"` / `TITLE_EN = "TOYS RUN"` / `TITLE_LEVELS = [第一关 · 玩具箱, 第二关 · 书桌, 第三关 · 房间]`）。
  - `_build_title()` 建 CanvasLayer（layer=6，压在 HUD / 触屏 / 菜单 / 过关层之上）：全屏 Control（吃掉点击，防误触镜头）+ 轻微压暗 + 上下两条渐变压暗带（`GradientTexture2D` + 两个 TextureRect）→ 大字标题（米白 + 深棕描边 18 + 阴影）、英文副标题、主按钮「开始游戏」（橙色，`_style_title_primary`）、次按钮「选择关卡」、底部提示「按 Enter 或 空格 也可以开始」（触屏不显示）、左下 `Paper · Wood · Metal`；另建「选择关卡」面板（三行关卡按钮 + 「通关上一关才能进下一关」+ 「返回」，未解锁的 `disabled` + 灰样式 + 文案带「（未解锁）」）。
  - `_layout_title()`：全部按视口比例算——标题字号 `clamp(vp.x / 6.6, 34, 130)`（1280 宽约 130 → 6 字 780px；480 竖屏 72），按钮宽 `clamp(vp.x*0.30, 220, 400)`、高 `clamp(vp.y*0.105, 54, 80)`；`_layout_hud()` 末尾会调它，窗口改了自动重排。`set_touch_mode()` 换触屏/键鼠时 `_build_title()` 重建。
  - `_ready()`：`_load_progress()` → `_build_title()` → `goto_level(1)` → **只有非 headless 才 `_show_title()`**（`DisplayServer.get_name() != "headless"`，这样 9 个无头测试里的「_ready 后就在第一关」假设全部不破）。
  - `_show_title()`：藏 HUD 层 / 触屏层 / 过关层 / 菜单层，清 toast、`InputState.reset()`、三只 `active=false`；相机 `set_home(Vector3(-0.1, 1.05, 0.5), 28°, 15.5)` 低机位全景 + `locked = true`；`_process` 开头标题页分支：`cam_rig.yaw_desired = sin(t * 0.30) * 26°` 左右慢摇。`_hide_title()` 反向还原（`_role_bar/_key_hints` 按 `touch_mode` 恢复）。`goto_level()` 进来时若标题页开着自动 `_hide_title()`。
  - 输入：`_input` 标题页直接 return；`_unhandled_input` 标题页只认 Enter/KP_Enter/空格 = 开始/收面板、Esc = 收「选择关卡」；`toggle_pause()` 标题页不响应。
  - 进度：`PROGRESS_PATH = "user://progress.json"`，`_load_progress() / _save_progress() / _mark_cleared(n)`（`n >= unlocked` 且 <3 → `unlocked = n+1` 写盘；通关第 3 关停在 3）；`_check_win()` 里 `won = true` 后立刻 `_mark_cleared(level)`。
  - `_title_start()`（= 进 `unlocked_level`）、`_title_pick_level(n)`（`n > unlocked` 直接拒）、`_open_level_select() / _close_level_select()`。
  - 菜单：加「回到标题」（排在「设置」下面、「退出游戏」仍在最底）：`_menu_go_title()` = 关菜单 → `goto_level(1)` → `_show_title()`。
- `src/camera_rig.gd`：加 `var locked := false`——`_process` 里 Q/E/Tab/Z/X 轮询包进 `if not locked:`，`_unhandled_input` 开头 `if locked: return`（标题页拖拽/触摸/滚轮都不动镜头）。
- 字体子集重跑：1034 字（`scripts/subset_font.py` 扫源码，标题/按钮/关卡名/提示文案的字自动进；ASCII 全含所以 TOYS RUN 没问题）+ `--import`。

**测试**：新 `tests/test_title.gd` **48/48**（headless 不进标题页 / 标题页藏 HUD 与锁镜头 / 标题文案「玩具人出逃记」「TOYS RUN」「开始游戏」「选择关卡」/ 镜头在摇 / Esc 与游戏键无效 / 空格开始进第 1 关且 HUD 回来 / 没通关时 2、3 关灰掉带「未解锁」且点了没反应 / Esc 收面板 / 通关第 1 关 → unlocked=2 且 progress.json 写盘 / 重读进度后「开始游戏」直接进第 2 关、也能回头选第 1 关 / 通关第 2 关 → 3、通关第 3 关停 3 / 菜单有「回到标题」且退出游戏仍在最底 / 回到标题后再开始直接进第 3 关 / 标题文案字形齐全 / 删进度回到 1）。`test_menu` 菜单顺序断言更新为 7 项。全量：m0 78 / l2 64 / l3 108 / glow 52 / touch 56 / menu 65 / gestures 23 / keys 36 / title 48 / input PASS。
**真机点击验证**：`root.push_input` 真鼠标事件点在「开始游戏」上（hover 命中该 Button）→ 标题层消失、进关、HUD 回来。截图 `t1_title_fresh` / `t2_levels_fresh` / `t3_levels_all` / `t4_ingame_after_click` / `t5_title_touch` / `t6_levels_touch` / `t7_title_portrait`（480×860 竖屏）/ `t8_levels_portrait` → 拼图 `s28_title_sheet.png`（挂 Notion）。

## 2026-12-23 · 阶段 32：主标题换字——猫啃波波黑 Bold（逐字手绘化）+ 英文 Baloo 2 ExtraBold

**选字过程**：定了「可爱顽皮萌」的判断标准（圆头笔画 / 粗细跳动 / 字面胖 / 手写歪扭感 / OFL 可商用嵌入）→ 找 6 款 OFL 候选（站酷快乐体、站酷庆科黄油体、得意黑、龙珠体、猫啃麦圆体、猫啃波波黑）→ 用同一张标题页（同一机位同一字号同一描边）逐款渲染 `p_*.png`，再对每款做一个「手绘化」变体 `h_*.png`（逐字旋转/错落/收字距）→ 拼成 `s29_fonts_plain.png` / `s29_fonts_hand.png` / `s29_fonts_latin.png`（Fredoka Bold、Fredoka SemiBold、Baloo 2 ExtraBold）给用户挑。用户选定：**中文 猫啃波波黑 + 英文 Baloo 2 ExtraBold + 要手绘化**。
（候选下载：google/fonts 的 OFL 目录、atelier-anchor/smiley-sans release、maoken-fonts org 的 LongZhuTi / KNMaiyuan / KNBobohei 仓库；原始字体缓存在 `build/fontsrc/`，不进仓库。）

**落地**
- `scripts/subset_title_font.py`：输出 `assets/fonts/Title.ttf`（KNBobohei-Bold → 只留「玩具人出逃记」6 字，2.6 KB）与 `assets/fonts/TitleLatin.ttf`（Baloo2[wght].ttf 用 fontTools `instantiateVariableFont({"wght": 800})` 固定成 ExtraBold 静态实例 → ASCII 子集，21 KB）。`assets/fonts/LICENSES.md` + `licenses/OFL-KNBobohei.txt` / `OFL-Baloo2.txt`（OFL 要求随字体分发授权文本）。
- `src/main.gd`：`_load_font_or(path, fallback)`；`_build_title` 里 `_font_title = Title.ttf`、`_font_title_en = TitleLatin.ttf`；`_title_big` 降级成「模板/兜底」（`visible = false`，仍保存文案 `TITLE_CN` 并参与字号断言）；真正显示的是 `_title_hand` 里 6 个逐字 Label（同色/同描边/同阴影）。
- `_layout_title_hand(vp, fs_big, top)`：每个字用 `_font_title.get_string_size(ch, ..., fs_big)` 量宽，推进 `w * TITLE_OVERLAP(0.93)`，整行居中；`TITLE_ROTS = [-5, 4, -3, 5, -4, 3]`、`TITLE_DYS = [6, -6, 4, -2, 7, -4]` 按 `fs_big/130` 等比缩放（竖屏 72px 时错落也跟着变小）；`pivot_offset = size/2` 绕中心转；描边 = `clamp(fs*0.17,6,22)+2`。`_layout_hud()` → `_layout_title()` 每次重排都会重算（窗口缩放/触屏切换自动适配）。
- 英文副标题 `_title_en` 换 Baloo 2，字号 `clamp(vp.x/25, 18, 52)`（1280 宽 52px）。
- 测试 `test_title` 48 → **55 项**：6 个逐字 Label、`_title_big` 不显示、每字有旋转、`_font_title` 是专用字体且 `has_char("玩")`、`_font_title_en` 是 Baloo 2（has 'T'）、字距收紧（相邻字中心距 < 单字宽）、6 个字都在 Title.ttf 里。全量 m0 78 / l2 64 / l3 108 / glow 52 / touch 56 / menu 65 / gestures 23 / keys 36 / title 55 / input PASS。
- 截图复核：`t1_title_fresh`（1280×720）/ `t7_title_portrait`（480×860）/ 放大 2× 的标题区局部——字形清晰、描边不糊、无裁切、TOYS RUN 居中；拼图 `s28_title_sheet.png` 重出；对比图 `s29_fonts_plain/hand/latin.png` 留在 screenshots。
