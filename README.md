# 大川小食

[打开大川小食](https://bruceautumn-gloria.github.io/dachuan-xiaoshi/) · [打开小食 AI](https://bruceautumn-gloria.github.io/dachuan-xiaoshi/#ai)

四川大学校园菜单、周边美食地图与选餐推荐。首页的菜单搜索和小食 AI 使用同一个 DeepSeek 搜索服务，可按校区、校内外、菜系和预算查找，回答附来源。访客可直接提问。

`site.zip` 保存完整网站，包括探索、地图、小食 AI、广场、我的、菜单与插画。GitHub Pages 发布时先解包，再应用 `pages-search.zip` 中的搜索更新。个人地图、收藏与备注仍保存在当前浏览器。

`deepseek-search.mjs`、`public-food-api.mjs` 和 `food-search-backend.zip` 提供搜索服务源码、公开数据、数据库迁移与本地运行说明。服务端环境负责密钥与限流。[在线服务](https://dachuan-xiaoshi-campus.huangqiuhao672790.chatgpt.site/)

后端压缩包解压后，可使用 Node.js 22.13 或更高版本运行 `node --test` 和 `node local.mjs`。[原版目录检索的 100 题回归记录](https://bruceautumn-gloria.github.io/dachuan-xiaoshi/checks/search-benchmark/)
