# 煎饼果子摊 - Prototype

使用 Godot 4.3 + GDScript 的 2D 像素料理经营原型。第二阶段已实现面糊、摊饼、加热、鸡蛋凝固、翻面、刷酱、配料、折叠及拖动交付的完整循环，保留菜单、随机订单、金币和 ESC 返回。

## 运行

用 Godot 4.3 导入根目录的 `project.godot`，按 F5。启动场景为 `scenes/menu/start_menu.tscn`，默认窗口为 1280×720，使用 Compatibility 渲染器、nearest 过滤及整数 viewport 缩放。16×16 图标通常以 48×48 或 64×64 显示，仅简单翻面和折叠动画会临时缩放煎饼。

## 操作

1. 把锅下方的面糊盆拖到锅中央，松开倒入面糊。
2. 按住面糊在锅内画圈；累计移动达到阈值后摊开并自动加热，进度条实时反馈。
3. 订单需要鸡蛋时，在第一面加热期间拖入鸡蛋。鸡蛋需 2 秒凝固；不需要鸡蛋的订单可跳过。
4. 第一面加热约 5 秒且鸡蛋已凝固时，提示可以翻面；把右侧铲子拖到饼上。第一面加热达到 8 秒仍未翻面会焦掉，鸡蛋不会重置火候。
5. 第二面加热 2 秒后自动离火，进入配料阶段。
6. 需要酱料时，按住酱料拖入饼内，继续在表面刷动；进度达到 100% 后在饼上松开才完成。普通点击或直接拖入松开不算刷酱，松在外面取消此次刷酱。
7. 按订单拖入肉、蔬菜或奶酪，每种最多一次。至少加入一种配料后可点击“折叠煎饼”。
8. 把折好的煎饼拖到右上角“交给顾客”区域，按实际鸡蛋、酱料及配料核对，忽略配料顺序。

正确 +10 金币，错误 -5，最低为 0；交付后锁定操作 1 秒，再清空并生成下一单。订单随机选 3～4 种不同食材，不包含固定面饼，保证至少一种可折叠配料。焦掉立即扣 5（仅一次），不能交付；把焦饼拖入垃圾桶后给同一位顾客重做。也可主动把未完成料理拖入垃圾桶清空，不扣分。

拖错区域或阶段不允许时不会添加食材。拖放使用跟随鼠标的预览，松开后预览消失，来源卡片始终保留。ESC 包括拖动期间均可返回菜单；重新开始重置金币、顾客和营业计时。失去应用焦点会取消当前拖动。时间显示为本次营业累计时间，不设倒计时失败。

## CookingState 与职责

`EMPTY → BATTER → SPREAD → COOKING_SIDE_1 → READY_TO_FLIP → COOKING_SIDE_2 → READY_FOR_TOPPINGS → FOLDED → FINISHED`；第一面超时进入 `BURNT`。丢弃重置为 `EMPTY`。

`Pancake` 独立维护状态、计时、鸡蛋、酱料、配料、保留的 `quality` 字段、步骤提示及简单视觉。`SPREAD` 是摊开瞬间的状态，下一个更新自动开始加热。所有加热时间及摊饼、刷酱距离阈值都集中在 `scripts/cooking/pancake.gd` 常量中。

`CookingStation` 负责鼠标捕获、拖放目标和操作反馈；`Game` 只协调订单结算、金币及切换顾客；`OrderManager` 负责随机订单与配方核对。当前采用占位锅和煎饼，不含复杂制作美术。

## 目录结构

- `assets/sprites/`、`assets/audio/`、`assets/fonts/`：图片、音频和字体资源。
- `scenes/menu/start_menu.tscn`、`scripts/ui/start_menu.gd`：开始菜单。
- `scenes/game/game.tscn`、`scripts/game/game.gd`：组装游戏、结算和场景切换。
- `scenes/cooking/cooking_station.tscn`、`scripts/cooking/cooking_station.gd`：料理台状态和操作。
- `scenes/cooking/pancake.tscn`、`scripts/cooking/pancake.gd`：独立制作对象、状态及提示。
- `scenes/cooking/drag_item.tscn`、`scripts/cooking/drag_item.gd`：通用食材拖动来源卡片。
- `scenes/cooking/tools/spatula.tscn`、`scripts/cooking/tools/spatula.gd`：铲子工具。
- `scripts/cooking/pan.gd`：锅的占位绘制。
- `scenes/cooking/ingredient_button.tscn`、`scripts/cooking/ingredient_button.gd`：保留第一版组件，目前不用于料理台。
- `scenes/customer/order_panel.tscn`、`scripts/customer/order_manager.gd`：订单生成、显示和核对。
- `scenes/ui/hud.tscn`、`scripts/ui/hud.gd`：金币与营业时间。
- `scripts/ui/pixel_ui.gd`：共享 RPG 风格主题及 UI 创建辅助函数。
- `scripts/systems/ingredients.gd`：集中定义食材 id、名称、texture 和原图来源。
- `assets/game/ingredients/`：实际使用的 6 张原尺寸 PNG。
- `tests/gameplay_smoke.gd`：通过鼠标及键盘事件运行完整流程测试。
- `tests/cooking_smoke.gd`：状态边界、火候、鸡蛋凝固及重复操作测试。
- 原有 `scenes/main/main.tscn`、`scenes/ui/prototype_screen.tscn` 和 `scripts/main.gd` 保留作基础框架参考，不作为启动入口。

空目录通过 `.gitkeep` 保留。后续按功能拆分独立场景和脚本，减少多人协作时对主场景的同时修改。Git 忽略 Godot 缓存、构建、导出目录及日志。

标题使用系统字体，不包含大型字体文件；Windows 优先使用微软雅黑，其他系统需安装支持中文的字体（例如 Noto Sans CJK SC）。

## Raven Fantasy Icons 来源

继续复用以下 6 张图，第二阶段没有新增或处理原始素材。面包图临时代替面糊盆，奶酪 id 为 `cheese`，图片文件名仍保留 `extra.png`。图标是 prototype 语义替代。未使用 RPG Maker 专用素材。`assets/sprites/.gdignore` 将原始归档排除出 Godot 资源扫描；运行只依赖 `assets/game/ingredients/`。

| 食材 | 原图完整路径 | 运行时完整路径 |
| --- | --- | --- |
| 面糊（面包占位图） | E:/ART/GAME/game001/assets/sprites/Separated Files/16x16/fa514.png | E:/ART/GAME/game001/assets/game/ingredients/bread.png |
| 煎蛋 | E:/ART/GAME/game001/assets/sprites/Separated Files/16x16/fa487.png | E:/ART/GAME/game001/assets/game/ingredients/egg.png |
| 肉 | E:/ART/GAME/game001/assets/sprites/Separated Files/16x16/fa481.png | E:/ART/GAME/game001/assets/game/ingredients/meat.png |
| 蔬菜 | E:/ART/GAME/game001/assets/sprites/Separated Files/16x16/fa445.png | E:/ART/GAME/game001/assets/game/ingredients/vegetable.png |
| 酱料 | E:/ART/GAME/game001/assets/sprites/Separated Files/16x16/fa469.png | E:/ART/GAME/game001/assets/game/ingredients/sauce.png |
| 奶酪 | E:/ART/GAME/game001/assets/sprites/Separated Files/16x16/fa497.png | E:/ART/GAME/game001/assets/game/ingredients/extra.png |

## 验证

在项目根目录执行 PowerShell：

```powershell
& 'E:\ART\GAME\GODOT\Godot_v4.3\Godot_v4.3-stable_win64_console.exe' --headless --path . --editor --import --quit
& 'E:\ART\GAME\GODOT\Godot_v4.3\Godot_v4.3-stable_win64_console.exe' --headless --path . --script res://tests/gameplay_smoke.gd
```

另运行 `--headless --path . --script res://tests/cooking_smoke.gd` 验证独立状态机。Gameplay smoke 使用真实鼠标和键盘输入事件，覆盖完整制作与交付；状态边界使用可控时间推进，同时检查实际 `_process` 计时确实增加。用相同 gameplay 命令去掉 `--headless` 并追加 `-- --capture`，可运行窗口测试并在被 Git 忽略的 `.godot/` 中保存菜单及料理台截图。

原型不包含存档、升级、多天、角色移动、库存、复杂经济或音效系统。
