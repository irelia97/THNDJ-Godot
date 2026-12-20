# 新图入库

每次新增或重绘游戏图片，立即按 [高清图片与包体控制](docs/项目需求-高清图片与包体控制.md) 完成当批瘦身、画质对比、归档和验证，再继续下一批。不要积压到章节结束或打包时处理。运行图放在 art 或登记到高清索引，保留无损母版在工程外。不得以有损运行图为重绘、切帧或再次压缩的源文件。

在工程目录执行 `python -X utf8 tools/runtime_images.py prepare`，检查输出目录的 compare.html，审核后执行 `python -X utf8 tools/runtime_images.py apply "本批归档绝对路径"`。技能特效和无损例外按文档标注。新增索引和图像类别时同步扩展检查范围。验收前执行 `python -X utf8 verification/texture_check.py`。Godot 测试使用隐藏窗口和 --headless，避免抢占用户屏幕。
