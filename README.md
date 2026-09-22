# 煎饼果子摊 - Prototype

使用 Godot 4.3 + GDScript 的 2D 像素料理经营原型。当前可完成开始菜单 → 接订单 → 添加食材 → 提交得分 → 下一位顾客。

## 运行

用 Godot 4.3 导入根目录的 `project.godot`，按 F5。启动场景为 `scenes/menu/start_menu.tscn`，默认窗口为 1280×720，使用 Compatibility 渲染器、nearest 过滤及整数 viewport 缩放。16×16 图标以 64×64 显示，点击短暂放大至 80×80。

菜单提供开始、设置提示及退出。鼠标点击下方 6 种食材添加到料理台；清空可重做；提交会比较食材及数量（忽略顺序）。正确 +10 金币，错误 -5，最低为 0；结算锁定操作 1 秒后自动清空并生成下一份订单。每单随机 3 种不同食材，料理台最多容纳 6 份，重复食材计入核对。ESC 返回菜单，重新开始会重置金币、顾客和计时。时间显示为本次营业的累计时间，不设倒计时失败。

## 目录结构

- `assets/sprites/`、`assets/audio/`、`assets/fonts/`：图片、音频和字体资源。
- `scenes/menu/start_menu.tscn`、`scripts/ui/start_menu.gd`：开始菜单。
- `scenes/game/game.tscn`、`scripts/game/game.gd`：组装游戏、结算和场景切换。
- `scenes/cooking/cooking_station.tscn`、`scripts/cooking/cooking_station.gd`：料理台状态和操作。
- `scenes/cooking/ingredient_button.tscn`、`scripts/cooking/ingredient_button.gd`：可复用食材按钮及点击反馈。
- `scenes/customer/order_panel.tscn`、`scripts/customer/order_manager.gd`：订单生成、显示和核对。
- `scenes/ui/hud.tscn`、`scripts/ui/hud.gd`：金币与营业时间。
- `scripts/ui/pixel_ui.gd`：共享 RPG 风格主题及 UI 创建辅助函数。
- `scripts/systems/ingredients.gd`：集中定义食材 id、名称、texture 和原图来源。
- `assets/game/ingredients/`：实际使用的 6 张原尺寸 PNG。
- `tests/gameplay_smoke.gd`：通过鼠标及键盘事件运行完整流程测试。
- 原有 `scenes/main/main.tscn`、`scenes/ui/prototype_screen.tscn` 和 `scripts/main.gd` 保留作基础框架参考，不作为启动入口。

空目录通过 `.gitkeep` 保留。后续按功能拆分独立场景和脚本，减少多人协作时对主场景的同时修改。Git 忽略 Godot 缓存、构建、导出目录及日志。

标题使用系统字体，不包含大型字体文件；Windows 优先使用微软雅黑，其他系统需安装支持中文的字体（例如 Noto Sans CJK SC）。

## Raven Fantasy Icons 来源

仅复制以下 6 张图，保留全部原始素材。图标是 prototype 语义替代，不代表完整煎饼制作工序。未使用 RPG Maker 专用素材。为避免导入整个素材包，`assets/sprites/.gdignore` 将原始归档排除出 Godot 资源扫描；运行只依赖 `assets/game/ingredients/`。

| 食材 | 原图完整路径 | 运行时完整路径 |
| --- | --- | --- |
| 面包 | E:/ART/GAME/game001/assets/sprites/Separated Files/16x16/fa514.png | E:/ART/GAME/game001/assets/game/ingredients/bread.png |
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

测试覆盖菜单设置、开始游戏、订单生成、鼠标加料、清空、无序匹配、重复提交防护、结算延迟、错误扣分、零下限、重复食材拒绝、结算期间 ESC 返回及新局重置。原型不包含存档、升级、移动或复杂制作动画。
