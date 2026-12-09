# 大川小食

[打开大川小食](https://bruceautumn-gloria.github.io/dachuan-xiaoshi/) · [打开小食 AI](https://bruceautumn-gloria.github.io/dachuan-xiaoshi/#ai)

四川大学校园菜单、周边美食地图与选餐推荐。首页的菜单搜索和小食 AI 使用同一个 DeepSeek 搜索服务，可按校区、校内外、菜系和预算查找，回答附来源。访客可直接提问。

## 同事加入开发者后台

首次访问选择「注册团队账号」，使用同一方式登录后，将申请编号发给项目负责人。负责人在「审核申请与管理团队成员」中核对并批准。成员可以查看运营统计，问答原文、导出和后台设置由负责人管理。[团队注册与登录](https://bruceautumn-gloria.github.io/dachuan-xiaoshi/admin/)

同事可以自助注册站内账号，也可以使用 GitHub，或使用团队已在本项目腾讯云 CloudBase 开设的应用账号登记。拥有腾讯云企业目录的团队还可以启用 EIAM 登录。登录页显示各方式的开通状态。重新部署时，先执行 `dachuan-cloudbase-upgrade-team.sql`，再更新 HTTP 云函数。新环境使用 `dachuan-cloudbase-install.sql`，完整配置和构建步骤见 `dachuan-cloudbase-source.tar.gz` 中的 `DEPLOY-CLOUDBASE.md`。

`site.zip` 保存完整网站，包括探索、地图、小食 AI、广场、我的、菜单与插画。GitHub Pages 发布时先解包，再应用 `pages-search.zip` 中的搜索更新。个人地图、收藏与备注仍保存在当前浏览器。

`deepseek-search.mjs`、`public-food-api.mjs` 和 `food-search-backend.zip` 提供搜索服务源码、公开数据、数据库迁移与本地运行说明。服务端环境负责密钥与限流。[在线服务](https://dachuan-xiaoshi-campus.huangqiuhao672790.chatgpt.site/)

后端压缩包解压后，可使用 Node.js 22.13 或更高版本运行 `node --test` 和 `node local.mjs`。[原版目录检索的 100 题回归记录](https://bruceautumn-gloria.github.io/dachuan-xiaoshi/checks/search-benchmark/)

