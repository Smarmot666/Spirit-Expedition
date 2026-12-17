# 幻灵远征 · 美术资源

[造型记录与作者反馈](../docs/pet-reference-01.md) · [设计档案](../docs/design-archive.md)

本批概念稿在设计讨论中使用 AI 辅助生成。六只基础幻灵以作者提供的截图为参考，原始截图文件尚未归档。以下图片用于评审，尚未作为游戏素材导入。

## 幻灵进化 · 第二稿（候选）

Q153 强调可爱的基础形态与凶猛的二阶形态之间的反差。每组左侧为基础形态重绘，右侧为二阶候选。分支与稀有第三阶段暂未绘制。

![六组基础形态与二阶对照](concepts/creatures/evolution-02.png)

## 棋盘 · 斜俯视试验（候选）

Q155 用六只二阶幻灵检查站位、体型和遮挡。阵容数量与格数仅供构图参考。

![遗迹战场与二阶幻灵](concepts/arenas/arena-02.png)

## 历史版本

[幻灵进化第一稿](concepts/creatures/evolution-01.png) 保留用于对照。作者认为进化前后差异不足。

## 归档方式

- 幻灵概念稿放入 concepts/creatures，场景概念稿放入 concepts/arenas。沿用主题名与两位版本号，保留旧稿。
- 每次新增图片同步更新索引，记录来源、用途、授权信息和验收意见。定稿前核对商用与再分发许可。
- 美术原稿保留在仓库根目录 art 下。将来接入游戏时，仅将运行所需的导出文件放入 expedition/assets，避免概念稿进入游戏包。
- 在仓库根目录运行 `sha256sum -c art/SHA256SUMS` 核对图片完整性。

## V4 · 已接入的试玩美术（非商业定稿）

| 资源 | 运行位置 | 来源 |
| --- | --- | --- |
| 月纹遗迹空场 | [arena-ruins.png](../expedition/runtime_art/arena-ruins.png) | 参照 arena-02 的镜头和构图，AI 辅助另生成；运行图同时保留原始 PNG |
| 影兽、夜魇王、赤羽隼、泡泡鲸 | [runtime_art](../expedition/runtime_art/) | [AI 辅助生成的透明源图集](concepts/creatures/v4-runtime-atlas-source.png)，分成独立透明贴图 |
| 烛尾兽与烬冠龙 | [art_preview](../expedition/art_preview/) | 从现有第二版候选图按角色取样；沿用初版切片资产，不是原工程资源恢复 |

本批未购买外部付费素材，生成平台配额未按资产单独核算。请保留来源记录，商用与再分发条件待发布前核查。其他幻灵或进化形态仍有几何占位，本轮不视为图鉴验收。校验见 [SHA256SUMS](../expedition/runtime_art/SHA256SUMS)，实机证据及未验事项见[工程状态](../docs/current.md)。

## V6 幻灵形态试用稿

本轮用 OpenAI 图像生成创建透明图集，裁切缩放后存于 expedition/runtime_art。无第三方采购，采购费 0，生成服务成本未单独统计。使用范围按生成服务条款，供项目试用，发布前复核授权与造型。原有烛尾兽、烬冠龙、泡泡鲸、赤羽隼、敌人及棋盘沿用 V5。文件哈希见同目录 SHA256SUMS。

| 基础形态 | 进化形态 |
|---|---|
| 霆光貂 marten.png | 雷冕兽 tiger.png |
| 霜角鹿 deer.png | 冰川灵 stag.png |
| 苔岩龟 turtle.png | 森岳灵 mountain.png |
| 泡泡鲸 bubble-whale.png | 月海鲸 moon.png |
| 赤羽隼 crimson-falcon.png | 焚天凰 phoenix.png |

[基础队伍](../docs/evidence/v6/roster0.png) · [进化队伍](../docs/evidence/v6/roster2.png) · [悬浮检查](../docs/evidence/v6/roster3.png)

## V7 烛尾兽三维试作

以项目既有烛尾兽基础形态为造型参考。模型、材质、程序动作和灯光在 [candle.gd](../expedition/candle.gd) 内生成，本轮未引入外购模型、贴图或动作库，采购费 0。原参考图的授权状态沿用 V6，发布前仍须审查。本次为关节父子节点驱动的独立网格，尚未制作蒙皮骨骼和可交换的 GLB 文件。

[近景](../docs/evidence/v7/close.png) · [正面](../docs/evidence/v7/angle.png) · [进攻](../docs/evidence/v7/strike.png) · [受击](../docs/evidence/v7/hurt.png)

## V8 月泉战场

[场景原图](../expedition/runtime_art/moonwell.png) 本轮以 OpenAI 图像生成创作，未采购第三方素材，采购费 0，生成服务成本未单列。按生成服务条款供项目试用，发布前复核。原图与旧棋盘均保留，校验值见 runtime_art/SHA256SUMS。三维台面、灯光和远景着色器由本项目在 Godot 中实现。台面六边形为纹理，远山、花树与灯台为背景画。基础烛尾兽为实时模型，其余仍用 V6 素材。

[暮光](../docs/evidence/v8/day2.png) · [绯月](../docs/evidence/v8/fire.png) · [四人站位检查](../docs/evidence/v8/boss-fight.png)

V9 沿用项目已有 arena-02 概念对应的 runtime_art/arena-ruins.png、art_preview/base.png 及现有幻灵素材，沿用原授权范围，新增成本为零。仅在运行时恢复原图封闭区域的透明度。

V10 独立方向样版复用 V9 遗迹、影兽和烛尾兽运行时贴图，新增前景花枝和粒子均为程序绘制，沿用项目素材授权，新增素材成本为零。

V11 在 V10 基础上复用项目 runtime_art 中的 bubble-whale.png 与 marten.png，沿用原授权，程序动作无新增采购成本。

V12 复用 V11 原项目精灵与棋盘，冲撞胸腹和四肢为程序绘制，头尾取自烛尾兽像素原稿。无新增采购成本，原素材沿用原授权。

V13 的 arena-moss.png 由项目原图 arena-ruins.png 通过图像生成编辑去除六角线，原稿保留。沿用原素材授权范围，无新增外采。眼皮和待机变化由程序生成。

V14 使用 sample13/melee.js 和 candle.png 生成 6×6 冲撞图集，文件为 PNG 数据 charge.bytes。原图及关节绘制沿用项目素材，无新增外采。

V15 复用现有苔石战场、角色贴图和 V14 冲撞图集，无新增外采。近战短动作、远程轨迹、倒地和状态提示在 Godot 主场景内绘制。

## V16 分层像素动作

使用项目已有的 sample13/candle.png、expedition/art_preview/evolved.png 与 expedition/runtime_art 内的宠物、进化和敌方 PNG。沿用原素材授权范围，无新增外部美术或采购费用。使用 Node 和 @napi-rs/canvas 执行 `node tools/bake_motion.cjs`，按物种标记关节、足部、翼、尾和眼部，输出 expedition/runtime_art/motion-{0..13}.bytes（按形态独立存储，PNG 内容与原图集逐字节一致）。更新 SHA256SUMS 后运行 motion_test.gd。每形态 8×6 格，每格 256×192，移动和跑步各 10 帧，攻击和死亡各 14 帧，攻击索引 7 对齐命中。预览见 [图鉴](../docs/evidence/v16/103.png)。属程序分层动画初版，尚待验收。
