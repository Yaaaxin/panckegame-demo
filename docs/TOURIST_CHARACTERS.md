# 游客角色恢复与精灵表记录

本轮接手时工作树已经包含角色半成品：三张图片、`character_catalog.gd`、`tourist.gd`、`tourist.tscn` 和订单气泡脚本已经存在，但 `game.gd` 仍在使用旧 `tourists.png` 的静态 `draw_texture_rect_region`，队列也没有角色 ID、稀有顾客或特殊付款。此次保留这些文件并完成队列、主场景和测试接线。

## 实际精灵表结构

三张图都透明背景、四个方向行／列和四帧动作，但外部图片不是等距的“整图四等分”：每个角色周围有不同宽度的透明留白，kun 还带有顶部方向标签。因此运行时用 catalog 中实际测量的 opaque bounds 建立 `AtlasTexture.region`，每帧再按脚底对齐，不把透明标签或相邻帧绘入角色。

| 角色 | 总尺寸 | 逻辑方向排列 | 动画帧 | 实际绘制配置 |
|---|---:|---|---|---|
| kun | 1536×1024 | 4 列：front、back、left、right；4 行动作 | 每方向 4 帧；idle 取该方向第 1 帧 | 列边界约 x=240/540/840/1140/1440；行边界 y=0/324/580/816/1024；opaque body 高度约 196–298 像素 |
| mizijun | 1312×1199 | 4 行：front、back、left、right；每行 4 列动作 | 每方向 4 帧；idle 取第 1 帧 | 列边界 x=0/328/656/984/1312；行边界 y=0/310/590/880/1199；opaque body 约 174–209×247–259 |
| lbw | 1312×1199 | 4 行：front、back、left、right；每行 4 列动作 | 每方向 4 帧；idle 取第 1 帧 | 列边界 x=0/328/656/984/1312；行边界 y=0/332/615/895/1199；opaque body 约 188–210×261–286 |

`kun` 的首行是正面、第二列是背面、第三列左侧、第四列右侧；其余两张是首行正面、第二行背面、第三行左侧、第四行右侧。每行／列的连续四格是 walking sequence，idle 使用第一格。全部 `AnimatedSprite2D`、AtlasTexture 和根节点采用 nearest filtering。

## 角色配置与状态

`scripts/customer/character_catalog.gd` 是唯一角色配置入口：`id`、纹理、权重、速度、帧率、方向帧矩形、行为类型和特殊付款倍率都集中在这里。权重为 `lbw=55`、`kun=40`、`mizijun=5`，选择按权重抽签，不是三选一。`tourist.gd` 只负责位置、方向、动画、转身和气泡可见性；`tourist_queue.gd` 只负责角色生成、队列位置、数量订单、交付和收入。

状态为 `ENTERING → QUEUING → MOVING_IN_QUEUE → TURNING → ORDERING → LEAVING`。标准游客从右侧以 `walk_left` 进入，站定后 `idle_front`，队列前移继续走路，到位再待机。kun 以 `walk_back`／`idle_back` 进入，首次成为队首后在 0.6 秒内按 back → left → front 切换，只在完成后进入 ORDERING 并显示订单，转身前 `accepts_food()` 为 false。三种角色完成订单后都进入 `LEAVING` 并播放 `walk_left`，队列节点在走出左侧后释放。暂停同时冻结 queue 更新、节点位置、AnimatedSprite2D speed_scale 和 kun 转身计时。

## mizijun 订单

角色配置声明 `order_quantity=50` 和 `special_payment_multiplier=2.0`。生成时从 `SnackMenu.FOODS`（当前 pancake、sausage、fried_egg）分配随机整数，最后一类拿到剩余量，因此总数严格等于 50。气泡只绘制每种食物一个图标、数量和“总计”，不会画 50 个图标；每次交付对应数量减一，剩余 1 份时仍保留顾客，最后一份才离场。

基础价格唯一来自 `scripts/systems/snack_menu.gd`：煎饼 12、烤肠 6、煎蛋 5。mizijun 中间交付不发钱但会正常消耗成品；最后一份一次性支付“原始订单基础总价 × 2.0”，避免每份先结算再重复加倍。普通游客始终按基础单价逐份结算。

## 文件接线

新增 `scenes/customer/tourist.tscn`、`scripts/customer/tourist.gd`、`scripts/customer/tourist_order_bubble.gd`、`scripts/customer/character_catalog.gd`、`scripts/systems/snack_menu.gd`。修改 `scripts/customer/tourist_queue.gd`、`scripts/game/game.gd` 和 `tests/gameplay_smoke.gd`。主场景删除了旧 `tourists.png` 静态贴图引用和旧绘制函数；游客现在由 `Tourist` 节点以 z=10 绘制，订单气泡为其子节点 z=2，拖拽物仍由游戏层绘制在上方。

验证覆盖三角色实例、SpriteFrames、普通状态、kun 转身、稀有权重、50 份订单、逐份递减、最终付款、队列前移、离场、暂停及现有料理流程。
