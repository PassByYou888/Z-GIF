# source-data —— 构建与改名原始数据源

> 中文版：[README.md](README.md) | English version: [README_en.md](README_en.md)

本目录保留把 Z 系母体 GIF 编解码代码整理成本仓库时实际使用的输入文件，方便审计与复现。2026-12-27 起 GIF 母体已从母体 `<core-lib>\MediaKit` 迁出，独立为母体库 `<core-lib>\Z-GIF`，`Z-GIF.code_cfg` 与 `job.json` 同步改指 `<core-lib>\Z-GIF` → `<repos>\Z-GIF`（下表与下节保留迁移前的原始记录）。它是**构建记录**，因此文件内部保留了当时的绝对路径；仓库正文（根 README、`llms.txt`、`dep\README*`）不写绝对路径。

## 文件清单

- **`codebuilder\Z-GIF.code_cfg`** — CodeBuilder（SourceCodeBuilderTool）导出配置：3 条规则。
  - Rule_1：把母体 `<core-lib>\Z-GIF` 的 5 个 GIF 单元（`Z.MediaKit.GIF*.pas`）导出到 `src\`（迁移前取自 `<core-lib>\MediaKit`）；
  - Rule_2：把光栅库闭包（`X:\Render` 下的 `Z.MemoryRaster*`、`Z.Agg.*`、`Z.JLS.*`、`Z.DrawEngine.pas` 与内置字体资源 `MemoryRaster_DefaultFont.RES`）导出到 `dep\`；
  - Rule_3：把 Z 系基础库闭包（`Z.Core`、`Z.PascalStrings`、`Z.UnicodeMixedLib`、`Z.MemoryStream`、`Z.Geometry*`、`Z.Status`、`Z.Json`、`Z.ZDB2`、`Z.Cipher`、`Z.AES`、`Z.MD5` + 2 个 `.obj` 等）导出到 `dep\`。
  - 模板中的 Rule_4（从演示盘导出 demo）在本项目**未使用并已删除**：三台 demo（`demo\_common` 与 `_001` / `_002` / `_003`）与自检程序 `tests\gif_selfcheck.pas` 都是直接在仓库内原生编写的，没有母体 demo 导出步骤。
- **`pascal-unit-rewriter\job.json`** — PascalRewriteModelCli 的 `pascal-unit-rewrite/v1` 任务单：5 条 Unit 规则，把 `src\` 的 `Z.MediaKit.GIF.Types.pas` / `Z.MediaKit.GIF.LZW.pas` / `Z.MediaKit.GIF.Decoder.pas` / `Z.MediaKit.GIF.Encoder.pas` / `Z.MediaKit.GIF.pas` 改名为 `GIF.Types.pas` / `GIF.LZW.pas` / `GIF.Decoder.pas` / `GIF.Encoder.pas` / `GIF.pas`，0 条 Symbol / 0 条 Custom。
- **未附 `*.OX2` 模型**：本次整理时没有生成 PRU 的工作区/执行模型文件（模板仓库中的 `Z-H264.OX2` / `Z-H264_Model.OX2` 为压缩二进制，不能手写）。需要时可用 PRP 的 GUI 建模器或 CLI 从 `job.json` 重新生成。

## 原始绝对路径与重跑前提

- `Z-GIF.code_cfg` 的源目录指向母体 `<core-lib>\Z-GIF`（GIF 单元；迁移前为 `<core-lib>\MediaKit`）、`<core-lib>\Render`（光栅库闭包）与 `<core-lib>`（基础库闭包），目标目录指向 `<repos>\Z-GIF`；`job.json` 的 `source_dir` 指向 `<repos>\Z-GIF`，`workspace_output` / `model_output` 指向 `<temp>\zgif_scb\rewrite\`，`units[].source` 指向改名前的 `<repos>\Z-GIF\src\Z.MediaKit.GIF.*`。
- 这些路径是当时构建机（CPU 环境）的盘符映射：`<core-lib>` 为 Z 系核心库共享盘，`<repos>` 为 Git 仓库共享盘，`<temp>` 为临时目录；换机器重跑前请按实际挂载点调整。
- **不能对当前源码树原样重跑**：现有 `src\` 的单元已经是 `GIF.*`，`Z.MediaKit.GIF.*` 文件已在改名后不存在，直接执行 `job.json` 的 PRU 步骤会因找不到源文件失败或无效。正确复现顺序是：
  1. 在干净目录用 `codebuilder\Z-GIF.code_cfg` 重新导出（`src\` 得到 `Z.MediaKit.GIF*.pas`，include 指令由 CodeBuilder 写成 `{$I ..\dep\Z.Define.inc}`；`dep\` 得到 302 个依赖文件 + `Z.Define.inc`）；
  2. 用 `pascal-unit-rewriter\job.json` 生成/确认模型，对新导出树执行单元改名（得到 `GIF.Types.pas` / `GIF.LZW.pas` / `GIF.Decoder.pas` / `GIF.Encoder.pas` / `GIF.pas`），并把 `dep\` 的说明文件补成 `README.md` / `README_en.md`；
  3. 编译自检与控制台测试，再在仓库 `demo\pmmake.pms` 上做 `--build --mode=Release` 全量编译复验。
- 工具版本：CodeBuilder 为 SourceCodeBuilderTool（headless CLI），PascalRewriteModelCli / PRP 为 2026-12-20 的构建版本，pmmake 为 Z-PasMake；源数据文件保持当时的原始字节，未做改写。

## 说明

- `Z-GIF.code_cfg`、`job.json` 中的绝对路径仅用于记录本次构建来源，不代表仓库使用这些路径。
- 本目录的配置文件随仓库按 GPL-3.0-or-later 分发；其中 `job.json` 的 `source_dir` 与路径字段是历史记录，不需要也不建议在普通使用者机器上执行。