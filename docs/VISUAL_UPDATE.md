# 雪乡与三种小吃更新记录

日期：2026-09-22。沿用 `feature/visual-two-snacks`，未切分支、提交或推送。

## 背景与布局

用户加入的文件原名为 `assets/visual/EARTGAMEgame001assetsvisualsnow_village_stall.png`，实际尺寸 1536×1024。只规范文件名为 `assets/visual/snow_village_stall.png`，未修改图像内容。

`scripts/game/game.gd` 预加载 `res://assets/visual/snow_village_stall.png`，在 `_draw()` 最先完整绘制；不再分段裁剪背景。背景等比例适配 1536×1024，在当前尺寸下为 1:1。全项目默认 nearest，游戏和休息界面也显式设置 nearest。Ghost 图标按原始尺寸的 2×、3× 绘制并对齐整数坐标；窗口缩放保持比例，较小窗口的最终屏幕缩放不一定为整数，但不会使用 bilinear。

顶部只有右侧小型金币／接待数牌、暂停、收摊按钮；中上部雪山可见。三位游客目标 x 为 640、875、1110，气泡在游客头部附近；保持原进场、推进、离场算法及最多三人规则，避开左右雪乡招牌。下方依次为煎饼板、串签区、小煎锅、三个烤肠位；原料来源在各操作区下方。左下侧小木牌展示今日菜单，不增加不可制作的菜。

保留 `street.png`，仅休息界面继续使用。原设备及食物图集也保留，当前操作桌改由小型像素几何设备与选定图标绘制，没有覆盖整个画面的不透明游戏面板。游客仍使用现有 `tourists.png`。

## 素材扫描与复制

递归检查 `E:/ART/GAME/game001/assets/sprites/Ghostpixxells_pixelfood/`：102 张 PNG，全为 32×32，位于该目录根层，无子目录。完整文件清单及逐张尺寸见 [GHOST_FOOD_INVENTORY.md](GHOST_FOOD_INVENTORY.md)。实际打开检查了下列候选图：pancakes、hotdog、friedegg、burrito、steak、dumplings、frenchfries、bread、bacon、waffle、sandwich、taco、pizza。

需要的候选均存在：`79_pancakes.png`、`54_hotdog.png`、`38_friedegg.png`、`36_dumplings.png`、`44_frenchfries.png`、`07_bread.png`、`95_steak.png`（肉排）、`13_bacon.png`、`101_waffle.png`、`92_sandwich.png`、`99_taco.png`、`81_pizza.png`，多数还有盘装版本。另有 `18_burrito.png` 可作卷饼成品。没有独立 raw egg／带壳鸡蛋文件，也没有独立命名的 sausage 文件；热狗用于烤肠成品，原料鸡蛋、生肠和竹签用简单像素形状表达。

只复制以下五张，字节哈希与原图相同，没有裁切或改写 PNG。下表路径均相对项目根目录 `E:/ART/GAME/game001/`。

| 原始路径 | 正式游戏路径 | 实际用途 |
| --- | --- | --- |
| assets/sprites/Ghostpixxells_pixelfood/79_pancakes.png | assets/game/ghost_food/79_pancakes.png | 煎饼订单、今日菜单、休息界面 |
| assets/sprites/Ghostpixxells_pixelfood/54_hotdog.png | assets/game/ghost_food/54_hotdog.png | 烤肠订单、菜单、熟肠及拖拽 |
| assets/sprites/Ghostpixxells_pixelfood/38_friedegg.png | assets/game/ghost_food/38_friedegg.png | 煎蛋订单、菜单、锅中蛋及成品拖拽 |
| assets/sprites/Ghostpixxells_pixelfood/18_burrito.png | assets/game/ghost_food/18_burrito.png | 卷好的煎饼及成品拖拽 |
| assets/sprites/Ghostpixxells_pixelfood/95_steak.png | assets/game/ghost_food/95_steak.png | 肉来源、肉拖拽及饼上肉层 |

当前玩法只加载 `res://assets/game/ghost_food/...`，不依赖 `res://assets/sprites/...`。保留原始素材包、`.gdignore` 和原有 Git 忽略规则；未批量复制素材库。饺子、薯条、面包、培根、华夫饼、三明治、塔可、披萨等只检查，没有加入菜单或制作系统。

## 制作与订单

煎饼仍为饼皮 → 肉 → 菜 → 向右拖至少 90 像素卷起 → 交付，12 元。烤肠仍为取生肠 → 插签 → 任一空烤位独立烤 10 秒 → 交付，6 元。

煎蛋由 `snack_kitchen.gd` 的 `Egg { EMPTY, COOKING, READY }` 和 `egg_elapsed` 管理：鸡蛋拖到空锅触发 `start_egg()`，`advance(delta)` 累加至 6 秒并封顶为 READY，成功交付调用 `consume_egg()` 回到 EMPTY 并清零。COOKING 不可拖起交付；占用锅不可覆盖；无翻面、焦糊或额外熟度。三个料理互不阻塞。原暂停机制只在未暂停时推进 Kitchen 和 Queue，因此同时冻结蛋、三个烤位、进场及离场游客。

订单规范化为 `{pancake: int, sausage: int, fried_egg: int}`；兼容未传 `fried_egg` 的既有两菜订单。随机从七种非空单品／组合以及双烤肠八种情况中选择，煎饼和煎蛋最多一份，烤肠最多两份。第一位仍固定一煎饼加一烤肠。统一价格表为 12／6／5；每交一份减少对应数量，三项都为零才离场。错误交付保持食物和金币不变。

金币及累计接待数继续使用 SceneTree metadata 跨营业／休息界面保留，没有磁盘存档。营业 HUD 仍显示本轮接待数，休息页显示累计数。没有新增升级、库存、耐心或关卡。

## 文件变化

修改：`project.godot`、`README.md`、`scripts/game/game.gd`、`scripts/systems/snack_kitchen.gd`、`scripts/customer/tourist_queue.gd`、`scripts/ui/start_menu.gd`、`scripts/ui/stall_style.gd`、`tests/gameplay_smoke.gd`。

新增：`scripts/ui/food_art.gd`（图标及菜单）、`scripts/ui/stall_counter.gd`（操作桌绘制）、本记录、`GHOST_FOOD_INVENTORY.md`、上述五张 PNG 及其 `.import`、雪乡 PNG 及其 `.import`。`game.gd` 缩减为 285 行，料理状态留在 Kitchen，订单留在 Queue。

## 验证

使用本机 `E:/ART/GAME/GODOT/Godot_v4.3/Godot_v4.3-stable_win64_console.exe`。

- headless editor import：退出码 0，最终日志没有 warning／error。
- headless `tests/gameplay_smoke.gd`：58 项检查，0 失败，退出码 0。
- 窗口执行同一测试并追加 `-- --capture`：58 项检查，0 失败，退出码 0；检查了雪乡和休息截图。
- 验证原煎饼、烤肠、三烤位、队列、混合订单、错误交付、暂停、收摊和再次营业；新增煎蛋错误落点、占用锅、5.9／6 秒边界、并行料理、三菜分次交付、煎蛋单品订单、所有随机组合、暂停冻结进场与离场及收入保留检查。
- 计时边界使用受控推进，未新增真实 6 秒等待测试。

日志在 `.godot/visual-update-import.log`、`.godot/visual-update-gameplay.log`、`.godot/visual-update-native.log`；截图在 `.godot/visual-three-snacks.png`、`.godot/rest-three-snacks.png`。这些均被 Git 忽略。

初次沙箱运行受到系统证书与用户编辑器设置权限限制；获准在沙箱外重跑后消失。测试退出时的循环 MP3 清理报错通过测试结束主动停止／释放最终场景解决。不是需要保留的 import warning。Godot 4.3 曾自动移除旧素材 `.import` 中较新版字段；已清理这些无关差异，保留原导入元数据。
