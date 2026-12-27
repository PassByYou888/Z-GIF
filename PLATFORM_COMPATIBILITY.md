# Z-GIF 平台、编译器与兼容性统一规范

> 适用项目：`Z-GIF`（GitHub：`PassByYou888/Z-GIF`，Gitee：`passbyyou888/Z-GIF`）
> 规范版本：Z 系 Gitee 开源项目《平台与编译器兼容性统一规范》v1.0（2026-12-21）
> 整理日期：2026-12-27；证据来自多平台编译矩阵（Delphi 37 dcc64/dcc32、FPC 3.2.2 Win64/Win32/Linux、FPC 3.3.1 交叉编译 FreeBSD / macOS x86_64 / macOS arm64）、仓库 `tests/gif_selfcheck.pas` 运行记录（Windows / Linux）、Delphi 控制台校验与三台 demo 的 `-smoke` 运行日志。

## 1. 规范摘要

- 项目定位：Object Pascal 纯 Pascal GIF87a / GIF89a 编解码库（LZW、调色板量化与抖动、动画增量编码、逐帧合成解码、`TMRaster` 光栅门面）
- 实现语言：Object Pascal（纯源码，无内联汇编、无 C 库、无外部 DLL）
- 已验证平台与编译器：
  - 运行级（L1）：Windows x64 FPC 3.2.2（库 + 3 台 LCL demo + `gif_selfcheck`）、Windows x64 / Win32 Delphi 37（dcc64 / dcc32，库 + `gif_selfcheck` + 控制台校验）、Windows Win32 FPC 3.2.2（库 + `gif_selfcheck`）、Linux x86_64 FPC 3.2.2（库 + `gif_selfcheck`）
  - 编译链接级（L2）：FreeBSD x86_64、macOS x86_64、macOS arm64（FPC 3.3.1 交叉编译，产出可执行文件，未在目标系统运行）
- 源码设计或可移植目标：Windows / Linux / FreeBSD / macOS（FPC、Delphi）同源
- 明确不支持或未实测：移动端（Android / iOS）未实测；Linux 上 LCL GUI demo 未构建
- 统一结论：`src\` + `dep\` + `tests\gif_selfcheck.pas` 在 Delphi 37（Win64 / Win32）与 FPC 3.2.2（Win64 / Win32 / Linux x86_64）上编译通过并实测 29 PASS / 0 FAIL / 3 SKIP（外部样本）；在 FPC 3.3.1 交叉编译器上完成 FreeBSD x86_64、macOS x86_64、macOS arm64 的编译与链接（产出对应 ELF / Mach-O 可执行文件，未运行）；Windows x64 FPC 下带外部样本的完整自检 41/41 PASS、三台 demo `-smoke` 48 / 22 / 21 PASS；Linux 下自检 29 PASS / 0 FAIL。

## 2. 兼容性分级图例

- L1 运行级验证：已在目标 OS/CPU 上编译并实际运行测试、演示或自测通过。
- L2 编译级验证：已在目标 OS/CPU 上编译链接通过，但未运行或仅少量运行。
- L3 源码可用、未记录实测：源码或构建脚本面向该目标，但仓库内没有可核实的构建/运行记录；对外不宣称已支持。
- L4 明确不支持/不适用：编译期拒绝、文档明确不支持或不在项目职责范围。

## 3. 已验证环境

### 3.1 多平台编译矩阵（2026-12-27，同一提交 `src\` + `dep\` + `tests\gif_selfcheck.pas`）

| 目标平台 | 编译器 | 级别 | 编译（链接）结果 | 运行结果 |
| --- | --- | --- | --- | --- |
| Windows x64 | FPC 3.2.2（Lazarus 4.x） | L1 | 通过 | 41 PASS / 0 FAIL（含 `GIF_SAMPLES_DIR` 外部样本）；另本轮无样本复跑 29 PASS / 3 SKIP |
| Windows x86（Win32） | FPC 3.2.2（`-Pi386 -Twin32`） | L1 | 通过 | `gif_selfcheck` 29 PASS / 0 FAIL / 3 SKIP，exit 0 |
| Windows x64 | Delphi 37 `dcc64` | L1 | 通过（377,953 行编译输出） | `gif_selfcheck` 29 PASS / 0 FAIL / 3 SKIP，exit 0 |
| Windows x86（Win32） | Delphi 37 `dcc32` | L1 | 通过（377,953 行编译输出） | `gif_selfcheck` 29 PASS / 0 FAIL / 3 SKIP，exit 0 |
| Linux x86_64 | FPC 3.2.2 | L1 | 通过（397 个单元，17 s） | `gif_selfcheck` 29 PASS / 0 FAIL / 3 SKIP，exit 0；生成的 9 个 GIF 输出经 Pillow 校验 |
| FreeBSD x86_64 | FPC 3.3.1 交叉编译器 | L2 | 通过，产出 ELF 64-bit FreeBSD x86-64 可执行文件 | 目标系统未运行 |
| macOS x86_64 | FPC 3.3.1 交叉编译器（ld64.lld 链接） | L2 | 通过，产出 Mach-O 64-bit x86_64 可执行文件 | 目标系统未运行 |
| macOS arm64 | FPC 3.3.1 交叉编译器（`ppcrossa64` + ld64.lld） | L2 | 通过，产出 Mach-O 64-bit arm64 可执行文件 | 目标系统未运行（链接时仅有 SDK 版本号高于目标最低版本的告警） |

说明：

- 运行级验证的 Windows 侧全部在 Windows x64 主机上完成（Delphi 37 与 FPC 3.2.2）；Linux 侧在 Linux x86_64 主机完成；FreeBSD / macOS 由同一台 Linux x86_64 主机上的 FPC 3.3.1 交叉编译器编译链接，仅验证“能编能链”，不在本文档宣称已运行。
- `gif_selfcheck` 的 3 项 SKIP 为未设置 `GIF_SAMPLES_DIR` 时的外部真实样本项，属预期行为。
- 交叉编译时 `dep/` 中 `Z.MD5_*.obj` 为 Win32/Win64 目标文件，非 Windows 目标走 `Z.MD5.pas` 的纯 Pascal 分支，无需替换源文件。

### 3.2 补充记录

- **Windows x64，FPC 3.2.2（Lazarus 4.x Release，2026-12-27）**：`src` + `dep` + `tests` 编译通过；`tests/gif_selfcheck.pas` 41 项全部 PASS（含 `GIF_SAMPLES_DIR` 提供的真实 GIF 样本），0 FAIL，exit 0。`pmmake demo\pmmake.pms --build --mode=Release` 3/3 构建通过；三台 demo `-smoke` 分别 48 / 22 / 21 PASS，0 FAIL，exit 0。LCL demo 控件正文 16pt（`Font.Height = -16`）。
- **Linux x86_64，FPC 3.2.2（2026-12-27，控制台环境）**：`src` + `dep` + `tests` 编译通过（需把 `fpcres` 放入 PATH）；`gif_selfcheck` 29 PASS / 0 FAIL（未设置 `GIF_SAMPLES_DIR`，外部样本 3 项 SKIP），exit 0；生成的 9 个 GIF 输出（单图、alpha、量化、抖动、隔行、注释、优化/未优化动画、相同帧）均能被 Pillow 正常打开，尺寸、帧数、`loop` 次数与预期一致（`t_anim.gif` 96×64 5 帧 loop=3，`t_anim_noopt.gif` 同规格）。未在 Linux 构建 LCL GUI demo。
- **Windows x64 / Win32，Delphi 37（dcc64 / dcc32，2026-12-27）**：`src` + `dep` 直接编译通过（需把 Delphi RTL 的 `lib\Win64\release`（或 `lib\Win32\release`）加入 `-U`，并带 `-NS'System;Xml;Data;Datasnap;Web;Soap;Vcl;Winapi;System.Win'`）；`gif_selfcheck` 29 PASS / 0 FAIL / 3 SKIP，exit 0；控制台校验程序（≤256 色精确调色板单图编码 → 魔数嗅探 → `TGIFInfo` → 逐像素回读）3 PASS / 0 FAIL，exit 0。

## 4. 源码设计目标、未验证平台与不支持项

源码设计或可移植目标：

- 纯 Pascal 实现，不含任何平台专用汇编或 `.obj` 链接单元（`dep/Z.MD5_*.obj` 为 MD5 对象的 Win32/Win64 目标文件，随 `Z.MD5.pas` 链接）；Linux / FreeBSD / macOS 走 FPC 内置 `{$L}` 适配与纯 Pascal 分支，已实测可编译链接。
- 依赖的光栅库 `TMRaster` 为 32 位 `TRColor` 像素（内存字节序 B、G、R、A，alpha 在高字节）。

未验证或明确不支持：

- 移动端（Android / iOS）：未实测，对外不宣称支持。
- macOS / FreeBSD：编译链接级（L2）已通过，未在目标系统运行测试，对外不宣称“已运行验证”。
- Linux 上的 LCL GUI demo：未构建（库与自检已通过）。
- 不是图像查看器或屏幕录制器：只提供编解码库与控制台自检、实验台；不负责播放器、系统托盘、热键与录屏 UI（那是后续上层工具的工作）。

## 5. 编译器、语言模式与构建链

- FPC 3.2.2（`-Mdelphi` 模式，Windows x64 / Win32、Linux x86_64）、FPC 3.3.1 交叉编译器（FreeBSD x86_64、macOS x86_64 / arm64）与 Delphi 37（dcc64 / dcc32）共用同一套源码；所有单元带 `{$DEFINE FPC_DELPHI_MODE}` 与 `{$POINTERMATH ON}`，通过 `{$I ..\dep\Z.Define.inc}` 引入平台宏。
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
- Linux 上的 LCL GUI demo、移动端与 Delphi LCL 未验证（见第 4 节）。

## 8. 构建与验证入口

- 仓库根执行 `pmmake demo\pmmake.pms --build --mode=Release` 构建三台 demo；`demo\Binary\<exe>.exe -smoke` 运行自检。
- 控制台自检：见 `tests/README.md`（FPC `-Mdelphi -Fu src -Fu dep`；Linux 需 `fpcres` 在 PATH）。
- Delphi：把 `src`、`dep` 以及 Delphi RTL 的 `lib\Win64\release`（或 `lib\Win32\release`）加入 `-U`，并加 `-NS'System;Xml;Data;Datasnap;Web;Soap;Vcl;Winapi;System.Win'`，即可编译 `tests\gif_selfcheck.pas` 或引用 `GIF` 门面单元。
- 交叉编译：FreeBSD x86_64 用 `ppcrossx64 -Tfreebsd`（需 `-XPx86_64-freebsd-`、目标 binutils 与 sysroot）；macOS 用 `ppcrossx64 / ppcrossa64 -Tdarwin`（需 SDK sysroot 与 ld64）。仅编译链接，不在目标系统运行。

## 9. 复核记录与维护规则

- 本文件整理日期：2026-12-27（多平台编译矩阵更新）。
- 本次整理只记录已实测证据，不把未实测目标写成“已支持”。
- 若在目标平台完成真实运行验证，请补充：OS 与版本、CPU 架构、编译器与版本、构建命令、运行或自测结果、日期，再把相应目标从 L2/L3 上调。
- 新增目标平台、编译器版本或条件编译分支时，须同步更新本文件与 README；若只记录理论可移植性，必须明确标注 L3 而非“已支持”。