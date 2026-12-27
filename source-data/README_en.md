# source-data — Build and Rename Source Data

> Chinese version: [README.md](README.md) | English version: [README_en.md](README_en.md)

This directory keeps the input files actually used when the GIF codec code from the Z master library was organised into this repository, for audit and reproduction. Since 2026-12-27 the GIF mother library has been moved out of the mother `<core-lib>\MediaKit` into its own `<core-lib>\Z-GIF` library, so `Z-GIF.code_cfg` and `job.json` now point to `<core-lib>\Z-GIF` -> `<repos>\Z-GIF` (the original pre-move paths are kept in the notes below). It is a **build record**, so the files keep the absolute paths used at the time; the repository body (root README, `llms.txt`, `dep\README*`) does not contain absolute paths.

## File list

- **`codebuilder\Z-GIF.code_cfg`** — CodeBuilder (SourceCodeBuilderTool) export configuration with 3 rules:
  - Rule_1: export the 5 GIF units (`Z.MediaKit.GIF*.pas`) from the mother library at `<core-lib>\Z-GIF` to `src\` (before the move it was `<core-lib>\MediaKit`);
  - Rule_2: export the raster library closure (`Z.MemoryRaster*`, `Z.Agg.*`, `Z.JLS.*`, `Z.DrawEngine.pas` and the built-in font resource `MemoryRaster_DefaultFont.RES` under `X:\Render`) to `dep\`;
  - Rule_3: export the Z base library closure (`Z.Core`, `Z.PascalStrings`, `Z.UnicodeMixedLib`, `Z.MemoryStream`, `Z.Geometry*`, `Z.Status`, `Z.Json`, `Z.ZDB2`, `Z.Cipher`, `Z.AES`, `Z.MD5` + 2 `.obj` files, etc.) to `dep\`.
  - The template's Rule_4 (export demo from a demo drive) is **not used here and was removed**: the three demos (`demo\_common`, `_001`, `_002`, `_003`) and the self-check `tests\gif_selfcheck.pas` were written natively inside the repository; there is no mother-demo export step.
- **`pascal-unit-rewriter\job.json`** — PascalRewriteModelCli `pascal-unit-rewrite/v1` job spec: 5 unit rules that rename `src\Z.MediaKit.GIF.Types.pas` / `Z.MediaKit.GIF.LZW.pas` / `Z.MediaKit.GIF.Decoder.pas` / `Z.MediaKit.GIF.Encoder.pas` / `Z.MediaKit.GIF.pas` to `GIF.Types.pas` / `GIF.LZW.pas` / `GIF.Decoder.pas` / `GIF.Encoder.pas` / `GIF.pas`; 0 symbol / 0 custom rules.
- **No `*.OX2` models are included**: the working/execution models were not generated this time (the `Z-H264.OX2` / `Z-H264_Model.OX2` in the template repo are compressed binaries and cannot be handwritten). Regenerate them from `job.json` with the PRP GUI modeller or CLI when needed.

## Original absolute paths and rerun preconditions

- The source directories in `Z-GIF.code_cfg` point to the mother `<core-lib>\Z-GIF` (GIF units; `<core-lib>\MediaKit` before the move), `<core-lib>\Render` (raster closure) and `<core-lib>` (base closure); the destination points to `<repos>\Z-GIF`. `job.json`'s `source_dir` points to `<repos>\Z-GIF`, `workspace_output` / `model_output` to `<temp>\zgif_scb\rewrite\`, and `units[].source` to the pre-rename `<repos>\Z-GIF\src\Z.MediaKit.GIF.*`.
- These paths are drive-letter mappings of the build machine (CPU environment): `<core-lib>` is the Z core library share, `<repos>` the Git repository share, `<temp>` a scratch directory. Adjust them to your mount points before rerunning.
- **It cannot be rerun as-is on the current tree**: `src\` already contains `GIF.*` and the `Z.MediaKit.GIF.*` files no longer exist, so running `job.json` directly will fail or do nothing. The correct reproduction order is:
  1. export into a clean folder with `codebuilder\Z-GIF.code_cfg` (`src\` receives `Z.MediaKit.GIF*.pas` with `{$I ..\dep\Z.Define.inc}` written by CodeBuilder; `dep\` receives 302 dependency files + `Z.Define.inc`);
  2. run the unit rename described in `pascal-unit-rewriter\job.json` on the fresh export (`GIF.Types.pas` / `GIF.LZW.pas` / `GIF.Decoder.pas` / `GIF.Encoder.pas` / `GIF.pas`), and add the `README.md` / `README_en.md` files in `dep\`;
  3. compile and run the console self-check, then rebuild the repository with `pmmake demo\pmmake.pms --build --mode=Release`.
- Tool versions: CodeBuilder is SourceCodeBuilderTool (headless CLI), PascalRewriteModelCli / PRP are the 2026-12-20 builds, pmmake is Z-PasMake. The source-data files are kept as recorded.

## Notes

- Absolute paths in `Z-GIF.code_cfg` and `job.json` only record the build origin and are not used by the repository at runtime.
- This directory is distributed with the repository under GPL-3.0-or-later; the `source_dir` and path fields in `job.json` are historical records and are neither required nor recommended to be executed on an ordinary user machine.