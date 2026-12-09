# 大川小食

[打开大川小食 · DeepSeek 美食问答](https://bruceautumn-gloria.github.io/dachuan-xiaoshi/)

描述想吃的菜、预算、校区和校内外范围，支持在上一轮基础上继续提问。检索结果提供可打开的来源。

- `food-chat.html` 是 GitHub Pages 首页。
- `deepseek-search.mjs` 和 `public-food-api.mjs` 是线上搜索逻辑与 HTTP 接口的源码。
- `food-search-backend.zip` 包含可运行的后端、数据、接口测试、数据库迁移和本地运行说明。解压后用 Node.js 22.13 或更高版本执行 `node --test`、`node local.mjs`。
- `site.zip` 保存旧版校园菜单地图。

[在线后端](https://dachuan-xiaoshi-campus.huangqiuhao672790.chatgpt.site/) 负责调用 DeepSeek 和限流，密钥由运行环境提供。访客无需登录或填写 API 密钥。
