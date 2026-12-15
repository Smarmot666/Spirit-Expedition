# 幻灵远征

[美术资源与设计稿预览](art/README.md) · [六只基础幻灵造型记录](docs/pet-reference-01.md)

**[项目设计与决策档案](docs/design-archive.md)** · [工程状态](docs/current.md) · [Q136～144](docs/decisions-136-144.md)

## 暮光山谷 · 重建原型

V4 是重建的五日二维试玩版，包含进化、出击和受击反馈，以及 V4 遗迹与部分角色美术。剩余角色和原版资产仍待处理，详见[工程状态](docs/current.md)。

旧版留档（非 V4）：Windows 11 安装 Python 3 后，可下载并解压 [旧离线试玩包](builds/Expedition-Win.zip)，双击 Play.cmd。如浏览器未自动打开，请访问 http://127.0.0.1:53129/ 。退出时关闭命令行窗口。

开发请用 Godot 4.7.2 导入 [expedition/project.godot](expedition/project.godot) 并按 F5。详见[工程说明](expedition/README.md)。

## 连锁结算独立验证

[Harness 工程手册](docs/harness.md) · [Codex 协作约定](AGENTS.md) · [回归测试](docs/testing.md)

以下说明适用于独立连锁结算模块，原版游戏及美术资产尚待恢复。解压后打开 review/index.html，或在根目录运行 `python -m http.server 3000 --bind 127.0.0.1 --directory review` 并访问 http://localhost:3000/ 。

### 示例与边界

使用上一版的示例规则。霆光貂已进化且搭档在场，攻击系数 1.5 × 1.55。主目标处于潮湿状态，示例剩余生命指普攻后、导电前的数值。基础导电为 round(28 × 1.5 × 1.55) = 65，共振可触及两只额外远处敌人。每个副目标承受 round(14 × 1.5 × 1.55) = 33。普攻不重复计入。

实际接入时对每个逻辑帧完整事件调用 chain_review.gd 的 collect，按施法者、帧和主目标归组，读取实际扣血。旧日志无法独立证明未选祝福时的反事实伤害，因此 echo_gain 和 link_gain 只出现在预设示例。页面读取 Godot 导出的十二组静态数据，未连接正式战斗。

### 连锁模块复测

从[回归测试清单](docs/testing.md)开始，依次运行 Godot 单测、临时导出比对和浏览器检查。
