# 地图数据与绘制

中国旅行地图使用代码绘制的游戏路线，不代表实际交通线路。节点位置以五地代表城市的大致经纬度布置，不绘制省级行政边界；双向连线和金币费用为游戏设定。

底图轮廓来自 [Natural Earth 1:110m Admin 0](https://github.com/nvkelso/natural-earth-vector/blob/master/geojson/ne_110m_admin_0_countries.geojson)，数据为 [public domain](https://www.naturalearthdata.com/about/)。于 2026-09-22 获取，提取中国大陆及台湾的几何轮廓，保留数据中的海南岛。小比例尺数据不含所有岛屿。本图仅作游戏旅行示意。

原始源地址：
https://raw.githubusercontent.com/nvkelso/natural-earth-vector/master/geojson/ne_110m_admin_0_countries.geojson

文件：
- china_outline.json：保留 GeoJSON 几何类型及坐标，由地图脚本投影和绘制。
- scripts/ui/start_menu.gd：纸张配色、节点、路线标价、目的地插图、旅行小车。
- scripts/systems/travel_map.gd：地图节点与双向边、金币事务、中转路径、各地背景和 BGM 路径。

地图新增视觉全部使用 Godot 原生矢量绘制，没有新增 AI 栅格图像；原有摊位美术的记录仍在 docs/ART_ASSETS.md。
