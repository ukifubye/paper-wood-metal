#!/usr/bin/env python3
"""把 screenshots/ 里的阶段截图挂到 Notion devlog 子页对应小节的末尾（幂等）。

    python3 scripts/notion_devlog_images.py            # 按下面 MAPPING 补图（已存在的跳过）
    python3 scripts/notion_devlog_images.py --check    # 只报告每节挂了哪些图

依赖 ~/.hermes/tools/notion_api.py（含 upload_file / image_block）。
新增一个阶段时：把截图放进 screenshots/，在 MAPPING 里加一行（小节标题关键字 → [(文件, 说明)]），
再跑一次本脚本即可。截图说明会作为 Notion image 块的 caption。
"""
import json
import os
import sys
import urllib.request

sys.path.insert(0, os.path.expanduser("~/.hermes/tools"))
import notion_api as n  # noqa: E402

PAGE_ID = "43a802bb-94f3-8106-936c-e87fe33313a6"
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHOTS = os.path.join(ROOT, "screenshots")

# 小节标题（heading_2 文本里的关键字） → [(截图文件名, caption)]
MAPPING = [
    ("阶段 4：", [
        ("anim_walk_sheet.png", "阶段 4 · 三只的程序化动效（高个走路片段 20 帧）"),
    ]),
    ("阶段 5b：", [
        ("cam_states_sheet.png", "阶段 5b · 相机：俯仰 / 平移 / 缩放 / 旋转 机位状态"),
    ]),
    ("阶段 6：", [
        ("pages_live.png", "阶段 6 · GitHub Pages 上线后的第一版页面"),
    ]),
    ("阶段 7：", [
        ("art_before_after.png", "阶段 7 · 美术氛围：上＝旧版（Pages 线上），下＝新氛围"),
    ]),
    ("阶段 8：", [
        ("cam2_sheet.png", "阶段 8 · 跟随镜头 / 切角色跟随 / 全局镜头拉到最近"),
    ]),
    ("阶段 9：", [
        ("crawl_sheet.png", "阶段 9 · 纸人趴下钻门缝（7 帧：趴下 → 匍匐 → 出来 → 站起）"),
    ]),
    ("阶段 10：", [
        ("r1_sheet.png", "阶段 10 · 第一关「一扇门 · 三把锁」的 7 个状态"),
    ]),
    ("阶段 12：", [
        ("l2_5a_ropeslide.png", "阶段 12 · 吊着电线滑向座位（阶段 13 起已改为盆栽的藤）"),
    ]),
    ("阶段 32：", [
        ("s28_title_sheet.png", "阶段 32 · 标题页换字：猫啃波波黑 Bold 逐字手绘化 + 英文 Baloo 2 ExtraBold"),
        ("s29_fonts_plain.png", "阶段 32 · 选字对比（同机位同字号）：当前 Noto / 站酷快乐体 / 站酷庆科黄油体 / 得意黑 / 龙珠体 / 猫啃麦圆体 / 猫啃波波黑"),
        ("s29_fonts_hand.png", "阶段 32 · 手绘化变体对比（逐字旋转 + 错落 + 收字距）"),
        ("s29_fonts_latin.png", "阶段 32 · 英文副标题备选：Noto / Fredoka Bold / Fredoka SemiBold / Baloo 2 ExtraBold"),
    ]),
    ("阶段 31：", [
        ("s28_title_sheet.png", "阶段 31 · 标题页 landing（玩具人出逃记 / TOYS RUN）+ 选择关卡解锁 + 触屏/竖屏"),
    ]),
    ("阶段 30：", [
        ("s27_iter_sheet.png", "阶段 30 · 试玩反馈迭代：长鱼缸 / 小板 / 宽窗 + 菜单→设置 + 提示一条一条看"),
    ]),
    ("阶段 26：", [
        ("s26_l3fix_sheet.png", "阶段 26 · 第三关上柜台面重做：开局 / 积木推到柜前 → 绘本摞 → 矮脚凳 → 柜台面 / 宽景 / 缸底两级台阶 / 散落的积木"),
    ]),
    ("阶段 25：", [
        ("s25_p1_sheet.png", "阶段 25 · 删掉右下角「提示 H」按钮（左：画面右下已空，提示只在左下键位行 [H] 里）· 右：按 H 仍能打开 4 层提示面板"),
    ]),
    ("阶段 24：", [
        ("s24_p1_sheet.png", "阶段 24 · 键位行加「Q/E 转视角」（左上）· 第三关夜景提亮前（右上）· 提亮后（左下）· 提亮后窗台近景（右下）"),
    ]),
    ("阶段 23：", [
        ("s23_glow_sheet.png", "阶段 23 · 靠近可互动物提示：八格＝第一关开局（无描边对照）/ 门板轮廓 / 第二关盆栽 / 抽屉 / 第三关滤筒 / 泡沫板 / 房门 / 触屏互动按钮发光"),
    ]),
    ("阶段 22：", [
        ("s22_l3_sheet.png", "阶段 22 · 第三关「屋里 · 鱼缸与窗」六格：夜里开局 / 木人浮水 / 金属人缸底 / 被磁吸纱窗吸住 / 推开窗 / 雨棚目的地"),
    ]),
    ("阶段 21：", [
        ("iter21_portrait.png", "阶段 21 · 420×880 竖屏：旋转图标 + 放大的「请把手机横过来」（字号按画布宽 8.5%）"),
    ]),
    ("阶段 20：", [
        ("s20_iter_sheet.png", "阶段 20 · 菜单「全屏显示」改成自绘大开关（触屏 字号36 / 轨道 96×52 / 滑块 Ø42，开着时带对勾）"),
    ]),
    ("阶段 19：", [
        ("s19_iter_sheet.png", "阶段 19 · 左下键帽条（空格=宽键帽+␣）+ 紫色角色标记（光环+锥）· 操作设置面板 · 去掉挂锁的插销 · 触屏「跳/滑翔」按钮"),
    ]),
    ("阶段 18：", [
        ("s18_iter_sheet.png", "阶段 18 · 玻璃箱 + 塑料门 + 大插销（左上/右上/左中）；触屏菜单全屏显示字号 36（右中）；触屏提示牌（左下）；键鼠提示牌（右下）"),
    ]),
    ("阶段 17：", [
        ("s17_role_sheet.png", "阶段 17 · 左上角色栏：三张卡（键帽 1/2/3 + 图标 + 中文名），当前那张亮底橙边 + 「当前」标签 + 天性；右下为触屏角色块的「当前」标签"),
    ]),
    ("阶段 16：", [
        ("s16_iter_sheet.png", "阶段 16 · 右上按钮加图标（相机/回转箭头/灯泡/三横线）· 菜单（保存/载入/全屏显示/重开/退出/静音）· 提示面板四层全展开不溢出（右上角特写为图标放大）"),
    ]),
    ("阶段 15 补记：", [
        ("s15b_touch_sheet.png", "阶段 15 补记 · 互动按钮文案固定「互动」：开局灰 → 走到能互动的东西旁亮（橙），不写动作名"),
    ]),
    ("阶段 15：", [
        ("s15_touch_sheet.png", "阶段 15 · 手机触屏 UI（844×390 手机横屏）：左上 Paper/Wood/Metal 角色块 · 右下 互动/跳 两个圆 · 右上 镜头/复位/提示/☰ · 摇杆按住拖动（右下）"),
        ("touch_4_portrait.png", "阶段 15 · 竖屏时的「请把手机横过来」遮罩"),
    ]),
    ("阶段 14：", [
        ("s14_chair_marker.png", "阶段 14 · 第二关目的地标识：上＝从书桌远看（橙坐垫/靶心/小旗/光柱），下＝椅子近景"),
    ]),
    ("阶段 13：", [
        ("l2_sheet.png", "阶段 13 · 第一关＝书桌上方搁板 / 木人顺藤滑下 / 落到椅上 / 纸人乘风滑翔"),
    ]),
]


def block_text(b):
    t = b.get(b.get("type"), {})
    rt = t.get("rich_text") or t.get("text") or []
    return "".join(x.get("plain_text", "") for x in rt)


def is_heading(b):
    return str(b.get("type", "")).startswith("heading")


def section_anchor(children, key):
    """返回 (该小节标题块 id, 该小节最后一个块 id)。找不到返回 (None, None)。"""
    for i, b in enumerate(children):
        if b.get("type") == "heading_2" and key in block_text(b):
            j = i + 1
            while j < len(children) and not is_heading(children[j]):
                j += 1
            # 锚点 = 下一个标题之前最后一个块
            return b["id"], children[j - 1]["id"]
    return None, None


def main():
    check_only = "--check" in sys.argv
    children = n._children(PAGE_ID)
    print("devlog blocks:", len(children))
    report = []
    for key, items in MAPPING:
        hid, anchor = section_anchor(children, key)
        if hid is None:
            print("!! 找不到小节:", key)
            continue
        # 幂等：该小节里已经有 image 就跳过
        i0 = [k for k, b in enumerate(children) if b["id"] == hid][0]
        j = i0 + 1
        have = []
        while j < len(children) and not is_heading(children[j]):
            if children[j].get("type") == "image":
                have.append(block_text({"type": "image", "image": children[j]["image"]}))
            j += 1
        if have:
            report.append((key, "已有 %d 张" % len(have)))
            continue
        if check_only:
            report.append((key, "缺图 %d 张" % len(items)))
            continue
        cur_anchor = anchor
        for fname, caption in items:
            path = os.path.join(SHOTS, fname)
            if not os.path.exists(path):
                print("!! 缺文件:", path)
                continue
            up = n.upload_file(path, "image/png")
            if "__error__" in up:
                print("!! 上传失败", fname, up)
                break
            blk = n.image_block(up["id"], caption)
            r = n.request("/blocks/%s/children" % PAGE_ID, "PATCH",
                          {"after": cur_anchor, "children": [blk]})
            if "__error__" in r:
                print("!! 插入失败", fname, str(r)[:300])
                break
            children = n._children(PAGE_ID)
            # 新块 = cur_anchor 之后紧挨着的那个
            idx = [k for k, b in enumerate(children) if b["id"] == cur_anchor][0]
            cur_anchor = children[idx + 1]["id"]
            print("  + %s  (%s)" % (fname, caption))
        report.append((key, "插入 %d 张" % len(items)))

    print("---- 结果 ----")
    for k, v in report:
        print("%-14s %s" % (k, v))

    if not check_only:
        # 回读验证
        kids = n._children(PAGE_ID)
        imgs = [b for b in kids if b.get("type") == "image"]
        ok = 0
        for b in imgs:
            im = b["image"]
            if im.get("type") == "file" and (im.get("file") or {}).get("url"):
                ok += 1
        print("image 块 %d 个，其中可访问(file+url) %d 个；总块数 %d" % (len(imgs), ok, len(kids)))


if __name__ == "__main__":
    main()
