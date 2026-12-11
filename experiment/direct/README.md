# 大川小食 · DeepSeek 直接推荐实验

同一句“有没有清淡一点的？”可以在两个页面对照。实验页 `/direct` 由 DeepSeek 读完整菜单、决定推荐哪些条目、按什么顺序展示，并说明理由。原版聊天在 `/#ai`，可以从两个页面互相切换。

## 在电脑上试用

安装 Node.js 24、Python 3.12 或更新版本以及 Git，下载本实验分支或切换到本分支，在仓库根目录运行：

```sh
python experiment/direct/run.py
```

在本机终端的隐藏输入框粘贴一枚有效的新 DeepSeek Key。已配置环境变量 `DEEPSEEK_API_KEY` 时会直接使用它。打开 http://127.0.0.1:3000/direct 。关闭终端或按 Ctrl+C 结束。每次实验提问会将完整资料提交一次，按 DeepSeek 账户实际用量计费。开发服务器使用本机内存数据库。

## 输入与输出

| 输入来源 | 记录数 | 内容 |
| --- | ---: | --- |
| 校内食堂 | 311 | 望江校区东三食堂 156 条、北苑食堂 80 条、东苑一食堂 75 条，保留餐段、菜名、单位和标价 |
| 周边店铺 | 53 | 分店地址、类别和该分店下收录的菜单，保留价格来源和核验说明 |
| 成都来福士 | 48 | 店名、类别、位置、人均记录和核验状态 |
| 已核验资料 | 22 | 具体分店或食堂的来源记录，可含其下的菜品 |

数量对应本分支的源码快照。同一门店可出现在多张表。实验请求读取构建产物中的四份数据，去掉图片、导航链接等展示字段，保留全部记录及已有菜品明细。最近的对话也会传入模型。“清淡一点”允许从菜名和做法作出有说明的推断。价格、营业情况及过敏原等问题要求相应证据。

浏览器把提问发给同源的 `POST /api/food-search/direct`。服务端验证请求并沿用原限流，直接调用一次 DeepSeek。模型选择记录 ID，可附店内菜品索引。服务端从原表取出名称、价格、地址和来源链接，保留模型顺序，拒绝无法对应到资料的选择。推荐理由由模型撰写。该入口没有关键词匹配、候选截断、程序排序或联网检索。原版接口仍是 `POST /api/food-search`。

## CloudBase 部署包

本分支已附上 [dachuan-direct-cloudbase.zip](../../dachuan-direct-cloudbase.zip)，可从 GitHub 文件页下载并上传到独立测试环境。SHA-256 为 `5a888c9a542ba2407d8b7dc4de2a344e788e8a30986a4502b80871051576f749`。

## 验证与打包

```sh
python experiment/direct/run.py --test
python experiment/direct/run.py --package dachuan-direct-cloudbase.zip
```

测试经过编译后的 HTTP 路由，核对四张表逐条传入、一次模型请求、菜品索引和来源回填、无效 ID 的错误响应、原版回归。测试替身模拟 DeepSeek 返回的数据。评估实际推荐质量时，分别在两页提问，再追问“早餐呢？”或“只看东三食堂”，比较推荐理由是否有据、追问是否承接了上文。

构建脚本将仓库的 `dachuan-cloudbase-source.tar.gz` 解到临时目录，应用 `integration.patch`，运行原项目的构建与静态资源校验。打包时从仓库的 `dachuan-cloudbase-full.zip` 复用固定版本的运行依赖和启动文件，只替换已构建的 Worker。

向独立的 CloudBase V2 HTTP 测试云函数上传生成的 ZIP。使用该测试环境自己的 PostgreSQL、项目根目录的 `dachuan-cloudbase-install.sql` 和服务端环境变量，包括新 `DEEPSEEK_API_KEY` 和测试用 `LOCAL_AUTH_PEPPER`。云函数具体持久化配置见原源码包内的 `DEPLOY-CLOUDBASE.md`。部署完成后在测试域名下检查 `/api/health` 的 `databaseReady` 与 `providerConfigured`，再访问 `/direct` 提问。仓库首页原有的腾讯云链接指向原项目。
