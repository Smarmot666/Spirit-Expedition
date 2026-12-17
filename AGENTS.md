# 幻灵远征 · Codex 协作约定

先读 [设计档案](docs/design-archive.md)、[工程状态](docs/current.md) 和 [Harness 手册](docs/harness.md)。涉及路线时核对 [Q136～144](docs/decisions-136-144.md)，验收按 [测试清单](docs/testing.md) 执行。

- 开始时检查 `git status -sb`、当前分支和远端基线。保护已有修改，避免用重置、清理或覆盖目录来处理分歧。
- 一次处理一个可验证的目标。写清玩家会看到的变化、需要保持的行为和验证办法。代码标识符用英文，工程说明和注释用中文。
- 改规则先加失败用例，再改实现并回归。当前最小检查为 `godot --headless -s game/tests/chain_review_test.gd`。改示例或展示时另跑导出比对和浏览器测试。
- 结算结果来自战斗事件。回顾模块只读，演出不决定伤害。不要手改 review/samples.js 来通过测试。
- 视觉修改附同场景前后对照，记录视口和操作步骤。资产注明来源、授权和成本。购买、删除原稿、认定最终美术版本前由项目负责人确认。
- 先在云端开发、测试并提供试玩预览与备份。等用户明确验收通过后再提交、推送 GitHub 和发起 PR，留给负责人合并。
- 重建的五日原型位于 expedition，使用 godot --headless --path expedition -s test.gd 回归。先核实文件是否存在，再使用旧工程命令。未执行的检查不得写成通过。
- 每轮收尾同步 [工程状态](docs/current.md) 的已完成、已验证和待办；把可重复的验证写进 [测试清单](docs/testing.md)，视觉改动链接同场景对照，素材更新同步 [美术索引](art/README.md)。不要等几个版本之后补记。
