# demo — three GIF labs

> Chinese version: [README.md](README.md) | English version: [README_en.md](README_en.md)

This directory contains three Lazarus / FPC (LCL) lab applications that demonstrate and verify the pure-Pascal GIF codec in `src\` + `dep\`. UI and logs are in English and all body controls are at least 12 pt. All three share the shell designed in `_common\GIFDemoBase.lfm` + `GIFDemoBase.pas` (header, PURPOSE / CLICK PATH brief panel, button bar, left log, right preview, bottom status bar). Every output file is written next to the exe with the exe name as prefix; open/save actions use the system file dialog.

- **`_001_GIF_InspectorLab`** (parsing / metadata / frame compositing lab): at startup it synthesises a built-in 160×112, 4-frame, loop=2 animation with a comment and NETSCAPE2.0 extension and writes it as a `.gif`. `Run All Checks` verifies magic sniffing, the GIF89a header, logical screen size, frame count, loop count, comment, global palette, `TotalDelayCs`, per-frame delay / crop rectangle / LZW payload / palette bounds, frame-to-frame compositing progress, LZW 8-bit and 3-bit round trips, invalid LZW index rejection, facade single-image round trip, and `EGIFError` on garbage / empty buffers — 48 checks. `Open GIF...` lets you open any GIF, show its metadata and preview frame 0. Built-in self test: 48 PASS / 0 FAIL. Screenshot: [`screenshots/_001_GIF_InspectorLab.jpg`](screenshots/_001_GIF_InspectorLab.jpg).
- **`_002_GIF_EncoderLab`** (encoder / palette quantisation lab): builds a 192×144 gradient poster as the source image. `Run All Checks` verifies lossless exact-palette round trip (≤256 colours), 256-colour median-cut quantisation PSNR, Floyd–Steinberg dithering PSNR, 16-colour quantisation, interlaced vs progressive decode 0 diff, alpha transparency mapping, comment extension, two-frame facade call, and the three error cases (nil raster / canvas mismatch / no frames) — 22 checks. `Save Source As GIF...` encodes the source with the current logic and saves it. Built-in self test: 22 PASS / 0 FAIL. Screenshot: [`screenshots/_002_GIF_EncoderLab.jpg`](screenshots/_002_GIF_EncoderLab.jpg).
- **`_003_GIF_AnimatorLab`** (animation encoding / frame optimisation lab): builds a 128×96, 6-frame clip. `Run All Checks` verifies size gain of `OptimizeFrames=True` vs off, GIF89a header and canvas, frame count, loop count, total delay, comment, pixel-exact per-frame readback with delays preserved, delta crop rectangle smaller than the canvas, transparent index and disposal=keep, last frame differs from the first, full-canvas frames when optimisation is off, a 3-frame static clip degrading to a 1×1 transparent frame with size < 2500 bytes, and `LoopCount<0` omitting NETSCAPE2.0 — 21 checks. `Play Preview` animates the clip in the preview pane on a timer; `Save Clip As GIF...` saves the optimised clip. Built-in self test: 21 PASS / 0 FAIL. Screenshot: [`screenshots/_003_GIF_AnimatorLab.jpg`](screenshots/_003_GIF_AnimatorLab.jpg).

## Build and run

Project files are generated / corrected from `demo\pmmake.pms` by `pmmake` (<https://gitee.com/passbyyou888/Z-PasMake>) using relative paths only: `OtherUnitFiles = "..;..\..\src;..\..\dep"`, exe output in `demo\Binary\`, intermediates in `demo\Temp\` (both excluded by the root `.gitignore`). The 3 generated `.lpi` files are committed; running `pmmake` again is idempotent.

```bat
pmmake demo\pmmake.pms --dry-run
pmmake demo\pmmake.pms --build --mode=Release
lazbuild demo\_001_GIF_InspectorLab\_001_GIF_InspectorLab.lpi
demo\Binary\_001_GIF_InspectorLab.exe -smoke
```

All three labs accept `-smoke` (or `--auto`): they run the full built-in self test unattended, write `<exe>_run.log` and `<exe>_screen.jpg` (the screenshot is saved as a temporary PNG through the raster library, converted to quality-50 JPG with `SaveToJpegYCbCrFile`, and the PNG is removed), close the form and return the self-test result as exit code (0 = pass). A successful log ends with `SUMMARY pass=N fail=0`; an uncaught exception is logged as `[EXCEPTION]` and returns exit code 2. Each exe can be copied to a fresh empty folder on its own; generated `.gif` files, logs and screenshots all land next to the exe.

## Screenshots

The three quality-50 JPG screenshots live in `demo\screenshots\` and are embedded with captions at the end of the root `README.md` / `README_en.md`; this file only links them.

## Notes

- The labs are LCL projects built with Lazarus / FPC only; they are not Delphi VCL projects.
- The codec itself (`src\` + `dep\`) is pure Pascal and can be used directly from Delphi projects (verified with dcc64 / dcc32); see the root README and `dep\README.md`.
- `pmmake.pms` keeps `kinds = both`, so any new `.dpr` project gets a matching `.dproj` automatically.