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
