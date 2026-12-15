# 幻灵远征 · 连锁结算独立验证

[Q136～144 决策](docs/decisions-136-144.md) · [工程状态与恢复说明](docs/current.md)

本目录只包含本轮续记和独立模块，原版游戏及美术资产尚待恢复。解压后打开 review/index.html，或在根目录运行 `python -m http.server 3000 --directory review` 并访问 http://localhost:3000/ 。

## 示例与边界

使用上一版的示例规则。霆光貂已进化且搭档在场，攻击系数 1.5 × 1.55。主目标处于潮湿状态，示例剩余生命指普攻后、导电前的数值。基础导电为 round(28 × 1.5 × 1.55) = 65，共振可触及两只额外远处敌人。每个副目标承受 round(14 × 1.5 × 1.55) = 33。普攻不重复计入。

实际接入时对每个逻辑帧完整事件调用 chain_review.gd 的 collect，按施法者、帧和主目标归组，读取实际扣血。旧日志无法独立证明未选祝福时的反事实伤害，因此 echo_gain 和 link_gain 只出现在预设示例。页面读取 Godot 导出的十二组静态数据，未连接正式战斗。

## 复测

使用 Godot 4.7.2，在仓库根目录执行。最后一项需要 Playwright、Chromium 和已启动的本地服务。

~~~sh
godot --headless -s game/tests/chain_review_test.gd
godot --headless -s game/tests/chain_review_export.gd -- review/samples.js
python tools/check_review.py
~~~
