# 大川小食

四川大学校园菜单、周边美食地图与选餐推荐。

- [打开大川小食](https://bruceautumn-gloria.github.io/dachuan-xiaoshi/)
- [在线版与云端小食 AI](https://dachuan-xiaoshi-campus.huangqiuhao672790.chatgpt.site/#ai)
- [查看 100 题搜索回归结果](https://bruceautumn-gloria.github.io/dachuan-xiaoshi/checks/search-benchmark/)

`site.zip` 是 GitHub Pages 使用的静态发布包，包含页面源码、菜单数据、插画和复测程序。搜索在浏览器本地运行，搜索记录和反馈通过独立的在线服务保存。个人地图、收藏夹及私人备注保存在当前浏览器。

解压发布包后，在根目录运行 `node checks/search-benchmark/run.mjs --check` 可复现本版题库结果。逐题运行示例及指标定义见包内的 `checks/search-benchmark/README.md`。
