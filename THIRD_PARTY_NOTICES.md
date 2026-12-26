# THIRD_PARTY_NOTICES — 第三方来源、版权与许可说明

本文档记录 `Z-GIF` 仓库（GitHub: `PassByYou888/Z-GIF`，Gitee: `passbyyou888/Z-GIF`）中不属于作者（老张 / PassByYou888）完全原创的代码、算法思路、资源与二进制，以及其版权和许可。
**本文档与 `LICENSES/` 一起构成第三方许可合规材料；不是法律意见。**

## 0. 总体结论

- 本仓库根许可为 **GPL-3.0-or-later**，根目录 `LICENSE` 为标准许可全文（含作者署名头）。
- 根许可只覆盖作者原创部分；下列第三方组件/来源保留其各自版权与许可。
- `src\` 的 5 个 GIF 单元（`GIF.Types.pas`、`GIF.LZW.pas`、`GIF.Decoder.pas`、`GIF.Encoder.pas`、`GIF.pas`）、`demo\` 与 `tests\gif_selfcheck.pas` 为作者原创的纯 Pascal 实现，不含 C 库、FFmpeg 或其它项目移植代码。
- **无独立第三方全文声明之外的未登记来源**：`dep\` 中的第三方组件已在第 1 节逐项列出，并在 `LICENSES/` 附常见许可全文；商业分发前仍需由人工完成逐文件许可复核。

## 1. 已知/扫描识别的第三方来源（均位于 `dep\`）

- **Z 系基础与光栅库（作者：老张 / PassByYou888）**：`dep\` 中的 `Z.*` 单元是 Z 系基础库与光栅库（`Z.Core`、`Z.MemoryRaster` 等）的依赖闭包快照，按 GPL-3.0-or-later 提供；保留其原始文件头版权与许可声明。
- **JsonDataObjects**：`Z.Delphi.JsonDataObjects.pas`（MIT，Andreas Hausladen）。
- **mbed TLS Blowfish**：`Z.Cipher.imp_TBlowfish.inc` 相关（Apache-2.0，ARM Limited）。
- **Serpent**：`Z.Cipher.imp_TSerpent.inc` 参考实现（上游未附明确许可，列为残余风险）。
- **Snappy**：`Z.Snappy_Pas.pas` 算法实现（BSD-3-Clause，Google）。
- **AGG / AggPas**：`Z.Agg.*` 矢量库（AGG 2.4 Public License）。
- **IJG JPEG**：`Z.MemoryRaster.JPEG.*`（IJG License，Thomas G. Lane）。
- **libwebp 派生**：`Z.MemoryRaster.WEBP.*`（BSD-3-Clause，Google）。
- **pascal_jls**：`Z.JLS.*`（MIT）。
- **CharLS 参考**：`Z.JLS.*` 中的参考实现（BSD-3-Clause）。
- **MD5 汇编**：`Z.MD5_32.obj` / `Z.MD5_64.obj` 与 `Z.MD5.pas`（Peter Sawatzki / Maxim Masiutin，MPL-2.0 或 LGPL-3.0-or-later）。
- **历史来源注释**：`Z.AES.pas`、`Z.Int128.pas` 仍带有 EldoS / Alexander Ionov 与 eStreamSoftware/delphi-int128 的历史来源注释，保留原归属并需在商业分发前复核。

## 2. 分发义务

- 再分发源码或二进制时，保留本文件、`LICENSES/` 中适用全文及源文件头版权声明。
- 修改第三方文件时注明修改内容与日期，并继续遵守其原许可。
- 如未完成逐项核对，请勿将本项目用于商业/闭源分发；先替换第三方组件或取得授权。
- 仓库许可不授予专利许可；GIF 的 LZW 专利在美国已于 2004 年到期，但其它国家/地区的状况与任何后续专利请自行评估。

## 3. 未决事项

- 对未能确认来源的文件，按“来源不明”处理，默认不得直接再分发；补登记后再发布。
- 本文件随仓库演进持续更新；发现遗漏应补提 PR/Issue。