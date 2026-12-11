# 大川小食

**[DeepSeek 直接推荐实验 · 本机试用与 CloudBase 测试部署](experiment/direct/README.md)**

大川小食提供四川大学校园菜单、高德美食地图、DeepSeek 选餐和校园交流。

| 入口 | 用途 |
| --- | --- |
| [腾讯云用户站](https://sensible-skink-d3gg805bw0f8e108e-1555838367.ap-shanghai.app.tcloudbase.com/) | 浏览校园菜单与周边美食 |
| [高德美食地图](https://sensible-skink-d3gg805bw0f8e108e-1555838367.ap-shanghai.app.tcloudbase.com/#map) | 在网页内拖动和缩放地图，切换校区、选择门店 |
| [小食 AI](https://sensible-skink-d3gg805bw0f8e108e-1555838367.ap-shanghai.app.tcloudbase.com/#ai) | 通过腾讯云后端使用 DeepSeek 检索和对话 |
| [GitHub Pages 前端预览](https://bruceautumn-gloria.github.io/dachuan-xiaoshi/) | 网页预览，正式 AI 服务请使用腾讯云用户站 |
| [团队注册](https://sensible-skink-d3gg805bw0f8e108e-1555838367.ap-shanghai.app.tcloudbase.com/auth?next=%2Fadmin&mode=signup) · [后台登录](https://sensible-skink-d3gg805bw0f8e108e-1555838367.ap-shanghai.app.tcloudbase.com/admin) | 申请大川小食运营后台访问权限 |

## 源码与测试

下载[完整生产源码包](https://github.com/BruceAutumn-Gloria/dachuan-xiaoshi/raw/refs/heads/main/dachuan-public-source.tar.gz)，解压后进入 `source/`。包内包含 Web 前端、高德交互、腾讯云 HTTP 后端、PostgreSQL 迁移、DeepSeek API 集成、本地检索及推荐、训练程序、测试、部署工具和 Android 包装器源码。DeepSeek 服务通过官方 API 调用。线上密钥、签名证书和用户数据由各自环境保管。

使用 Node.js 24、npm 和 Python 3。安装依赖后可以本地运行和测试。

```sh
npm ci
npm run build
npm test
npm start
```

开发站默认在 http://127.0.0.1:3000 。配置名见包内 `.env.example`。云端部署步骤见 `DEPLOY-CLOUDBASE.md`，云端发布可使用仓库中的 `dachuan-cloudbase-full.zip` 和适用的数据库迁移 SQL。[100 题搜索验证](https://bruceautumn-gloria.github.io/dachuan-xiaoshi/checks/search-benchmark/)可查看本地搜索行为。

## 共创

- **GitHub 代码协作**。可以 Fork 当前仓库、提 Issue 和 Pull Request。获得直接协作权限的同事从[仓库邀请页](https://github.com/BruceAutumn-Gloria/dachuan-xiaoshi/invitations)接受邀请。需要写权限时将 GitHub 用户名发给负责人。
- **腾讯云后端开发**。已授权的共创者进入[项目 CloudBase 环境](https://tcb.cloud.tencent.com/dev?envId=sensible-skink-d3gg805bw0f8e108e#/cloud-function/overview)。同事可[注册腾讯云](https://cloud.tencent.com/register)，再将[账号 ID（UIN）](https://console.cloud.tencent.com/developer)给负责人，由负责人从 [CAM 协作者管理](https://console.cloud.tencent.com/cam/user/userType)授权。
- **运营后台**。先注册团队账号，再登录，将申请编号发给负责人审核。
