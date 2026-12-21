# 玩具人出逃记 Paper·Wood·Metal — 玩具箱房 ± 音效版（Web demo）

🎮 **在线试玩**：<https://ukifubye.github.io/paper-wood-metal/>（GitHub Pages，push 到 main 自动重新部署）

3D 玩具屋微缩景（diorama）+ 单人三只切换解谜（Lost Vikings 范式）。
当前进度：玩具箱一房 —— 三只主角 Tripo GLB + 程序化动效 + 轨道相机（Magic_Machines 手感）+ 全套合成音效/BGM + 美术氛围（木地板/晨光光柱+尘埃/蜡笔画/贴纸/TOYS 标签）。

- 设计稿：`docs/design-v0.2.md` · 开发日志：`docs/devlog.md`
- 引擎：Godot 4.7.2（GDScript，GL Compatibility，可导出 Web）
- 已验证：逻辑测试 第一关 78/78 ✅ + 第二关 64/64 ✅ + 触屏 UI 51/51 ✅ + 菜单/存档/字形/角色栏/提示牌 53/53 ✅ + 触屏手势 23/23 ✅ · 输入链路（含相机相对）✅ · 相机（Q/E 旋转 / 拖动 / 平移 / 滚轮+双指缩放 / C 全局↔跟随 / V 复位）✅ · 音效（11 SFX + BGM）✅ · 美术氛围 ✅ · Web 导出 ✅ · GitHub Pages 上线 ✅

## 运行

```bash
# 桌面打开
godot --path .

# 无头逻辑测试（第一关 78 项 + 第二关 64 项 + 触屏 51 项 + 菜单/存档/角色栏 36 项）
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
| F | 情境互动（第一关：纸人趴下钻门缝 / 箱外拔插销、木人土里长藤；第二关：纸人钻抽屉、取电池、金属人搭线/松手、木人拔插头、木人让盆栽长藤、木人&金属人顺藤下桌）——**E 键让给了相机旋转** |
| 1 · 2 · 3 | 切换角色（未操控的两只原地定格），也可以直接点左上角那三张角色卡 |
| 长按 Q / E | 视角连续旋转（逆时针 / 顺时针 120°/s；Tab 同为顺时针别名；WASD 始终是屏幕方向） |
| 左键拖动 | 横向 = 旋转视角，纵向 = 调俯仰（往下拖更俯视；22°~85°） |
| 点击左上角色卡 | 等同按 1 / 2 / 3 切换控制角色 |
| 右键 / 中键拖动 | 平移镜头（限制在房间范围内） |
| 滚轮 / 触控板双指捏合 / 双指上下滑动 | 拉近 / 拉远（距离 **3~30**，可以拉很近看角色） |
| 触屏（键鼠模式不显示按钮；手机 / 平板自动出现） | 见下面「手机触屏」一节：**右半屏空白处单指划动 = 转镜头**（左右绕圈 / 上下俯仰）、**双指同时划动 = 视角平移**、**双指捏合 = 拉近 / 拉远**（两指远离拉近、靠拢拉远）；左半屏是摇杆区、左上角色块 / 右下互动·跳 / 右上工具键 起手的触摸都不算镜头手势 |
| Z / X | 俯仰 − / +（按住连续 40°/s） |
| C | **切换镜头模式**：全局（绕房间中心）↔ 从后方跟随当前角色（再按回全局） |
| V | 视角复位（回全局 + 目标点/旋转/俯仰/距离全默认） |
| M | 静音 / 恢复（HUD 显示「静音」） |
| H | **提示面板**（右下角「提示」按钮同效）：4 层渐进，按一次多露一层（目标 → 观察 → 天性 → 下一步） |
| F1 | 展开 / 收起键位与视角说明（平时只有一行） |
| Esc | 收起提示面板；没有面板时 = **打开/关闭菜单**（保存游戏 / 载入游戏 / 全屏显示 / 重开本关 / 退出游戏 / 静音） |
| 空格（通关后） | 第一关通关后按空格 → 直接进第二关 |
| R | 重置本房间（含视角复位、机关全部复原） |

### 手机触屏（无键盘）

手机上用浏览器打开 → 开局自动出现触屏 UI（`DisplayServer.is_touchscreen_available()`；桌面键鼠永远不显示；调试可 `godot --path . -- --touch`）。**横屏**游玩，竖屏会盖一层「请把手机横过来」。

| 触屏 | 等价键 | 说明 |
|---|---|---|
| 左上 **Paper / Wood / Metal** 三个方块（折角纸片 / 年轮圆片 / 六角螺母图标） | 1 / 2 / 3 | 点一下切人；当前那块橙色高亮 + 右上角「当前」小标签 |
| 左上（键盘/鼠标）**三张角色卡**：键帽 1/2/3 + 图标 + 中文名 | 1 / 2 / 3 | 当前那张纸色亮底 + 橙边 + 「当前」标签 + 天性一行（滑翔·钻缝…）；另两张压暗；底下小条写「按 1 / 2 / 3 切换角色」 |
| 左下**浮动摇杆**（左半屏任意处按下＝圆心，死区 0.18） | WASD | 松手立刻停；方向是相机相对（转镜头后「上」仍是屏幕上方） |
| **跳**（右下大圆，最下面） | 空格 | 点一下＝跳；**按住不放＝纸人滑翔**；点一下再按住（第二下保持）也＝滑翔 |
| **互动**（跳上面那个圆） | F | 文案固定「互动」；走到能互动的东西旁会**亮起（橙）**，没得做就**灰掉不可点** —— 不写动作名，留给玩家自己发现 |
| 右半屏**空白处单指划动** | 鼠标左键拖动 | 转镜头 / 俯仰（直接由 `camera_rig` 处理 ScreenDrag，不再依赖「触摸模拟鼠标」） |
| **双指同时划动**（两指中点移动） | 右键 / 中键拖动 | 视角平移（跟随镜头模式下不平移） |
| **双指捏合**（两指间距变化） | 滚轮 / 触控板捏合 | 远离 = 拉近、靠拢 = 拉远 |
| 右上 4 个「图标＋文字」小按钮：**相机=全局/跟随** · **回转箭头=复位** · **灯泡=提示** · **三横线=菜单** | C · V · H · Esc | 菜单从上到下：继续游戏 / **保存游戏** / **载入游戏** / 重开本关 / 退出游戏 / 静音 / **全屏显示**（最底一项、字号最大 36，触屏菜单整体字号放大） |
| 通关后**点一下屏幕** | 空格 | 进第二关 |

## 菜单 / 存档 / 全屏

- 入口：触屏右上「菜单」（三横线图标）· 键盘 **Esc**（提示面板开着时 Esc 先收面板）
- **保存游戏 / 载入游戏**：存 `user://save.json`（浏览器里就是这台设备的本机存储，不上传任何服务器）。内容 = 当前关卡 + 该关全部机关状态（插销/藤/门/抽屉/电池/插头/桌藤）+ 三只的位置 + 当前角色。载入 = 先重建本关，再把存档里进度「摆回去」（不播音效、不弹提示）
- **设置 → 全屏显示**：勾选框（菜单最底一项，触屏字号 36 / 键鼠 22）。Web 用 `requestFullscreen/exitFullscreen`，桌面用 `DisplayServer.window_set_mode`
- **进游戏自动全屏（横屏）**：`_web_auto_fullscreen()` 在 `_ready` 注入一段 JS——加载后先立刻试一次 `requestFullscreen()` + `screen.orientation.lock('landscape')`（浏览器一般会拦），并挂上**首次用户手势**（`pointerdown` / `keydown` / `touchend` 各一次）再进全屏。桌面端不受影响
- **退出游戏**：桌面直接退出；Web 会尝试 `window.close()`（浏览器多数只允许脚本关自己开的页），关不掉就提示「可直接关标签页，记得先保存」
- **重开本关 / 静音** 也在菜单里（手机上没 R / M 可按）

## 通关流程（玩具箱）——「一扇门 · 三把锁」

只有**一扇门**（右侧小门），需要三只各出一把钥匙，谁都不能独自出去：

| 锁 | 谁开 | 怎么做 | 试错会告诉玩家什么 |
|---|---|---|---|
| ① 门外的**插销** | 纸人 | 门缝前 F 趴下钻出去 → 绕到门外、门板靠下处有根红线头的小插销 → F 拔掉 | 木人/金属人按 F 只会**撞门**（太厚）；金属人先踩板时门板**只颤一下**（门被门外卡着） |
| ② **压力板** | 金属人 | 站上后角黄色压力板 → 门板翻下成坡（**一松脚门就弹回**） | 纸人/木人站上去板只沉一点（太轻） |
| ③ **藤**（撑住门轴） | 木人 | 门内侧墙角土堆 → F 长藤 → 藤沿门框爬上去、两个藤箍缠住门轴 → 门板落下去**不再弹回** | 金属人离开板：门「啪」地弹回（得让门别弹回） |

最后三只都走出门、站上远处**橙色地毯** → 通关。HUD 不再直接写答案：右下角「提示 H」按钮（4 层渐进：目标 / 观察 / 天性 / 下一步），屏幕上只保留「刚才发生了什么」的短反馈（几秒淡出）。

## 通关流程（第二关：书桌——「电与风」）

三只**站在书桌上方那层搁板上**（＝第一关的舞台，搁板上有上一关的玩具箱），往前一掉就落到桌面——要下到**桌前 5 米外的椅子坐垫**（下一站：厨房）。桌上有一盏插着电的台灯（电线横过桌面，带电危险带）、一台线断了的小风扇、一个抽屉留着缝、右边还有一小盆**盆栽**。

| 锁 | 谁 | 怎么做 | 试错会告诉玩家什么 |
|---|---|---|---|
| ① **抽屉**（里面有电池） | 纸人 | 桌沿抽屉缝前 F 趴下钻进去 → 从里面把抽屉**顶开** → 托盘里躺着一节电池 | 木人/金属人按 F 撞抽屉「太厚了，钻不进这道抽屉缝」 |
| ② **电池 + 断口** | 任何一只取电池 / **金属人**搭线 | 走到桌沿对托盘 F 把电池装进电池盒 → 切金属人站到两个裸线头中间 F「搭上」→ 嗞啦！风扇转、起风（再按 F 松手风停） | 纸人碰断口弹开「纸人一碰电就弹开了」；木人「电过不去」；没电池「凉凉的」 |
| ③ **乘风滑翔** | 纸人 | 走进风扇前那片风 → 跳起长按空格张开滑翔 → 风把纸人托起来往前送 → 飘过桌沿落到椅面 | 木人/金属人站风里「太重了，风托不起来」；没风时纸人跳下滑翔飘不过去（掉下去 → 回桌上） |
| ④ **断电** | 木人 | 跨过带电电线（绝缘，没事）→ 桌角插线板 F 拔掉插头 → 台灯灭、电弧消失、电线变成安全的绳 | 纸人碰插头弹开；金属人碰插头/踩电线**僵住 1.5 秒**「电全跑到金属人身上了」 |
| 目的地 | — | 远处椅面上有**橙红坐垫 + 奶白边框 + 靶心 + 小旗 + 光柱**（和第一关出口那块橙色地毯同一套视觉语言），一眼能认出终点 | — |
| ⑤ **下桌** | 木人（盆栽长藤）→ 木人 & 金属人 | 木人跨到右边盆栽 F → 藤翻过桌沿垂到椅面；木人 & 金属人走到藤边 F 顺藤滑下（金属人必须等断电后、或先让木人断电） | 纸人「这么细的藤，纸人抓不住——她一跳就飘了」；纸人/金属人碰盆栽「土没反应——好像只有木人认得它」 |

三只都在椅子上 → 通关。第一关通关后按**空格**直接进第二关；`R` 重开本关。

## 目录

```
src/main.gd            场景搭建 / 状态机 / 互动 / HUD（纯代码建场景）
src/toy_char.gd        CharacterBody3D 控制器（移动 / 跳跃 / 滑翔 / 程序化动效 / 相机相对输入）
src/touch_hud.gd       手机触屏 UI（左上角色块 + 左下浮动摇杆 + 右下互动/跳 + 右上 4 个图标按钮 + 竖屏遮罩）
src/role_bar.gd        桌面左上角角色栏（键帽 1/2/3 + 图标 + 中文名；当前那张亮底橙边 + 「当前」标签 + 天性；底下提示条；可点击切人）
src/input_state.gd     触屏输入静态出口（move / jump_held），toy_char 与键盘值「或」合并
src/camera_rig.gd      轨道相机（目标点 + yaw + 俯仰 + 距离，阻尼；Q/Tab/拖动/右键/C，同 MM 手感）
src/audio.gd           音频总管（SFX 池 + 滑翔风声循环 + BGM 循环 + M 静音；角色音高 纸1.25/木1.0/金属0.72）
assets/audio/          sfx_*.wav ×13 + bgm_toybox.wav（全部 scripts/gen_audio.py 合成，无外部素材）
scripts/notion_devlog_images.py 把 screenshots/ 的阶段截图挂到 Notion devlog 对应小节（幂等；顶部 MAPPING 表：小节关键字 → 文件+caption）
assets/models/         ch_paper.glb / ch_wood.glb / ch_metal.glb（Tripo，2K 贴图）
assets/fonts/CJK.ttf   嵌入字体子集（Web 必需，否则中文变豆腐块）
tests/test_m0.gd       第一关逻辑测试（78 项）
tests/test_l2.gd       第二关逻辑测试（64 项）
tests/test_touch.gd    手机触屏 UI 逻辑测试（51 项）
tests/test_menu.gd     菜单 / 存档读写 / 全屏 / 提示面板排版 / 汉字字形 / 角色栏 / 提示牌 测试（53 项）
tests/test_gestures.gd 触屏镜头手势 测试（23 项：单指转镜头 / 双指平移 / 双指捏合 / UI 区不误触）
tests/capture_touch.gd 触屏 UI 截图（1000×460 横屏 + 竖屏遮罩）
tests/capture.gd       截图探针（整房）
tests/capture_chars.gd 三只主角近景截图
tests/capture_anim.gd 程序化动效 20 帧序列（做 GIF）
tests/capture_views.gd 四个机位截图（0/90/180/−90）
tests/capture_cam_states.gd 相机状态截图（俯仰低/高、拉近、平移）
tests/test_input.gd 输入冒烟（注入按键 → 位移 + 朝向）
tests/inspect_models.gd GLB 包围盒/材质探查
scripts/subset_font.py 重新生成中文字体子集（Noto Sans SC，SIL OFL）
scripts/gen_audio.py   合成全部音效 + BGM（numpy，固定种子可复现；改完再 --import）
scripts/gen_textures.py 程序化贴图（瓦楞纸/木地板/蜡笔画/星星贴纸/柔光点/光柱/TOYS 标签/胶带，PIL+numpy）
assets/tex/            上述 8 张贴图（全程序生成，无外部素材）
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
- **镜头模式**（C 切换）：`MODE_GLOBAL` 绕房间中心；`MODE_FOLLOW` 目标点每帧贴 `chars[active_kind]` + 0.75 高，俯仰 26°、距离 5.0（进跟随时记住全局机位，回全局还原）。main 每帧把 `cam_rig.follow = chars[active_kind]` 喂给它。
- **双指手势（触控板）**：`MagnifyGesture`（捏合）→ `zoom(1/factor)`；`PanGesture`（双指上下滑）→ `zoom_by_pan(delta.y)`，系数 **0.5**（0.05 太弱，实测几乎没反应）。
- **触屏手势（手机）**：`camera_rig._handle_screen_touch/_handle_screen_drag` 直接处理 `ScreenTouch` / `ScreenDrag`：单指 → `rotate_drag`；双指中点 → `pan_drag`；双指间距 → `zoom(1/factor)`。`ui_block`（由 main 注入 = `TouchHud.ui_owns`）判定落点是否在 UI 控件上，在 UI 上起手的手指记入 `_blocked_touches` 不参与手势；触屏手势期间 `camera_rig` 忽略模拟鼠标事件（避免和「触摸→鼠标左键」重复转镜头）。
- **箱盖半透明（alpha 0.32）+ 箱内 OmniLight**：保证俯视可读性。
- **Compatibility 渲染器不要开 glow**：实测 glow 会把整屏提亮成一片白（46% 像素 >0.99）；氛围靠主光/补光/tonemap_exposure+adjustment 调。
- **美术氛围节点**（main.gd `_build_atmosphere`）：`BeamA/BeamB/BeamPool`（加色光柱+地面光斑）、`Dust`（CPUParticles3D）、`CrayonSheet`、`Sticker*`、`ToysLabel`、`Tape*`、积木/纸团/皮球、地毯条纹——全是纯视觉（不碰撞）。
- **screenshots/ 与 build/ 放了 .gdignore**：防止截图被当资源打进 `.pck`。
- 改了任何显示中文的文案后，重跑 `python3 scripts/subset_font.py /tmp/mm_font/NotoSansSC-Regular.ttf` 再 `godot --headless --path . --import`。
- 谜题元素全部是确定性状态机；不用刚体物理算谜题。