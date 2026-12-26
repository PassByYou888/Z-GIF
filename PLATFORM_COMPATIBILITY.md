# Z-GIF 平台、编译器与兼容性统一规范

> 适用项目：`Z-GIF`（GitHub：`PassByYou888/Z-GIF`，Gitee：`passbyyou888/Z-GIF`）
> 规范版本：Z 系 Gitee 开源项目《平台与编译器兼容性统一规范》v1.0（2026-12-21）
> 整理日期：2026-12-27；证据来自仓库 `tests/gif_selfcheck.pas` 运行记录（Windows/Linux）、Delphi 控制台校验（dcc64 / dcc32）与三台 demo 的 `-smoke` 运行日志。

## 1. 规范摘要

- 项目定位：Object Pascal 纯 Pascal GIF87a / GIF89a 编解码库（LZW、调色板量化与抖动、动画增量编码、逐帧合成解码、`TMRaster` 光栅门面）
- 实现语言：Object Pascal（纯源码，无内联汇编、无 C 库、无外部 DLL）
- 已验证平台与编译器：Windows x64 FPC 3.2.2（库 + 3 台 LCL demo）、Windows x64 Delphi 37 dcc64 / Win32 dcc32（库 + 控制台校验）、Linux x86_64 FPC 3.2.2（库 + 控制台自检）
- 源码设计或可移植目标：Windows / Linux（FPC、Delphi）同源；其他平台未实测
- 明确不支持或未实测：macOS、ARM、移动端未实测；Linux 上 LCL GUI demo 未构建
- 统一结论：`src\` + `dep\` 在 FPC 3.2.2（Windows x64 / Linux x86_64）与 Delphi 37（Win64 / Win32）均可编译通过；Windows x64 FPC 下自检 41/41 PASS、三台 demo `-smoke` 48 / 22 / 21 PASS；Linux x86_64 FPC 下自检 29 PASS / 0 FAIL；Delphi 下控制台校验 3 PASS / 0 FAIL。

## 2. 兼容性分级图例

- L1 运行级验证：已在目标 OS/CPU 上编译并实际运行测试、演示或自测通过。
- L2 编译级验证：已在目标 OS/CPU 上编译链接通过，但未运行或仅少量运行。
- L3 源码可用、未记录实测：源码或构建脚本面向该目标，但仓库内没有可核实的构建/运行记录；对外不宣称已支持。
- L4 明确不支持/不适用：编译期拒绝、文档明确不支持或不在项目职责范围。

## 3. 已验证环境

- **Windows x64，FPC 3.2.2（Lazarus 4.x Release，2026-12-27）**：`src` + `dep` + `tests` 编译通过；`tests/gif_selfcheck.pas` 41 项全部 PASS（含 `GIF_SAMPLES_DIR` 提供的真实 GIF 样本），0 FAIL，exit 0。`pmmake demo\pmmake.pms --build --mode=Release` 3/3 构建通过；三台 demo `-smoke` 分别 48 / 22 / 21 PASS，0 FAIL，exit 0。LCL demo 控件正文 16pt（`Font.Height = -16`）。
- **Linux x86_64，FPC 3.2.2（2026-12-27，控制台环境）**：`src` + `dep` + `tests` 编译通过（需把 `fpcres` 放入 PATH）；`gif_selfcheck` 29 PASS / 0 FAIL（未设置 `GIF_SAMPLES_DIR`，外部样本 3 项 SKIP），exit 0；生成的 9 个 GIF 输出（单图、alpha、量化、抖动、隔行、注释、优化/未优化动画、相同帧）均能被 Pillow 正常打开，尺寸、帧数、`loop` 次数与预期一致（`t_anim.gif` 96×64 5 帧 loop=3，`t_anim_noopt.gif` 同规格）。未在 Linux 构建 LCL GUI demo。
- **Windows x64 / Win32，Delphi 37（dcc64 / dcc32，2026-12-27）**：`src` + `dep` 直接编译通过（377,322 / 377,323 行编译输出）；控制台校验程序（≤256 色精确调色板单图编码 → 魔数嗅探 → `TGIFInfo` → 逐像素回读）3 PASS / 0 FAIL，exit 0。

## 4. 源码设计目标、未验证平台与不支持项

源码设计或可移植目标：

- 纯 Pascal 实现，不含任何平台专用汇编或 `.obj` 链接单元（`dep/Z.MD5_*.obj` 为 MD5 对象的 Win32/Win64 目标文件，随 `Z.MD5.pas` 链接）；Linux 走 FPC 内置 `{$L}` 适配已实测通过。
- 依赖的光栅库 `TMRaster` 为 32 位 `TRColor` 像素（内存字节序 B、G、R、A，alpha 在高字节）。

未验证或明确不支持：

- macOS、ARM、移动端：未实测，对外不宣称支持。
- Linux 上的 LCL GUI demo：未构建（库与自检已通过）。
- 不是图像查看器或屏幕录制器：只提供编解码库与控制台自检、实验台；不负责播放器、系统托盘、热键与录屏 UI（那是后续上层工具的工作）。

## 5. 编译器、语言模式与构建链

- FPC 3.2.2（`-Mdelphi` 模式，Windows x64 / Linux x86_64）与 Delphi 37（dcc64 / dcc32）共用同一套源码；所有单元带 `{$DEFINE FPC_DELPHI_MODE}` 与 `{$POINTERMATH ON}`，通过 `{$I ..\dep\Z.Define.inc}` 引入平台宏。
- `dep/Z.Define.inc` 已做跨编译器宏适配；`src\` 的 include 指令写为 `..\dep\Z.Define.inc`，按源文件所在目录相对解析。
- 三台 demo 由 pmmake 生成 `.lpi` 并用 lazbuild 构建，只用相对路径（`..;..\..\src;..\..\dep`）；Delphi 侧只验证库与控制台校验，不构建 LCL demo。

## 6. 运行时与外部依赖

- 无外部 FFmpeg 或编解码 DLL；只依赖 RTL 与随仓 `dep/`。
- 内存栅格来自 `Z.MemoryRaster.TMRaster`；demo 的截图转换用 `SaveToJpegYCbCrFile`（JPEG 编码在 `dep/` 中，纯 Pascal）。

## 7. 兼容性边界与已知限制

- GIF 87a / 89a 本地文件与内存流读写；不支持 GIF 以外的格式（PNG/JPEG/WebP/BMP 读写请用 Z-MediaKit 或光栅库自身接口）。
- 解码端支持 disposal 0..3、当地/全局调色板、4-pass 隔行、透明索引、注释与 NETSCAPE2.0 循环扩展；Plain Text Extension 仅安全跳过，不渲染文本。
- 编码端：单帧与多帧 GIF89a；调色板 ≤256 色，精确路径无损、超过预算走 5:5:5 直方图中位切分 + 2 次 Lloyd k-means 精修、可选 Floyd–Steinberg 抖动；`OptimizeFrames` 对连续帧做 delta 裁剪 + 透明索引；alpha `< AlphaThreshold` 映射透明；始终使用 disposal=keep；不写 LCT（每帧共用 GCT）。
- 动画优化对「完全相同帧」退化为 1×1 透明帧，部分播放器对这类帧的延迟处理略有差异，属 GIF 生态常见行为。
- Linux / ARM / 移动端与 Delphi LCL 未验证（见第 4 节）。

## 8. 构建与验证入口

- 仓库根执行 `pmmake demo\pmmake.pms --build --mode=Release` 构建三台 demo；`demo\Binary\<exe>.exe -smoke` 运行自检。
- 控制台自检：见 `tests/README.md`（FPC `-Mdelphi -Fu src -Fu dep`；Linux 需 `fpcres` 在 PATH）。
- Delphi：把 `src` 与 `dep` 加入 `-U` 或 Library Path 即可引用 `GIF` 门面单元。

## 9. 复核记录与维护规则

- 本文件整理日期：2026-12-27。
- 本次整理只记录已实测证据，不把未实测目标写成“已支持”。
- 若在目标平台完成真实运行验证，请补充：OS 与版本、CPU 架构、编译器与版本、构建命令、运行或自测结果、日期，再把相应目标从 L2/L3 上调。
- 新增目标平台、编译器版本或条件编译分支时，须同步更新本文件与 README；若只记录理论可移植性，必须明确标注 L3 而非“已支持”。