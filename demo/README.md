# demo —— 三台 GIF 实验台

> 中文版：[README.md](README.md) | English version: [README_en.md](README_en.md)

本目录包含三台 Lazarus / FPC（LCL）实验台，用来验证和演示 `src\` + `dep\` 中的纯 Pascal GIF 编解码库。界面与日志为英文，正文控件不小于 12pt；三台共用 `_common\GIFDemoBase.lfm` + `GIFDemoBase.pas` 设计的外壳（标题栏、PURPOSE / CLICK PATH 说明面板、按钮条、左侧日志、右侧预览、底部状态栏），所有输出文件都写在 exe 同目录并以 exe 文件名作前缀；打开或保存文件时使用系统文件对话框。

- **`_001_GIF_InspectorLab`**（GIF 解析 / 元数据 / 逐帧合成实验台）：启动时合成一段 160×112、4 帧、loop=2、带注释与 NETSCAPE2.0 扩展的内置动画并写出 `.gif`。`Run All Checks` 依次检查：魔数嗅探、GIF89a 头、逻辑屏幕尺寸、帧数、循环次数、注释、全局调色板、`TotalDelayCs`、逐帧延迟 / 裁剪框 / LZW 负载 / 索引越界、逐帧合成推进、LZW 8-bit 与 3-bit 往返、LZW 非法索引报错、门面函数单图往返、垃圾数据与空缓冲抛 `EGIFError` 等 48 项；`Open GIF...` 可选择任意 GIF 重新解析、显示元数据并预览第 0 帧。内置自测：48 PASS / 0 FAIL。截图：[`screenshots/_001_GIF_InspectorLab.jpg`](screenshots/_001_GIF_InspectorLab.jpg)。
- **`_002_GIF_EncoderLab`**（编码器 / 调色板量化实验台）：内置一张 192×144 的渐变色海报作为源图。`Run All Checks` 依次检查：≤256 色精确调色板无损往返、256 色中位切分量化 PSNR、Floyd–Steinberg 抖动 PSNR、16 色量化、隔行与逐行解码 0 diff、alpha 透明映射、注释扩展、双帧门面调用、以及 nil 栅格 / 尺寸不一致 / 无帧编码三类错误；`Save Source As GIF...` 把源图按当前逻辑编码并保存。内置自测：22 PASS / 0 FAIL。截图：[`screenshots/_002_GIF_EncoderLab.jpg`](screenshots/_002_GIF_EncoderLab.jpg)。
- **`_003_GIF_AnimatorLab`**（动画编码 / 帧优化实验台）：内置 128×96、6 帧的动效片段。`Run All Checks` 依次检查：`OptimizeFrames=True` 相对关闭优化的体积收益、GIF89a 头与画布、帧数、循环次数、总延迟、注释、逐帧逐像素精确回读与延迟保留、delta 裁剪框小于画布、透明索引与 disposal=keep、末帧与首帧不同、关闭优化时每帧为整幅画布、3 帧静态片段退化（1×1 透明帧、体积 < 2500 字节）、`LoopCount<0` 省略 NETSCAPE2.0；`Play Preview` 在右侧预览区定时播放动画；`Save Clip As GIF...` 把当前片段优化后保存。内置自测：21 PASS / 0 FAIL。截图：[`screenshots/_003_GIF_AnimatorLab.jpg`](screenshots/_003_GIF_AnimatorLab.jpg)。

## 构建与运行

演示工程由 `pmmake`（<https://gitee.com/passbyyou888/Z-PasMake>）从 `demo\pmmake.pms` 生成 / 矫正，工程只用相对路径：`OtherUnitFiles = "..;..\..\src;..\..\dep"`，exe 输出到 `demo\Binary\`，中间文件在 `demo\Temp\`（被根目录 `.gitignore` 排除）。仓库已提交生成好的 3 个 `.lpi`；重复运行 `pmmake` 是幂等的。

```bat
pmmake demo\pmmake.pms --dry-run
pmmake demo\pmmake.pms --build --mode=Release
lazbuild demo\_001_GIF_InspectorLab\_001_GIF_InspectorLab.lpi
demo\Binary\_001_GIF_InspectorLab.exe -smoke
```

三台实验台都支持 `-smoke`（或 `--auto`）：无人工干预地跑完整内置自测、写出 `<exe>_run.log` 与 `<exe>_screen.jpg`（截屏先用光栅库存为临时 PNG，再用 `SaveToJpegYCbCrFile` 以质量 50 转成 JPG 并删除临时 PNG），关闭窗体并以自测结果作为退出码（通过为 0）。成功日志末尾会看到 `SUMMARY pass=N fail=0`；任何未捕获异常会记为 `[EXCEPTION]` 并返回退出码 2。三台 exe 均可单独复制到全新空目录运行，生成的 `.gif` / 日志 / 截图都落在 exe 同目录。

## 截图

三张质量 50 的 JPG 截图保存在 `demo\screenshots\`，并在根目录 `README.md` / `README_en.md` 末尾逐张带说明直接展示；这里只给出文件链接，不重复嵌图。

## 说明

- 三台实验台是 LCL 工程，只随 Lazarus / FPC 构建，不是 Delphi VCL 工程。
- 编解码库本身（`src\` + `dep\`）是纯 Pascal 单元，可供 Delphi 工程直接引用（已用 dcc64 / dcc32 验证）；详见根 README 与 `dep\README.md`。
- 重建工程或新增 `.dpr` 工程时，`pmmake.pms` 保留 `kinds = both`，会自动生成对应 `.dproj`。