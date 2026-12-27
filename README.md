# Z-GIF

> **Z 系开源项目导航**：本项目属于 Z 系开源生态。能力与下载总览 [zpascal.net](https://zpascal.net/) · 桌面工作台 [Z-Studio](https://zpascal.net/zstudio.html) · GitHub 镜像 [GitHub @PassByYou888](https://github.com/PassByYou888/Z-GIF) · 问题反馈 [Issues](https://gitee.com/passbyyou888/Z-GIF/issues)


> **开发理念：以人类为中心，借助 AI 的力量。** 老张的所有项目都坚持这一原则：离开 AI 之后，人类仍然可以胜任并接手现有的开发。例如，你现在使用一个仓库的代码继续开发，可以完全脱离 AI，依靠源码、文档和常规工程流程独立完成；AI 只是加速开发的力量，不是接手项目的门槛。

> 中文版：[README.md](README.md) | English version: [README_en.md](README_en.md)

**一个纯 Pascal 的 GIF87a / GIF89a 编解码库：完整 LZW、调色板量化与抖动、动画增量优化编码、逐帧合成解码（disposal 0..3），像素直接以 `TMRaster` 光栅交互；仓库自带完整的 Z 系基础与光栅库依赖闭包，FPC 3.2.2 与 Delphi 37 双编译器可用，GPL-3.0-or-later 许可证。**

---

## 这个仓库有什么用

- **正规 GIF 解码（GIF87a / GIF89a）**：`TGIFDecoder` 解析完整块结构——文件头、逻辑屏幕描述符与全局调色板、Graphic Control Extension（disposal / 延迟 / 用户输入 / 透明索引）、Comment Extension、Application Extension（NETSCAPE2.0 / ANIMEXTS1.0 循环）、Image Descriptor 与可选局部调色板、4-pass 隔行、数据子块、trailer（0x3B）；Plain Text 与未知扩展安全跳过。`RenderFrame` / `RenderFrameRaster` 按 disposal 0..3 把每一帧合成到逻辑画布并输出 `Z.MemoryRaster.TMRaster`（32 位 RGBA）。`DecodeIndices`、`FrameInfo`、`FramePalette`、`GlobalPalette` 可直接拿调色板索引、裁剪框、延迟、透明标志、LZW 负载等元数据，供分析工具与测试使用。
- **正规 GIF 编码（GIF89a）**：`TGIFEncoder` 接受 `TMRaster` 帧，输出标准 GIF89a 字节流（GCT、GCE、NETSCAPE2.0 循环、可选注释）。调色板流水线分两段：像素色数在预算内走**精确调色板无损路径**（逐像素映射，0 误差）；超过预算则走 5:5:5 RGB 直方图的加权中位切分（最多 `MaxColors` 个盒子）+ 2 次 Lloyd k-means 精修，并通过 32,768 项最近色查找表映射，可选 Floyd–Steinberg 抖动。
- **动画与帧优化**：`OptimizeFrames = True`（默认）时逐帧与上一帧逐像素比较，只写变化外接矩形（delta 裁剪），框内未变化的像素写成透明索引，静态画面几乎不占体积；连续完全相同的帧退化为 1×1 透明帧并保留延迟；alpha 低于 `AlphaThreshold` 映射为透明；`LoopCount = 0` 无限循环、`< 0` 省略 NETSCAPE 扩展（只播一次）；`Interlaced` 可写隔行数据（与逐行解码 0 diff）。
- **独立可控的 LZW**：`GIF.LZW` 实现 LSB-first 变长码（`minCodeSize+1` 到 12 位）、Clear/EOI 保留码、码宽到 2 的幂时切换（early change）、字典满 4096 时清空重来；编码器用固定哈希表做字典、拒绝越界索引，解码器对非法码与损坏流抛 `EGIFError`。没有任何 C 辅助库或查找表文件。
- **门面 API 与光栅库直连**：`GIF` 单元提供`GIFIsGIFFile` / `GIFInfoFromFile` / `GIFFileToRaster` / `GIFFileToRasters` / `RasterToGIFFile` / `RastersToGIFFile` 等一行调用；所有像素只经由 `Z.MemoryRaster.TMRaster` 进出，不需要中间位图格式，可直接复用光栅库的 PNG/JPEG/WEBP 读写、缩放、合成与显示能力。
- **自带依赖闭包，克隆下来就能编**：`src\` 之外只再需要 `dep\`；`dep\` 是 GIF 本体实际引用到的 Z 系基础库与光栅库的完整传递闭包（194 个 `.pas`、105 个 `.inc`、2 个 `.obj`、1 个 `.RES`），不依赖外部 DLL、不联网下载、不要求预装 Z 框架。
- **三台可运行实验台 + 独立控制台自检**：`_001_GIF_InspectorLab`（解析 / 元数据 / 逐帧合成，48 项自测）、`_002_GIF_EncoderLab`（量化 / 抖动 / 透明 / 隔行，22 项自测）、`_003_GIF_AnimatorLab`（动画增量优化 / 播放 / 循环 / 注释，21 项自测）；`tests\gif_selfcheck.pas` 不依赖 LCL，Windows 41 项、Linux 29 项全部通过。三台 demo 均为 Lazarus / FPC LCL 工程，`-smoke` 全部 PASS、退出码 0。

### 适用场景

- 需要在 FPC / Lazarus 或 Delphi 工程里嵌入一个源码可控的 GIF 编码器或解码器的桌面工具、截图 / 录屏工具、表情 / 表情包工具与批处理程序。
- 只要纯源码 GIF 读写，不想为这一项能力引入 FFmpeg、C 库、`giflib` 或外部 DLL 的项目。
- 想直接把 GIF 帧接到 `TMRaster` 光栅栈做缩放、合成、显示或转码的实验、教学与上层应用。
- 想研究或改造 GIF LZW、调色板量化、帧增量优化算法的开发者（5 个单元职责清晰、注释完整）。

如果要处理 PNG / JPEG / WebP、H.264 / H.265 视频、容器封装、播放器或流媒体，请使用 [Z-MediaKit](https://gitee.com/passbyyou888/Z-MediaKit) 或光栅库自身接口；本仓库只负责 GIF 编解码，可作为它们的底层 GIF 组件。

---

## 最小使用方式

```pascal
uses
  SysUtils, Z.MemoryRaster, GIF;

var
  R, F: TMRaster;
begin
  // 单图：栅格 → GIF 文件（自动选择精确调色板或量化）
  R := TMRaster.Create;
  try
    R.LoadFromFile('poster.png');           // 或 R.SetSize 后自行画像素
    RasterToGIFFile('poster.gif', R, False); // 第三个参数：是否 Floyd–Steinberg 抖动
  finally
    DisposeObject(R);
  end;

  // 解码第一帧为 TMRaster（调用方负责 DisposeObject）
  F := GIFFileToRaster('poster.gif', 0);
  try
    F.SaveToPNGFile('poster_frame0.png');
  finally
    DisposeObject(F);
  end;
end;
```

```pascal
uses
  SysUtils, Z.Core, Z.MemoryRaster, GIF.Types, GIF.Decoder, GIF.Encoder;

var
  Enc: TGIFEncoder;
  opt: TGIFEncoderOptions;
  Dec: TGIFDecoder;
  Frame: TMRaster;
  i: Integer;
begin
  // 动画：逐帧 AddFrame，再保存
  Enc := TGIFEncoder.Create;
  try
    opt := Enc.Options;
    opt.MaxColors := 256;
    opt.Dither := False;
    opt.OptimizeFrames := True;   // delta 裁剪 + 透明索引
    opt.LoopCount := 0;           // 0 = 无限循环；<0 = 只播一次
    opt.Comment := 'made with Z-GIF';
    Enc.Options := opt;
    // 每一帧都是与首帧同尺寸的完整栅格；ADelayCs 单位为 1/100 秒
    // Enc.AddFrame(Frame0, 8);
    // Enc.AddFrame(Frame1, 8);
    Enc.SaveToFile('anim.gif');
  finally
    DisposeObject(Enc);
  end;

  // 随机访问解码：按需合成任意帧
  Dec := TGIFDecoder.Create;
  try
    Dec.LoadFromFile('anim.gif');
    Writeln(Dec.FrameCount, ' frames, loop=', Dec.LoopCount,
      ', total delay=', Dec.Info.TotalDelayCs, ' cs');
    for i := 0 to Dec.FrameCount - 1 do
      begin
        Frame := Dec.RenderFrameRaster(i);  // 新栅格，调用方 DisposeObject
        try
          // 使用 Frame ...
        finally
          DisposeObject(Frame);
        end;
      end;
  finally
    DisposeObject(Dec);
  end;
end;
```

更完整的字段与行为说明见 `src\GIF.Types.pas`、`src\GIF.LZW.pas`、`src\GIF.Decoder.pas`、`src\GIF.Encoder.pas`、`src\GIF.pas` 头部注释，以及三台实验台窗口内的 PURPOSE / CLICK PATH 说明与日志面板。

### 构建与演示

演示工程文件由 `pmmake`（Pascal Make / Z-PasMake：<https://gitee.com/passbyyou888/Z-PasMake>）生成，工程路径全部为相对路径：`OtherUnitFiles = "..;..\..\src;..\..\dep"`，exe 输出到 `demo\Binary\`，中间文件在 `demo\Temp\`（均被 `.gitignore` 排除）。

```bat
pmmake demo\pmmake.pms --build --mode=Release
lazbuild demo\_001_GIF_InspectorLab\_001_GIF_InspectorLab.lpi
demo\Binary\_001_GIF_InspectorLab.exe -smoke
```

三台实验台都支持 `-smoke`（或 `--auto`）：执行完整自测、保存 `<exe>_screen.jpg` 与 `<exe>_run.log`、关闭窗口并以自测结果作为退出码（通过为 0）：

- `_001_GIF_InspectorLab.exe -smoke`：解析 / 元数据 / 逐帧合成综合台，48 项 PASS / 0 FAIL。
- `_002_GIF_EncoderLab.exe -smoke`：编码器 / 调色板量化实验台，22 项 PASS / 0 FAIL。
- `_003_GIF_AnimatorLab.exe -smoke`：动画编码 / 帧优化实验台，21 项 PASS / 0 FAIL。

当前仓库只有 3 个 Lazarus `.lpr`，因此 `demo\pmmake.pms` 生成 3 个 `.lpi`，暂无 `.dproj`（脚本保留 `kinds = both`，以后新增 `.dpr` 工程会自动生成对应 `.dproj`）。演示代码是 LCL 工程，只随 Lazarus / FPC 构建；`src\` + `dep\` 本身是纯 Pascal 单元，可供 Delphi 工程直接引用（已用 dcc64 / dcc32 验证）。

控制台自检不依赖 LCL，详见 [`tests/README.md`](tests/README.md)：

```bat
fpc -Mdelphi -Fu src -Fu dep -FU build\units -FE build\out tests\gif_selfcheck.pas
build\out\gif_selfcheck.exe build\out
```

---

## 项目状态与边界

- **核心能力**：✅ GIF87a / GIF89a 解码（完整块结构、disposal 0..3、局部/全局调色板、4-pass 隔行、透明、注释、NETSCAPE2.0 循环、逐帧合成）；✅ GIF89a 编码（精确调色板无损 / 中位切分 + k-means 量化、Floyd–Steinberg 抖动、隔行、alpha 透明、注释、循环、`OptimizeFrames` delta 裁剪与相同帧退化）；✅ 独立 `GIF.LZW` 编解码；✅ `GIF` 门面 API；✅ 三台 LCL 实验台 + 无界面控制台自检。
- **编译器与平台验证**：✅ **Windows x64，FPC 3.2.2**：`src` + `dep` + `tests` 编译通过，`gif_selfcheck` 41 项全部 PASS（含 `GIF_SAMPLES_DIR` 外部真实样本），0 FAIL，exit 0；`pmmake --build --mode=Release` 3/3 通过；三台 `-smoke` 48 / 22 / 21 PASS，0 FAIL，exit 0。✅ **Linux x86_64，FPC 3.2.2**：`src` + `dep` 编译通过（需 `fpcres` 在 PATH），`gif_selfcheck` 29 PASS / 0 FAIL（未设外部样本，3 项 SKIP），exit 0；生成的 9 个 GIF 输出经 Pillow 打开校验，尺寸 / 帧数 / 循环次数一致；LCL GUI demo 未在 Linux 构建。✅ **Delphi 37（dcc64 与 dcc32）**：`src` + `dep` 编译通过，`gif_selfcheck` 29 PASS / 0 FAIL / 3 SKIP，exit 0；控制台校验（精确调色板单图编码 → 嗅探 → `TGIFInfo` → 逐像素回读）3 PASS / 0 FAIL，exit 0。✅ **多平台编译矩阵（库级）**：FPC 3.2.2 Win32（`-Pi386 -Twin32`）编译并运行 `gif_selfcheck` 29 PASS / 0 FAIL / 3 SKIP；FPC 3.3.1 交叉编译 FreeBSD x86_64、macOS x86_64、macOS arm64 编译链接通过（L2，未在目标系统运行）；Linux x86_64 见上。⚠️ 移动端（Android / iOS）未实测，需自行验证。详见 [`PLATFORM_COMPATIBILITY.md`](PLATFORM_COMPATIBILITY.md)。
- **能力边界**：只处理 GIF；不是播放器或录屏器，不提供系统托盘、全局热键、屏幕采集 UI。解码端 Plain Text Extension 仅跳过不渲染；编码端每帧共用同一张全局调色板（不写 LCT），动画固定 disposal=1（keep），透明仅由 alpha 阈值决定。GIF 仅有 256 色与 1 位透明度，真彩照片类素材会有可见量化误差（PSNR 实测 256 色约 35 dB、抖动约 33 dB、16 色约 21 dB）。极端大尺寸/上千帧的动画在纯 Pascal 下编码速度需实测；不提供多线程编码。
- **命名与依赖**：GIF 本体单元统一为 `GIF.*`（`GIF.Types` / `GIF.LZW` / `GIF.Decoder` / `GIF.Encoder` / `GIF`），以 `src\` 为唯一源码目录；`dep\` 是保留 `Z.*` 原名的 Z 系基础与光栅库闭包，不擅自剥离或改名。
- **许可证提示**：原创代码、demo 与文档按 GPL-3.0-or-later 发布；`dep\` 中第三方组件保留各自原许可，已登记在 [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) 与 `LICENSES/`，详见下文与 [`LICENSE`](LICENSE)。

---

## 算法、著作权、专利与许可说明

> 本节不是法律意见。商业使用请结合所在法域咨询专业律师。

- **著作权与许可**：本仓库的原创代码（`src\`、`demo\`、`tests\`）与文档由作者（老张 / PassByYou888）编写或整理，按根目录 [`LICENSE`](LICENSE) 的 **GNU General Public License v3.0 or later** 发布（Copyright (C) 2026 老张）。`src\` 的 5 个 GIF 单元是纯 Pascal 原创实现，不含 FFmpeg、giflib、Fev 等上游代码。GPLv3 要求分发（包括二进制分发）时提供对应源码并沿用 GPLv3 许可。
- **随仓库附带的第三方组件**：`dep\` 中除作者编写的 Z 系适配单元外，还包含 AGG 2.4 / AggPasMod（AGG 2.4 Public License）、IJG JPEG（IJG License，Thomas G. Lane）、pascal_jls（MIT）、CharLS 参考（BSD-3-Clause）、libwebp 派生（BSD-3-Clause，Google）、JsonDataObjects（MIT，Andreas Hausladen）、mbed TLS Blowfish（Apache-2.0，ARM Limited）、MD5 汇编（Peter Sawatzki / Maxim Masiutin，MPL-2.0 或 LGPL-3.0-or-later）、Serpent 参考实现（上游未附明确许可，列为残余风险）、Google Snappy 算法实现（BSD-3-Clause）；`Z.AES.pas` 与 `Z.Int128.pas` 仍带有 EldoS / Alexander Ionov 与 eStreamSoftware/delphi-int128 的历史来源注释，应按原归属保留并复核其许可。第三方组件的版权与许可仍归各自权利人；完整登记见 [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) 与 [`LICENSES/`](LICENSES/README.md)，商业分发前请自行核对并补齐相应许可文本。
- **格式与实现**：实现的是 GIF87a / GIF89a 格式（CompuServe 公开规范）的文件读写与 LZW 压缩流。规范文本本身受著作权保护，本仓库未附带规范文本；源码中的码宽规则、块标识与扩展结构为互操作所需的公开定义。
- **算法**：LZW 压缩、中位切分量化、Lloyd k-means 迭代、Floyd–Steinberg 抖动、delta 裁剪与索引透明均为公开的数学与工程方法；著作权保护具体代码表达，不延及抽象算法或格式思想，不同法域认定不同。
- **专利**：GIF 的核心 LZW 压缩专利（美国 1985 年授权）已于 2004 年到期；其它国家/地区的状况以及是否存在后续专利，作者未做检索或 FTO 分析，也不提供任何专利许可（GPLv3 仅涉及代码著作权）。商业发布前请自行检索或咨询律师。
- **名称与标识**：`Z-GIF`、`GIF`、`GIF87a`、`GIF89a`、`NETSCAPE2.0` 等名称仅用于说明格式兼容性，不代表 CompuServe 或任何权利人的官方认证、赞助或背书。
- **无担保**：本项目按“现状”提供，不提供任何明示或暗示担保，使用风险由使用者自行承担，详见 [`LICENSE`](LICENSE)。

---

## 许可证

**GPL-3.0-or-later** —— 可自由使用、复制、修改、分发，分发衍生作品或二进制时须沿用 GPLv3 并提供对应源码，同时保留版权与许可声明。全文见 [`LICENSE`](LICENSE)，许可汇总见 [`LICENSE_OVERVIEW.md`](LICENSE_OVERVIEW.md)。

---

## 依赖与仓库结构

- `src\` —— GIF 本体（5 个 `.pas`）：`GIF.Types.pas`（共享类型、记录与字节/调色板辅助）、`GIF.LZW.pas`（LZW 编解码）、`GIF.Decoder.pas`（解析与逐帧合成）、`GIF.Encoder.pas`（量化与 GIF89a 写出）、`GIF.pas`（门面 API）。
- `dep\` —— 依赖闭包（304 个文件）：194 个 `.pas`、105 个 `.inc`、2 个 `.obj`（`Z.MD5_32.obj` / `Z.MD5_64.obj`）、1 个 `MemoryRaster_DefaultFont.RES`，以及 `README.md` / `README_en.md`。
- `demo\` —— 三台 Lazarus/FPC 实验台（`_001_GIF_InspectorLab`、`_002_GIF_EncoderLab`、`_003_GIF_AnimatorLab`）、共享外壳 `_common\GIFDemoBase.pas/.lfm` 与 `GIFDemoMedia.pas`、`pmmake.pms` 与 `screenshots\` 截图目录。
- `tests\` —— 控制台自检 `gif_selfcheck.pas` 与说明 [`tests/README.md`](tests/README.md)。
- `source-data\` —— CodeBuilder 导出配置与 PRU 改名任务单（[`source-data/README.md`](source-data/README.md)）。
- 根目录 —— `README.md`、`README_en.md`、`llms.txt`、`LICENSE`、`LICENSE_OVERVIEW.md`、`THIRD_PARTY_NOTICES.md`、`PLATFORM_COMPATIBILITY.md`、`LICENSES\`、`.gitignore`。

**为什么需要 `dep\`**：`src\` 的 Decoder / Encoder / 门面直接面对 `TMRaster` 与 `TRColor`，依赖光栅库 `Z.MemoryRaster` 做像素承载与 PNG/JPEG 转换（demo 截图即由光栅库转码）；光栅库又依赖 `Z.Core`、`Z.PascalStrings`、`Z.UnicodeMixedLib`、`Z.MemoryStream`、`Z.Geometry2D/3D`、`Z.Status`、`Z.Agg` 等 Z 系基础与矢量单元。`dep\` 是按编译期真实引用关系算出的传递闭包，已包含这些单元、它们引用的 `.inc`、MD5 对象文件与内置字体资源（`Z.MemoryRaster.Font.inc` 通过 `{$RESOURCE}` 引用）。详见 [`dep/README.md`](dep/README.md)。

**编译路径**：把 `src\` 与 `dep\` 同时加入单元搜索路径即可（Lazarus 的 `OtherUnitFiles` / 命令行 `-Fu`，Delphi 的 Library Path 或 `-U`）；`{$I ..\dep\Z.Define.inc}` 等 include 指令按源文件所在目录相对解析，不需要额外 include 搜索路径。`GIF.Types.pas` 是其余单元共享的类型基础，`GIF.pas` 门面已在内部 `uses` 全部四个底层单元。

---

## 相关项目：Z 系音视频技术体系

Z 系音视频技术体系由**音视频应用框架**、**基础视频支持库**、**基础图像支持库**和**基础音频支持库**组成。各仓库之间**没有强制代码依赖**，都能单独复制使用；但在技术体系上它们同属一个整体，由上层应用框架把编解码库集结成一套完整的纯 Pascal 媒体栈。

- **音视频应用框架（上层，集结编解码库）**
  - **[Z-MediaKit](https://gitee.com/passbyyou888/Z-MediaKit)** —— 纯 Pascal 音视频容器、播放与流媒体框架：原生完成 MP4 / MKV / FLAC 的封装与解封装，调度 H.264 / H.265 视频编解码与 MP3 / AAC / FLAC / Opus 音频编解码（在 `dep/` 中以 `Z.*` 原名随库提供），并已把本仓库的 GIF 编解码以 `Z.MediaKit.GIF.*` 形态接入统一格式中心（`ckGIF` / `mffGIF`），支持 RTSP / RTMP 推流拉流和以音频为主时钟的原生播放器。
  - **[MiniAudioPortPascal](https://gitee.com/passbyyou888/MiniAudioPortPascal)** —— 应用级 Pascal 音频框架：把 MP3 / AAC / FLAC / Opus 四个基础音频编解码库（以 `MA.MP3.*` / `MA.AAC.*` / `MA.FLAC.*` / `MA.Opus.*` 形态）连同 MiniAudio 引擎、播放与采集、混音和空间音效集结为一套统一的 `MA.*` 音频栈。
- **基础视频支持库（视频编解码，独立仓库）**
  - **[Z-H264](https://gitee.com/passbyyou888/Z-H264)** —— 纯 Pascal H.264 Baseline 编解码库：Annex-B 裸流读写门面、片级并行多线程编码、多线程解码、Win64 x64 SIMD，GPL-3.0-or-later。
  - **[Z-H265](https://gitee.com/passbyyou888/Z-H265)** —— 纯 Pascal H.265/HEVC 帧内 IRAP 编解码库：Annex-B 裸流读写门面、16x16 CTB 帧内编码与解码、片级并行多线程和帧级批解码、Win64 x64 SIMD，GPL-3.0-or-later。
- **基础图像支持库（动图 / 图像编解码，独立仓库）**
  - **[Z-GIF](https://gitee.com/passbyyou888/Z-GIF)**（本仓库）—— 纯 Pascal GIF87a / GIF89a 编解码库：LZW、精确调色板与量化、抖动、动画增量优化、逐帧合成、`TMRaster` 光栅门面，GPL-3.0-or-later。
- **基础音频支持库（音频编解码，四个库互不依赖）**
  - **[Z-MP3](https://gitee.com/passbyyou888/Z-MP3)** —— 独立的纯 Pascal MP3 编解码库（MPEG-1 Layer III 编码器 + 解码器，支持 WAV / ID3 / Xing-LAME）。
  - **[Z-AAC](https://gitee.com/passbyyou888/Z-AAC)** —— 独立的纯 Pascal AAC-LC 编解码库（支持 ADTS / M4A / WAV 读写）。
  - **[Z-Flac](https://gitee.com/passbyyou888/Z-Flac)** —— 独立的纯 Pascal 原生 FLAC 编解码库。
  - **[Z-Opus](https://gitee.com/passbyyou888/Z-Opus)** —— 独立的纯 Pascal Opus（CELT-only）与 Ogg Opus 编解码库。
- **构建工具**：**[Z-PasMake / pmmake](https://gitee.com/passbyyou888/Z-PasMake)** —— 上述仓库的演示工程统一由 pmmake 生成与构建。

**本仓库在体系中的位置**：本仓库（Z-GIF）是**基础图像支持库**，只负责 GIF 编解码，不强制依赖其他编解码仓库；与 Z-H264、Z-H265 等基础视频支持库并列，共享同一套 Z 系基础库与光栅库依赖闭包。需要容器封装、播放、推流或音视频合流时用 [Z-MediaKit](https://gitee.com/passbyyou888/Z-MediaKit)（其 GIF 支持直接来自与本仓库同一血统的 `Z.MediaKit.GIF.*` 单元，已集成进格式中心）；音频侧由四个**基础音频支持库**（[Z-MP3](https://gitee.com/passbyyou888/Z-MP3)、[Z-AAC](https://gitee.com/passbyyou888/Z-AAC)、[Z-Flac](https://gitee.com/passbyyou888/Z-Flac)、[Z-Opus](https://gitee.com/passbyyou888/Z-Opus)）和音频应用框架 [MiniAudioPortPascal](https://gitee.com/passbyyou888/MiniAudioPortPascal) 承担，并与本仓库在 Z-MediaKit 中汇合。

---

## 技术体系构成

按项目源码文件归类：

- GIF 动图编解码体系（S13）
- 渲染与图形体系（S09）
- 基础库体系（S01）

---

## 代码量统计

- 代码行（非空、非注释）：222,674 行
- 物理行：288,881 行
- 代码文件：313 个
- 语言构成：Pascal 222,674 行（100%）
- 分量统计（代码行）：`src\` 2,640 行（5 个文件）；`demo\` 1,712 行（8 个 `.pas` / `.lpr` 文件）；`tests\` 615 行（1 个文件）；`dep\` 217,707 行（299 个 `.pas` / `.inc` 文件）。
- 统计口径：代码行为非空且非注释行，不统计二进制、窗体（`.lfm`）与工程描述文件（`.lpi` / `.pms`）与文档。

---

## AI 重生成成本假设估算

> 说明：本仓库代码不一定是全部由 AI 生成，很多可能由人工编写；以下仅为“如果本项目全部代码由 AI 从零重新生成”的假设性估算，不代表实际发生费用。价格按 2026 年 12 月 API 标价（1 美元 ≈ 7.1 元人民币）；假设白天工作（不使用 DeepSeek 夜间空闲折扣），按统计学估算，平均每个项目会失败 3 次以上；这里按 3 次失败保守计算（1 次成功 + 3 次失败重试，共 4 次尝试），每轮尝试按源码 token 的输入 5 倍、输出 2 倍计算，不含缓存与 Batch 折扣。
>
> 所有项目都不是凭空造出来的，而是在反反复复的失败、跌倒与重试中不断尝试做出来的，这也是 AI 智能体开发项目的常态。在智能体与 AI 时代普及之前，作者经常推翻自己的设计与架构；每一次推翻都是一次进步，每一次推翻也都是从头再来。大家可以从 ZServer4D，以及从 ZNet 到 ZNetV2 等项目的演进中看到这种蛛丝马迹。

- 源码规模：约 2,617,001 tokens（按 3.34 字符/token 抽样换算）
- 假设 token 消耗：输入约 52,340,035 tokens、输出约 20,936,014 tokens
- DeepSeek（deepseek-v4-pro 白天价）：约 ¥1,036（$146）
- Claude（Claude Sonnet 5.5/5.6）：约 ¥2,229（$314）
- GPT（GPT-6.2 Sol）：约 ¥2,229（$314）

---

## 全部 Demo 界面截图

以下截图来自三台 Lazarus / FPC 实验台的 `-smoke` 自测运行，已用仓库配套光栅库（MemoryRaster）转为质量 50 的 JPG，保存在 `demo\screenshots\`。

**_001_GIF_InspectorLab**：GIF 解析 / 元数据 / 逐帧合成实验台，启动即生成内置 4 帧动画，`Run All Checks` 跑 48 项自测，`Open GIF...` 打开任意 GIF 解析并预览。

![](demo/screenshots/_001_GIF_InspectorLab.jpg)

**_002_GIF_EncoderLab**：GIF 编码器 / 调色板量化实验台，验证精确调色板无损、256 色量化、抖动、16 色、隔行、alpha 透明、注释与错误处理共 22 项自测，`Save Source As GIF...` 保存当前编码结果。

![](demo/screenshots/_002_GIF_EncoderLab.jpg)

**_003_GIF_AnimatorLab**：GIF 动画编码 / 帧优化实验台，验证增量优化体积收益、逐帧精确回读、delta 裁剪、透明索引、静态片段退化与循环控制共 21 项自测，`Play Preview` 播放动画，`Save Clip As GIF...` 保存片段。

![](demo/screenshots/_003_GIF_AnimatorLab.jpg)

---

## 授权与法律风险自评清单

> 本清单为工程自评，不构成法律意见，也不构成权利无瑕疵担保；使用或分发前请阅读根 `LICENSE`、`THIRD_PARTY_NOTICES.md` 与 `LICENSES/`。

- **根许可**：GPL-3.0-or-later（见根目录 `LICENSE`）；`dep\` 中第三方组件保留其原许可，已登记在 `THIRD_PARTY_NOTICES.md` 与 `LICENSES/`。
- **源码再分发**：保留根 `LICENSE`、版权声明、源文件头归属与第三方许可提示；修改第三方文件须保留原声明并注明修改。
- **二进制与模型分发**：随包附带本仓库的许可与第三方声明；若 Release 附件包含第三方库或二进制资源，按上游要求附带其许可全文与归属。
- **商业/闭源分发**：GPL 代码及其衍生作品不得改为闭源专有许可；须按 GPL 提供对应源码并保留归属。第三方组件须逐项核对兼容性；未完成的以替换或取得授权为准。`dep\` 中 Serpent 参考实现许可未决，商业分发前建议替换或取得授权。
- **专利与标准**：仓库许可不授予专利许可；GIF / LZW 相关专利多数已到期，但具体地区与后续专利请自行做 FTO 评估。
- **无担保**：软件按“现状”提供，不附带适销性、特定用途适用性或不侵权担保，使用风险自担。
- **结论**：如不能接受上述任一残余风险，请先替换相关组件、取得授权或停止使用/分发。

## 关于作者

**老张（QQ: 600585）**

把 Z 系里积累的纯 Pascal GIF 编解码器、LZW、调色板量化、动画增量优化与实验台整理成一个自足仓库：不剥离 Z 系基础与光栅库依赖，克隆下来就能编译、运行、改参数。

欢迎提 Issue、PR 或直接拿去集成。采用前请务必自行编译并验证你的实际场景；涉及第三方组件与 GIF 专利时请遵守 GPLv3 与当地法律要求。

**2026**，持续维护中。