# Z-GIF 许可协议统一说明

> 适用项目：`Z-GIF`（GitHub：`PassByYou888/Z-GIF`，Gitee：`passbyyou888/Z-GIF`）
> 规范版本：Z 系 Gitee 开源项目《许可协议统一规范》v1.0（2026-12-21）
> 整理日期：2026-12-27；本文件只汇总许可事实，不替代根 `LICENSE` 与第三方许可原文，也不构成法律意见。

## 1. 结论速览

- 项目定位：Object Pascal 纯 Pascal GIF87a / GIF89a 编解码库（LZW、调色板量化、动画编码与逐帧合成、`TMRaster` 光栅门面）
- 根许可：**GPL-3.0-or-later**
- SPDX 标识：`GPL-3.0-or-later`
- 版权归属：Copyright (C) 2026 老张（PassByYou888）
- 根许可全文：`LICENSE`（署名说明 + GPL-3.0-or-later 全文）
- 第三方材料登记：`THIRD_PARTY_NOTICES.md` + `LICENSES/`（6 份许可全文 + 索引）
- 许可结构：GPL-3.0-or-later 主许可 + `dep/` 多第三方组件原许可
- 商业分发关注度：**中**。本仓库无第三方编解码血缘，原创代码可整体按 GPL-3.0-or-later 发布；`dep/` 中的第三方组件与 Serpent 未决许可是主要复核点。

## 2. 原创部分与许可范围

仓库的原创代码、demo、测试与文档由老张编写或整理，按 GPL-3.0-or-later 发布。`src\` 的 5 个 GIF 单元（`GIF.Types.pas`、`GIF.LZW.pas`、`GIF.Decoder.pas`、`GIF.Encoder.pas`、`GIF.pas`）为纯 Pascal 原创实现，不含 Fev、FFmpeg、giflib 等上游代码，因此可以在保留署名与 GPL 许可的前提下自由修改、再发布。

## 3. 第三方组件与派生来源（位于 `dep/`）

- `dep/` 图形与图像：AGG 2.4 / AggPasMod（AGG 2.4 Public License）、IJG JPEG（IJG License，Thomas G. Lane）、pascal_jls（MIT）、CharLS 参考（BSD-3-Clause）、libwebp 派生（BSD-3-Clause，Google）。
- `dep/` 基础组件：JsonDataObjects（MIT，Andreas Hausladen）、mbed TLS Blowfish（Apache-2.0，ARM Limited）、MD5 汇编（Peter Sawatzki / Maxim Masiutin，MPL-2.0 或 LGPL-3.0-or-later）、Serpent 参考实现（上游未附明确许可）、Google Snappy 算法实现（BSD-3-Clause）。
- `Z.AES.pas` 与 `Z.Int128.pas` 仍带有 EldoS / Alexander Ionov 与 eStreamSoftware/delphi-int128 的历史来源注释，应按原归属保留并复核其许可。

## 4. 非代码资产、预编译产物与外部依赖

- `dep/Z.MD5_32.obj`、`dep/Z.MD5_64.obj` 为 MD5 汇编目标文件；`dep/MemoryRaster_DefaultFont.RES` 为内置默认字体资源；来源与许可随 `dep/` 第三方组件。
- `demo/screenshots/*.jpg` 是三台实验台 `-smoke` 运行时由仓库光栅库截屏并转码的界面截图；`tests/gif_selfcheck.pas` 的测试样本为程序内合成或由使用者通过 `GIF_SAMPLES_DIR` 提供。
- 无外部 C 库、DLL 或 FFmpeg 依赖。

## 5. 专利、标准与名称

- GIF87a / GIF89a 为 CompuServe 公开的格式规范；LZW 专利（美国 1985 年授权、2004 年到期）在多数地区已过期。具体商业分发前如涉及地区仍请自行检索评估。
- `Z-GIF`、`GIF`、`GIF87a`、`GIF89a` 等名称仅用于说明格式兼容性，不代表 CompuServe / GIF 相关权利人的官方认证、赞助或背书。

## 6. 分发义务与使用前自评

- 分发源码或二进制前：保留 `LICENSE`、版权声明、源文件头归属、`THIRD_PARTY_NOTICES.md` 与 `LICENSES/`。如项目为 GPL 许可，须按 GPLv3 提供对应源码并沿用同一许可。
- 修改第三方文件时：保留原版权头与许可声明，并注明修改内容与日期。
- 商业分发、闭源集成、应用商店或硬件内置前：逐项核对第 3、4、5 节的第三方条款与专利状态；GPL 项目不得把衍生作品改为闭源专有许可。
- 不接受任一残余风险时：先替换相关组件或取得授权，否则不要使用或分发。

## 7. 残余风险与待办

- Serpent 参考实现许可未决；`Z.AES.pas` 与 `Z.Int128.pas` 旧来源注释未清理。
- `dep/` 中第三方组件以源文件头与 `LICENSES/` 常见全文为准，正式商业分发前仍建议逐文件复核。
- Linux 仅验证库单元与控制台自检；LCL GUI demo 未在 Linux 构建；macOS / ARM / 移动端未实测。

## 8. 维护规则

- 根 `LICENSE` 是根许可的唯一权威文本；本文件只做汇总，冲突时以根许可与第三方原文为准。
- 新增或升级第三方代码、资源、预编译产物时，同步更新 `THIRD_PARTY_NOTICES.md`、`LICENSES/`、源文件头与本文件。
- 第三方许可不得被根许可覆盖或重写；不得删除上游版权头与许可文本。
- 修改本文件须更新整理日期。

## 9. 声明

本文件不构成法律意见，不提供专利 FTO 分析，也不构成权利无瑕疵担保。采用前请按自身使用场景核对全部许可原文；有商业或合规疑问时咨询专业律师。