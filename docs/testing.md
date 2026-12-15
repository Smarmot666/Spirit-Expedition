# 幻灵远征 · 回归测试

## 五日原型

在仓库根目录使用 Godot 4.7.2。首次运行需要先导入字体。

~~~sh
godot --headless --path expedition --import
godot --headless --path expedition -s test.gd
~~~

种子 42 的预期输出为前四天 reward、第五天 win，且无脚本错误。该测试直接调用游戏逻辑，未验证按钮、画面、平衡性或其他种子。

## 连锁回顾 · 独立验证

从[工程手册](harness.md)进入。在仓库根目录运行，以下命令适用于 PowerShell 和 Bash。当前验证环境为 Linux、Godot 4.7.2、Python 3.12 和 Chromium。Windows 11 上请将 Godot 控制台程序加入 PATH 或将命令中的 godot 替换为其可执行文件路径。以下步骤无需打开 Godot 编辑器。

## 1. 验证事件归组

~~~sh
godot --headless -s game/tests/chain_review_test.gd
~~~

退出码为 0 且出现 `FAILURES=0` 才算通过。检查[用例](../game/tests/chain_review_test.gd)中的两个反应组。第一组总计 130 + 33 + 8 = 171，第二组为 5。普通攻击、其他施法者的孤立电弧和下一帧电弧都不应混入。另检查空输入、输入保持原样、三种反应和部分示例边界。

事件应按发生顺序传入。collect 读取已扣除的 damage，不能从剩余 hp 反推扣血。电弧按 tick、from、via 匹配最近的主反应。相同键重复出现、乱序和重复目标需要在接入真实日志前补专门用例。

## 2. 核对静态样本

先导出到临时目录。下列命令调用 Git 比较内容，忽略 Windows 回车差异，不会覆盖仓库样本。

~~~sh
python -c "import tempfile, pathlib, subprocess; d=tempfile.TemporaryDirectory(); p=str(pathlib.Path(d.name)/'samples.js'); subprocess.run(['godot','--headless','-s','game/tests/chain_review_export.gd','--',p],check=True); subprocess.run(['git','diff','--no-index','--ignore-cr-at-eol','review/samples.js',p],check=True)"
~~~

无差异且退出码为 0 即通过。出现差异先对照下表检查规则和取整。仅当有意调整规则时才用 `godot --headless -s game/tests/chain_review_export.gd -- review/samples.js` 更新样本，同步审查期望值和浏览器断言。

## 3. 检查浏览器

在已激活的 Python 虚拟环境中首次安装依赖。已有可用的系统 chromium 时可跳过第二行。

~~~sh
python -m pip install playwright
python -m playwright install chromium
~~~

终端一启动服务，完成后按 Ctrl+C 停止。

~~~sh
python -m http.server 3128 --bind 127.0.0.1 --directory review
~~~

终端二使用相同 Python 环境执行。端口占用时同步修改两个命令的端口。

~~~sh
python tools/check_review.py http://127.0.0.1:3128/
~~~

预期输出 `12 combinations, playback, mobile width and links OK`。脚本依次检查下表总分、最后一组播放后显示 139、375 像素宽度无横向溢出、跳转页包含 Q144，以及无页面脚本异常。播放过程是否清晰需要人工观察。

| 普攻后主目标生命 | 无祝福 | 仅回响 | 仅共振 | 两者都有 |
| --- | ---: | ---: | ---: | ---: |
| 500 | 98 | 163 | 164 | 229 |
| 85 | 98 | 118 | 164 | 184 |
| 40 | 73 | 73 | 139 | 139 |

手动打开 http://127.0.0.1:3128/ ，核对 85 点生命时回响仅增加 20，40 点时增加 0。共振始终多命中两个生命充足的目标，增加 66。此收益拆分仅适用于预设样本。

## 故障定位和覆盖边界

- 单测失败先看 FAIL 行和首个脚本错误。样本不一致先核对 Godot 版本、导出内容和规则差异。
- 样本一致但页面分数错误时，检查服务目录、样本键和按钮状态。页面正常但脚本无法启动时，检查当前 Python 环境及浏览器安装。
- 上述测试只覆盖独立模块。完整游戏恢复后另测固定种子下的胜负、剩余生命和事件序列，分别比较普通、跳过演出和两倍速。记录种子、输入、提交号和首个差异帧。

## V4 · 表现和运行素材验收

在仓库根目录使用 Godot 4.7.2。先 `godot --headless --path expedition --import`，再按下表执行 `godot --headless --path expedition -s <脚本>`。每项退出码应为 0，相关失败计数为 0。

| 脚本 | 通过条件 |
| --- | --- |
| `tests/evolution_battle_test.gd` | 首击 30→43，反击 11；免费进化 |
| `tests/contract_trace.gd` | 两次训练后 6 金；自然结束、Esc、点击关闭、直接开战均不改变首战 |
| `tests/presentation_trace.gd` | 1×／3× 在 30fps 抓得到出击、受击和结算；表现读取既有伤害 |
| `tests/runtime_art_contract.gd` | 实际主场景读到 5 张运行素材，4 张精灵边缘保持透明 |
| `tests/variant_trace.gd` | 五日通过；跳过和倍速不改结算；67 条 `TRACE ` 与 [v2 固定基准](../expedition/tests/seed42-v2.trace)一致 |

用 Linux shell 对照基线（不改样本）：

~~~sh
trace_dir=$(mktemp -d)
godot --headless --path expedition -s tests/variant_trace.gd > "$trace_dir/run.log"
grep -F 'VARIANT_FAILURES=0 TRACE_STEPS=67' "$trace_dir/run.log"
grep '^TRACE ' "$trace_dir/run.log" > "$trace_dir/trace"
diff -u expedition/tests/seed42-v2.trace "$trace_dir/trace"
(cd expedition/runtime_art && sha256sum -c SHA256SUMS)
~~~

视觉录制用真实带显示的 Godot，不加 `--headless`。在固定种子 42 按两次训练、免费进化、捕捉赤羽隼、进入首战；对照两档视口的同场景画面，检查血条、按钮、首击、3× 末击和胜利横幅。可用下方命令录制同一操作；输出到仓库外目录，不提交临时录像。

~~~sh
godot --path expedition --resolution 1280x720 --write-movie /tmp/spirit-v4.avi --fixed-fps 30 -s tests/record_variants.gd -- B
~~~

960×540 的可读性以实际 viewport 截图为证据；Movie Maker 可能统一输出 1280×720。夜魇王单独摆位截图不表示录制过整局五日通关。证据及 Web/Windows 的实测边界见 [工程状态](current.md)。
