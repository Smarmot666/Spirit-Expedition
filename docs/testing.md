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

## 进化与技能 · Q156～Q166 待实现验收

依据[进化与技能设计](evolution-skills.md)。以下均为新规则的测试规格，尚未接入 Godot。先给失败断言，再实现。对照模式保留 V4 原有种子 42、67 条轨迹和独立回顾测试；新规则单独建立预期，不能改写旧快照消除差异。

| ID | 准备与动作 | 应观察到的结果 |
| --- | --- | --- |
| ES01 | 固定坚韧烛尾兽与赤羽隼，首日训练两次，免费进化，捕捉一次，再交换先手分别打首轮 | 余 3 金。先点燃实扣 41、15、15，首敌倒下；反序首敌余 15，可反击 |
| ES02 | 同种子到 2 级，关闭重开、暂缓至进化后再选；分别造 0、1、2、4 项候选 | 无重复、展示 0、1、2、3 项，空池不阻塞；重开不重抽。相同战斗输入下，开关面板不改变遭遇和祝福序列 |
| ES03 | 装入同源两级、错误槽位、已离开分支的技能；尝试战中换技 | 拒绝且原配置不变。初始槽位 1/1/0/1，常规二阶 1/2/1/1。失效项用合法默认技补齐 |
| ES04 | 二阶两主动可用，固定高血量敌人。另将追焰放首槽，敌人未点燃 | 前四次为主动一、主动二、终极、普攻，行动后能量 1、2、0、1。追焰不满足时用下一槽，未用技能无冷却 |
| ES05 | 对 30、10 血的点燃敌人分别用普通段 15、引爆 32，重复读取战报；前四天累计两次有效引爆并获胜 | 额外实扣分别为 15、0。战报重播不加次数。引火只入库一次，原祝福仍可三选一，当前配置不被改写 |
| ES06 | 3 级无条件时暂缓，后获坚壁或捕捉苔岩龟；切换性格后确认守护分支 | 常规线一直可选，守护线满足任一条件即亮起，性格不影响资格，未确认不扣资源 |
| ES07 | 第 3 天预览改选，分别取消、移除资格、重复点击、正常提交。独立夹具用道具退化再回原形态 | 失败零消耗，成功全队仅扣一次机会。等级、共享技、领悟进度保留，专属技隔离并可恢复，龙魂不叠加。道具不可透支 |
| ES08 | 固定祭坛、赤羽隼、熔芯，依次验证缺一项、满足全部、首次进化后重启、下一局再进 | 剪影与提示逐步出现，确认才耗熔芯。重启后图鉴与线索保留，新局无旧物品、战绩或技能授权，须重达条件 |
| ES09 | 首次播放中断后补看，再次进化跳过；对战分别用 1×、3×、跳过和回顾 | 同一规则同输入的结果与奖励一致，无重复进化。首次完整观看后可跳过。960×540、1280×720 对照检查轮廓、姓名、血条与选中格遮挡 |
| ES10 | 第 5 天才达领悟门槛，分别胜利、失败；模拟持久化失败并重试 | 只显示发现记录，不弹无用选技或商店，不继承局内战力。保存失败可见，重试不重复授予 |
| ES11 | 接入重复捕捉后，满队且持有 3 金，预览同种替换和学技两条路径 | 各路径仅扣 3 金一次，只取一种收益，队伍不增员，等级不重置，空池无学技入口 |
| ES12 | 同一存档分流烬冠龙与熔甲龙，对两名以上敌人分别首发引火、壁垒 | 前者使前两名存活目标点燃，后者全队各得 8 护盾；再施加 6 护盾仍为 8，受 11 伤害扣 3 血，战后护盾清零 |

每次保存规则版本、种子、固定候选、操作序列、事件序号、配置快照、视口及首个差异。未建立事件或存储夹具的项标为待测，不以概念图或演出通过代替结算通过。

## V5 实测补充 · 2026-12-15

先按顶部导入。运行 godot --headless --path expedition -s tests/v5.gd 检查 ES01～04 已接入部分（首击及引爆、独立抽取与小池、暂缓、换槽、战中锁定、冷却、能量），另验护盾与三种选技的种子 42 通关。共 13 项。ES01 的反序、ES05～12 未整体通过验收。test.gd 和原 V4 专项脚本显式关闭 v5 保留原断言，默认主场景开启 v5。

在工程根目录执行 godot --path expedition --fixed-fps 15 --write-movie demo.avi -s tests/record_v5.gd 录制主场景的种子 42 操作，预期 PASS loadout、PASS victory。可设 SPIRIT_STILLS 指向已存在的绝对目录保存三帧。另用 --resolution 960x540 检查小窗。

离线重建时将 builds/Expedition-Win.zip 解压至空目录，在仓库根运行 godot --headless --path expedition --export-pack Web 绝对输出目录/index.pck 覆盖解压副本。进入该目录，用 Python 运行仓库 tools/v5_offline.py。用 Chromium 打开生成的 HTML，训练、领悟、装入一、回营训练、进化、开战，确认进入祝福页。分发时附 Godot 和字体许可。

## V6 美术检查

在仓库根目录运行。截图需可用图形显示。对照 V5 的 1280×720、种子 42，依次训练、选择技能 2、装入一、返回、训练、进化、检查技能库、捕捉首只异种、开战、领取祝福。对照营地与首战，观察脚底、敌方血条和技能切换。第二个脚本构造四套满编队伍，检查 12 个形态及首领同屏，不能作为实际通关证明。

~~~sh
godot --headless --path expedition --import
export SPIRIT_STILLS="$(mktemp -d)"
godot --path expedition --write-movie "$SPIRIT_STILLS/play.avi" --fixed-fps 15 -s tests/record_v5.gd
godot --path expedition -s tests/roster.gd
(cd expedition/runtime_art && sha256sum -c SHA256SUMS)
~~~

网页包在 960×540 下点击第一张卡片训练、选技、装入、返回、训练、进化、捕捉及开始战斗，检查首战奖励和控制台。Linux 无头 Chromium 独立连锁页使用临时 Fontconfig 配置加载 DejaVu Sans 和工程字体。

## V7 烛尾兽三维样板

Godot 4.7.2，从仓库根目录运行。第二条命令需要图形显示。录屏按 20 FPS 固定步长输出，不能代表设备实时帧率。

~~~sh
godot --headless --path expedition -s tests/candle_pose.gd
export SPIRIT_STILLS="$(mktemp -d)"
godot --path expedition --audio-driver Dummy --write-movie "$SPIRIT_STILLS/candle.avi" --fixed-fps 20 -s tests/candle_view.gd
~~~

- 对照 V6 和 V7 的 1280×720 营地，种子 42。观察站立时四脚是否保持接地，叶角与尾焰是否完整。画面检查之外，姿态测试抽查 144 个角度、相位和动作组合的网格包围盒。
- 在营地点击烛尾兽，点两次右箭头，再按住左键横向拖动 432 个逻辑像素。点攻击、受击、返回营地，再开始战斗。检查近景期间队伍、金币和随机数不变，随后首战进入奖励。退出也可用 Esc。
- 补测进化后视口更新停用，重新开局后恢复。棋盘、其他形态、营地卡片沿用 V6 的二维素材。

## V8 月泉战场

从仓库根目录执行。后两条需要图形环境，固定 20 FPS 的录屏不代表实时性能。种子 42，1280×720。第一段从营地开始，首战后选第一份祝福，捕捉首只，进入第二天。第二段按 V5 火雨分支逐回合推进前四天，记录第五天首领战至结算。两段非连续游玩，发布录屏在第 9.8 秒标明跳至第五日。

~~~sh
godot --headless --path expedition --import
godot --headless --path expedition -s tests/moonwell_test.gd
export SPIRIT_STILLS="$(mktemp -d)"
godot --path expedition --fixed-fps 20 --write-movie "$SPIRIT_STILLS/first.avi" -s tests/field_view.gd
godot --path expedition --fixed-fps 20 --write-movie "$SPIRIT_STILLS/night.avi" -s tests/night_view.gd
~~~

以图形环境运行 moonwell_test.gd 可另存构造的满队与首领站位。确认落脚点和血条均在场内，切换进化隐藏三维基础形态，光效到期复位且不改队伍、对手、金币、事件和随机数。网页包用同版 Godot 的 Web 导出包和已有离线 HTML 运行时，经 tools/v8_offline.py 更新。浏览器解压后点击开始战斗，检查三维场景与首战祝福。

## V9 像素遗迹

默认在营地、近景和战斗中显示像素烛尾兽，战场为月纹遗迹。保持种子 42 的行动顺序与结算。用 V8 的 field_view.gd 和 night_view.gd 在 1280×720 复核首战和首领战，与 [V8](evidence/v8/combat.png) 对照。另检查营地点击烛尾兽、攻击与受击预览、退出、进化。旧版对照可在启动参数末尾加 `-- --v8`。

从仓库根目录运行 SPIRIT_STILLS="$PWD/docs/evidence/v9" godot --headless --path expedition -s tests/pixel_layout.gd。检查两种阵容的营地及战斗精灵边界与相交情况。输出仅示意站位和满血条。

## V10 首战方向样版

在仓库根目录运行以下命令。需 Godot 4.7.2、Node、@napi-rs/canvas 及 ffmpeg。桌面打开生成的 HTML，以 1280×720 检查第 2 秒的腾空与阴影、第 4 秒的反击和末击剩余 52 生命。切换固定镜头、暂停并拖动进度。模拟输入测试不代替浏览器。

```sh
PET_OUT="$PWD/sample25/candle.png" godot --headless --path expedition -s tests/day_one_trace.gd | tail -1 >sample25/trace.json
cd sample25
node build.cjs
node check.cjs
bash movie.sh
```

## V11 合击镜头及动作

沿用 V10 环境，在根目录执行以下命令。1280×720 复核前 5.6 秒三宠同框，影兽生命 71 → 47 → 32 → 0。切到单挑和固定镜头，检查眨眼、头冠、蓄力压低、离地收腿和落地回弹。

```sh
godot --headless --path expedition -s tests/group_trace.gd | tail -1 >sample11/group.json
godot --headless --path expedition -s tests/day_one_trace.gd | tail -1 >sample11/trace.json
cd sample11
node build.cjs && node check.cjs && bash movie.sh
```

## V12 冲撞与落脚

在 sample12 下使用 V11 的 Node 依赖运行 node build.cjs、node check.cjs、bash movie.sh、bash detail.sh。1280×720 检查 0.7 秒敌远我近、2.67 秒冲撞、8.04 秒单挑接触及随后落地。核对三宠生命扣减时点与单挑七次命中，固定镜头慢放核对四肢动作、暗影与爪尖。

## V13 无网格与表情

运行 godot --headless --path expedition -s tests/blink_test.gd 核对底图、三只基础形态的闭眼时机及随机数。sample13 沿用 V12 构建命令，detail.sh 输出近景。1280×720 确认地面无网格，点击近看表情，观察烛尾兽两次眨眼与泡泡鲸、霆光貂错开，再切回合击及单挑。五日版营地打开烛尾兽近景核对眼睛。

## V14 五日版动作与镜头

仓库根目录执行以下检查，图集烘焙和视频重放需要 Node、@napi-rs/canvas、ffmpeg。普通 Godot 导出需将 runtime_art/*.bytes 一并打包。本次使用同一工程的 V13 离线 HTML 作为运行时模板，脚本只更新主脚本与图集。

```sh
node tools/bake_charge.cjs
godot --headless --path expedition -s tests/charge_test.gd
godot --headless --path expedition -s tests/presentation_trace.gd
godot --headless --path expedition -s tests/variant_trace.gd
bash tools/capture14.sh
python tools/v14_offline.py ../v13/Spirit-V13-Play.html ../v14/Spirit-V14.html
```

1280×720，基础烛尾兽未进化，保留初始技能和一倍速，进入首战。检查 0.68 秒接触、短暂停顿、回跳与血量变化，第二次出手是远程火花。切到固定镜头、三倍速或增加队友时，画面保持全景。构造种子 42，依次加入泡泡鲸、霆光貂，检查潮湿 × 导电与 32 实扣。末击结束再显示奖励。视频第 1 段为首日单挑，第 2 段使用测试阵容，重放不测鼠标与浏览器。

## V15 实时模式

仓库根目录，Godot 4.8。先导入一次。视频另需 Node、@napi-rs/canvas 和 ffmpeg。

```sh
godot --headless --path expedition --import
godot --headless --path expedition -s tests/realtime_test.gd
godot --headless --path expedition -s tests/realtime_matrix.gd
godot --headless --path expedition -s tests/charge_test.gd -- --v14
bash tools/capture15.sh
python tools/v15_offline.py ../v14/Spirit-V14.html ../v15/Spirit-V15.html
```

实时测试覆盖固定种子近战留位、远程不后退、占位、两档倍速及培养两只幻灵的五日路线。矩阵测试为 24 个种子构造的第 3～5 日四宠满级阵容，对照战斗事件、终局、奖励、随机数及占位。仅作一致性验证，不推断实际胜率。旧的 test.gd 和 variant_trace.gd 仍测试兼容规则。离线包沿用 V14 Web 运行时，更新 main.gd、skills.gd、realtime.gd 及图集。

1280×720，首次直接开战，观察接敌与第二次撕咬的落点。近战收势仍占接敌格，水球只由泡泡鲸等远程单位发射。进化后检查冷却时间、焚烧领域、镜头开关和下一日重置。回放第 1 段种子 42 单宠，第 2 段为第 3 日烛尾兽、泡泡鲸、霆光貂、苔岩龟。实际浏览器操作未测试。

## V16 动作复验

- 在根目录运行 `godot --headless --path expedition -s tests/motion_test.gd`，逐张检查 14 个图集 4 组动作有画面、无越界、每组至少 5 个不同帧。校验暂停、慢放、退出后种子不变、攻击接触帧、死亡优先级和停止位移。
- 同样运行 tests/realtime_test.gd 和 tests/realtime_matrix.gd。种子 42 结算步为 51、60、63、105、186。24 组构造满编战在 1 倍和 3 倍一致。
- 用 `bash tools/capture16.sh` 重放 1280×720 主场景指令，需 Node、@napi-rs/canvas、FFmpeg、Godot。看图鉴基础及进化四类动作，再看第三日四宠战。V15 第 264 帧对应本版第 382 帧。回放采用 Canvas 近似字体、混色和渐变。
- 浏览器待验收。桌面 Chrome 或 Edge 解压运行 HTML，营地进入动作图鉴，逐项切换形态、动作、半速、暂停和返回。开战观察蓄力时低头、命中和收势，以及死亡是否原地淡出。离线重打包执行 `python tools/v16_offline.py ../v15/Spirit-V15.html ../v16/Spirit-V16.html`，也可复用 V16 的 HTML 作为输入模板，另选输出路径。
