# Z-GIF

> **Z family open-source navigation**: this project belongs to the Z open-source ecosystem. Capability & download overview [zpascal.net](https://zpascal.net/) · desktop workbench [Z-Studio](https://zpascal.net/zstudio.html) · GitHub mirror [GitHub @PassByYou888](https://github.com/PassByYou888/Z-GIF) · feedback [Issues](https://gitee.com/passbyyou888/Z-GIF/issues)

> **Development philosophy: human-centric, powered by AI.** All of 老张's projects follow this principle: without AI, humans can still take over and continue development. For example, you can continue developing this repository completely without AI, using the source code, documentation and normal engineering workflows; AI is an accelerator, not a barrier to entry.

> Chinese version: [README.md](README.md) | English version: [README_en.md](README_en.md)

**A pure-Pascal GIF87a / GIF89a codec library: full LZW, palette quantisation and dithering, delta-optimised animation encoding, frame-compositing decoding (disposal 0..3), with pixels exchanged directly as `TMRaster`; the repository ships the complete Z base and raster-library dependency closure, works with FPC 3.2.2 and Delphi 37, GPL-3.0-or-later.**

---

## What this repository is for

- **Standard GIF decoding (GIF87a / GIF89a)**: `TGIFDecoder` parses the complete block structure — header, logical screen descriptor and global colour table, Graphic Control Extension (disposal / delay / user input / transparent index), Comment Extension, Application Extension (NETSCAPE2.0 / ANIMEXTS1.0 loop), Image Descriptor with optional local colour table, 4-pass interlacing, data sub-blocks, trailer (0x3B); Plain Text and unknown extensions are skipped safely. `RenderFrame` / `RenderFrameRaster` composite each frame onto the logical canvas honouring disposal 0..3 and return `Z.MemoryRaster.TMRaster` (32-bit RGBA). `DecodeIndices`, `FrameInfo`, `FramePalette` and `GlobalPalette` expose palette indices, crop rectangles, delays, transparency flags and LZW payload sizes for analysis tools and tests.
- **Standard GIF encoding (GIF89a)**: `TGIFEncoder` takes `TMRaster` frames and writes a standard GIF89a byte stream (GCT, GCE, NETSCAPE2.0 loop, optional comment). The palette pipeline has two stages: if the distinct colours fit the budget it takes the **exact lossless palette path** (per-pixel exact mapping, 0 error); otherwise a 5:5:5 RGB histogram is split by weighted median cut (up to `MaxColors` boxes) and refined with two Lloyd k-means iterations, mapped through a 32,768-entry nearest-colour LUT with optional Floyd–Steinberg dithering.
- **Animation and frame optimisation**: with `OptimizeFrames = True` (default) each frame is compared pixel-exactly with the previous one, only the changed bounding box is written (delta crop), unchanged pixels inside the box become the transparent index, so static regions cost almost nothing; consecutive identical frames degrade to a 1×1 transparent frame keeping the delay; alpha below `AlphaThreshold` maps to transparent; `LoopCount = 0` loops forever, `< 0` omits the NETSCAPE extension (play once); `Interlaced` writes interlaced data (0 diff on decode vs progressive).
- **Standalone, controllable LZW**: `GIF.LZW` implements LSB-first variable-width codes (`minCodeSize+1` up to 12 bits), reserved Clear/EOI codes, code-width switch at powers of two (early change) and dictionary reset when 4096 codes are used; the encoder uses a fixed hash table and rejects out-of-range indices, the decoder raises `EGIFError` on invalid codes or corrupt streams. No C helper libraries or lookup-table files.
- **Facade API wired to the raster library**: the `GIF` unit offers one-call helpers such as `GIFIsGIFFile` / `GIFInfoFromFile` / `GIFFileToRaster` / `GIFFileToRasters` / `RasterToGIFFile` / `RastersToGIFFile`; pixels only cross the API as `Z.MemoryRaster.TMRaster`, so there is no intermediate bitmap format and the raster library's PNG/JPEG/WEBP I/O, scaling, compositing and display can be reused directly.
- **Self-contained dependency closure, clone and build**: besides `src\` you only need `dep\`, the full transitive closure of the Z base library and raster library actually referenced by the GIF codec (194 `.pas`, 105 `.inc`, 2 `.obj`, 1 `.RES`), with no external DLL, no downloads and no pre-installed Z framework.
- **Three runnable labs + a standalone console self-check**: `_001_GIF_InspectorLab` (parsing / metadata / compositing, 48 checks), `_002_GIF_EncoderLab` (quantisation / dithering / transparency / interlace, 22 checks), `_003_GIF_AnimatorLab` (delta optimisation / playback / loop / comment, 21 checks); `tests\gif_selfcheck.pas` needs no LCL and passes 41 checks on Windows and 29 on Linux. All three labs are Lazarus / FPC LCL projects, `-smoke` PASS with exit code 0.

### Use cases

- Desktop tools, screenshot / screen-recorder tools, sticker / meme tools and batch utilities that need a source-controllable GIF encoder or decoder inside FPC / Lazarus or Delphi projects.
- Projects that only need pure-source GIF I/O and do not want FFmpeg, C libraries, `giflib` or external DLLs for this capability.
- Experiments, teaching and upper-layer apps that want GIF frames in the `TMRaster` raster stack for scaling, compositing, display or transcoding.
- Developers who want to study or modify GIF LZW, palette quantisation or frame-delta optimisation (5 units with clear responsibilities and complete comments).

For PNG / JPEG / WebP, H.264 / H.265 video, container muxing, players or streaming, use [Z-MediaKit](https://gitee.com/passbyyou888/Z-MediaKit) or the raster library's own interfaces; this repository only handles GIF codec and serves as their low-level GIF component.

---

## Minimal usage

```pascal
uses
  SysUtils, Z.MemoryRaster, GIF;

var
  R, F: TMRaster;
begin
  // Single image: raster -> GIF file (exact palette or quantised automatically)
  R := TMRaster.Create;
  try
    R.LoadFromFile('poster.png');           // or R.SetSize and draw pixels
    RasterToGIFFile('poster.gif', R, False); // third argument: Floyd-Steinberg dithering
  finally
    DisposeObject(R);
  end;

  // Decode frame 0 to a TMRaster (caller owns DisposeObject)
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
  // Animation: AddFrame per frame, then save
  Enc := TGIFEncoder.Create;
  try
    opt := Enc.Options;
    opt.MaxColors := 256;
    opt.Dither := False;
    opt.OptimizeFrames := True;   // delta crop + transparent index
    opt.LoopCount := 0;           // 0 = loop forever; <0 = play once
    opt.Comment := 'made with Z-GIF';
    Enc.Options := opt;
    // every frame is a full raster matching the first frame; ADelayCs is in 1/100 s
    // Enc.AddFrame(Frame0, 8);
    // Enc.AddFrame(Frame1, 8);
    Enc.SaveToFile('anim.gif');
  finally
    DisposeObject(Enc);
  end;

  // Random-access decoding: composite any frame on demand
  Dec := TGIFDecoder.Create;
  try
    Dec.LoadFromFile('anim.gif');
    Writeln(Dec.FrameCount, ' frames, loop=', Dec.LoopCount,
      ', total delay=', Dec.Info.TotalDelayCs, ' cs');
    for i := 0 to Dec.FrameCount - 1 do
      begin
        Frame := Dec.RenderFrameRaster(i);  // new raster, caller owns DisposeObject
        try
          // use Frame ...
        finally
          DisposeObject(Frame);
        end;
      end;
  finally
    DisposeObject(Dec);
  end;
end;
```

Full field and behaviour notes live in the headers of `src\GIF.Types.pas`, `src\GIF.LZW.pas`, `src\GIF.Decoder.pas`, `src\GIF.Encoder.pas`, `src\GIF.pas`, and in the PURPOSE / CLICK PATH panel and log of the three labs.

### Build and demos

Demo project files are generated by `pmmake` (Pascal Make / Z-PasMake: <https://gitee.com/passbyyou888/Z-PasMake>) with relative paths only: `OtherUnitFiles = "..;..\..\src;..\..\dep"`, exe output in `demo\Binary\`, intermediates in `demo\Temp\` (both excluded by `.gitignore`).

```bat
pmmake demo\pmmake.pms --build --mode=Release
lazbuild demo\_001_GIF_InspectorLab\_001_GIF_InspectorLab.lpi
demo\Binary\_001_GIF_InspectorLab.exe -smoke
```

All three labs accept `-smoke` (or `--auto`): they run the full built-in self test, save `<exe>_screen.jpg` and `<exe>_run.log`, close the window and return the result as exit code (0 = pass):

- `_001_GIF_InspectorLab.exe -smoke`: parsing / metadata / compositing lab, 48 PASS / 0 FAIL.
- `_002_GIF_EncoderLab.exe -smoke`: encoder / palette quantisation lab, 22 PASS / 0 FAIL.
- `_003_GIF_AnimatorLab.exe -smoke`: animation / frame optimisation lab, 21 PASS / 0 FAIL.

The repository has only 3 Lazarus `.lpr` files, so `demo\pmmake.pms` generates 3 `.lpi` files and no `.dproj` yet (the script keeps `kinds = both`, so future `.dpr` projects get a `.dproj` automatically). The demos are LCL projects built with Lazarus / FPC only; `src\` + `dep\` are pure Pascal units usable directly from Delphi projects (verified with dcc64 / dcc32).

The console self-check needs no LCL; see [`tests/README.md`](tests/README.md):

```bat
fpc -Mdelphi -Fu src -Fu dep -FU build\units -FE build\out tests\gif_selfcheck.pas
build\out\gif_selfcheck.exe build\out
```

---

## Project status and boundaries

- **Core capabilities**: ✅ GIF87a / GIF89a decoding (full block structure, disposal 0..3, local/global palettes, 4-pass interlace, transparency, comment, NETSCAPE2.0 loop, frame compositing); ✅ GIF89a encoding (exact lossless palette or median-cut + k-means quantisation, Floyd–Steinberg dithering, interlace, alpha transparency, comment, loop, `OptimizeFrames` delta crop and identical-frame degradation); ✅ standalone `GIF.LZW`; ✅ `GIF` facade API; ✅ three LCL labs + headless console self-check.
- **Compiler and platform verification**: ✅ **Windows x64, FPC 3.2.2**: `src` + `dep` + `tests` compile; `gif_selfcheck` 41 PASS (including real GIF samples via `GIF_SAMPLES_DIR`), 0 FAIL, exit 0; `pmmake --build --mode=Release` 3/3 OK; three `-smoke` runs 48 / 22 / 21 PASS, 0 FAIL, exit 0. ✅ **Linux x86_64, FPC 3.2.2**: `src` + `dep` compile (`fpcres` on PATH required); `gif_selfcheck` 29 PASS / 0 FAIL (no external samples, 3 SKIP), exit 0; the 9 generated GIF outputs open in Pillow with matching size / frame count / loop count; LCL GUI demos were not built on Linux. ✅ **Delphi 37 (dcc64 and dcc32)**: `src` + `dep` compile; `gif_selfcheck` 29 PASS / 0 FAIL / 3 SKIP, exit 0; console check (exact-palette single-image encode → sniff → `TGIFInfo` → per-pixel readback) 3 PASS / 0 FAIL, exit 0. ✅ **Multi-platform compile matrix (library level)**: FPC 3.2.2 Win32 (`-Pi386 -Twin32`) compiles and runs `gif_selfcheck` 29 PASS / 0 FAIL / 3 SKIP; FPC 3.3.1 cross-compiles and links FreeBSD x86_64, macOS x86_64 and macOS arm64 (L2, not run on target OS); Linux x86_64 as above. ⚠️ Mobile (Android / iOS) not tested. See [`PLATFORM_COMPATIBILITY.md`](PLATFORM_COMPATIBILITY.md).
- **Boundaries**: GIF only; not a player or screen recorder, no tray icon, global hotkey or capture UI. Decoder skips Plain Text Extension without rendering; encoder shares one global colour table across frames (no LCT), animation always uses disposal=1 (keep), transparency is driven only by the alpha threshold. GIF has 256 colours and 1-bit transparency, so true-colour photos show visible quantisation error (measured PSNR ≈ 35 dB at 256 colours, ≈ 33 dB dithered, ≈ 21 dB at 16 colours). Encoding huge canvases or thousands of frames in pure Pascal should be benchmarked first; no multithreaded encoding.
- **Naming and dependencies**: GIF units are uniformly named `GIF.*` (`GIF.Types` / `GIF.LZW` / `GIF.Decoder` / `GIF.Encoder` / `GIF`) with `src\` as the only source directory; `dep\` is the Z base and raster closure keeping the original `Z.*` names.
- **License note**: original code, demos and docs are released under GPL-3.0-or-later; third-party components in `dep\` keep their own licenses, recorded in [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) and `LICENSES/`; see below and [`LICENSE`](LICENSE).

---

## Algorithm, copyright, patent and license notes

> This section is not legal advice. Consult a lawyer in your jurisdiction before commercial use.

- **Copyright and license**: the original code (`src\`, `demo\`, `tests\`) and docs were written or organised by the author (老张 / PassByYou888) and are released under **GNU General Public License v3.0 or later** as in [`LICENSE`](LICENSE) (Copyright (C) 2026 老张). The 5 GIF units in `src\` are original pure-Pascal code with no FFmpeg, giflib or Fev lineage. GPLv3 requires providing the corresponding source and keeping GPLv3 for distributions (including binaries).
- **Third-party components shipped in `dep\`**: besides the author's Z adaptation units, `dep\` contains AGG 2.4 / AggPasMod (AGG 2.4 Public License), IJG JPEG (IJG License, Thomas G. Lane), pascal_jls (MIT), CharLS reference (BSD-3-Clause), libwebp derivative (BSD-3-Clause, Google), JsonDataObjects (MIT, Andreas Hausladen), mbed TLS Blowfish (Apache-2.0, ARM Limited), MD5 assembly (Peter Sawatzki / Maxim Masiutin, MPL-2.0 or LGPL-3.0-or-later), Serpent reference implementation (no explicit upstream license, listed as residual risk) and a Google Snappy algorithm implementation (BSD-3-Clause); `Z.AES.pas` and `Z.Int128.pas` still carry historical EldoS / Alexander Ionov and eStreamSoftware/delphi-int128 attribution comments that should be kept and reviewed. Third-party copyright and licenses remain with their owners; see [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md) and [`LICENSES/`](LICENSES/README.md) and re-check license texts before commercial distribution.
- **Format and implementation**: implements the GIF87a / GIF89a file format (public CompuServe specification) and LZW compressed streams. The specification text itself is copyrighted and is not bundled; code-width rules, block identifiers and extension structures in the source are public interoperability definitions.
- **Algorithms**: LZW compression, median-cut quantisation, Lloyd k-means iterations, Floyd–Steinberg dithering, delta cropping and index transparency are public mathematical and engineering methods; copyright protects concrete code expression, not abstract algorithms or format ideas, and the line differs by jurisdiction.
- **Patents**: the core GIF LZW patent (granted in the US in 1985) expired in 2004; for other jurisdictions and any later patents the author has done no search or FTO analysis and grants no patent license (GPLv3 covers copyright only). Do your own search or consult a lawyer before commercial release.
- **Names and marks**: `Z-GIF`, `GIF`, `GIF87a`, `GIF89a`, `NETSCAPE2.0` etc. are used only to describe format compatibility and imply no certification, sponsorship or endorsement by CompuServe or any rights holder.
- **No warranty**: provided "as is", without any express or implied warranty; use at your own risk, see [`LICENSE`](LICENSE).

---

## License

**GPL-3.0-or-later** — free to use, copy, modify and distribute; distributing derivative works or binaries requires GPLv3, the corresponding source, and keeping copyright and license notices. Full text in [`LICENSE`](LICENSE); summary in [`LICENSE_OVERVIEW.md`](LICENSE_OVERVIEW.md).

---

## Dependencies and repository layout

- `src\` — the GIF codec (5 `.pas` files): `GIF.Types.pas` (shared types, records, byte/palette helpers), `GIF.LZW.pas` (LZW encoder/decoder), `GIF.Decoder.pas` (parser and frame compositor), `GIF.Encoder.pas` (quantiser and GIF89a writer), `GIF.pas` (facade API).
- `dep\` — dependency closure (304 files): 194 `.pas`, 105 `.inc`, 2 `.obj` (`Z.MD5_32.obj` / `Z.MD5_64.obj`), 1 `MemoryRaster_DefaultFont.RES`, plus `README.md` / `README_en.md`.
- `demo\` — three Lazarus/FPC labs (`_001_GIF_InspectorLab`, `_002_GIF_EncoderLab`, `_003_GIF_AnimatorLab`), shared shell `_common\GIFDemoBase.pas/.lfm` and `GIFDemoMedia.pas`, `pmmake.pms` and `screenshots\`.
- `tests\` — console self-check `gif_selfcheck.pas` and [`tests/README.md`](tests/README.md).
- `source-data\` — CodeBuilder export config and PRU rename job ([`source-data/README.md`](source-data/README.md)).
- Root — `README.md`, `README_en.md`, `llms.txt`, `LICENSE`, `LICENSE_OVERVIEW.md`, `THIRD_PARTY_NOTICES.md`, `PLATFORM_COMPATIBILITY.md`, `LICENSES\`, `.gitignore`.

**Why `dep\` is needed**: the Decoder / Encoder / facade in `src\` work directly with `TMRaster` and `TRColor` from the raster library `Z.MemoryRaster` (the demo screenshots are also JPEG-encoded by the raster library); the raster library depends on the Z base and vector units `Z.Core`, `Z.PascalStrings`, `Z.UnicodeMixedLib`, `Z.MemoryStream`, `Z.Geometry2D/3D`, `Z.Status`, `Z.Agg` and others. `dep\` is the transitive closure computed from real compile-time references, including the referenced `.inc` files, MD5 object files and the built-in font resource (`Z.MemoryRaster.Font.inc` via `{$RESOURCE}`). See [`dep/README.md`](dep/README.md).

**Build path**: add `src\` and `dep\` to the unit search path (Lazarus `OtherUnitFiles` / `-Fu`, Delphi Library Path or `-U`); include directives such as `{$I ..\dep\Z.Define.inc}` resolve relative to the source file, so no extra include search path is needed. `GIF.Types.pas` is the shared type base; `GIF.pas` already uses the four lower-level units internally.

---

## Related projects — the Z audio/video family

The Z audio/video family consists of **application frameworks**, **basic video support libraries**, a **basic image support library** and **basic audio support libraries**. The repositories have **no mandatory code dependency** and can each be copied and used standalone, yet they form one technical whole: the upper frameworks gather the codec libraries into a complete pure-Pascal media stack.

- **Application frameworks (upper layer, gathering codec libraries)**
  - **[Z-MediaKit](https://gitee.com/passbyyou888/Z-MediaKit)** — pure-Pascal audio/video container, playback and streaming framework: native MP4 / MKV / FLAC muxing and demuxing, schedules H.264 / H.265 video and MP3 / AAC / FLAC / Opus audio codecs (shipped as `Z.*` in `dep/`), and now integrates this repository's GIF codec as `Z.MediaKit.GIF.*` in its format center (`ckGIF` / `mffGIF`); RTSP / RTMP push-pull and a native audio-master-clock player.
  - **[MiniAudioPortPascal](https://gitee.com/passbyyou888/MiniAudioPortPascal)** — application-level Pascal audio framework: gathers the four basic audio codecs (`MA.MP3.*` / `MA.AAC.*` / `MA.FLAC.*` / `MA.Opus.*`) with the MiniAudio engine, playback/capture, mixing and spatial audio into a unified `MA.*` stack.
- **Basic video support libraries (video codecs, standalone repositories)**
  - **[Z-H264](https://gitee.com/passbyyou888/Z-H264)** — pure-Pascal H.264 Baseline codec: Annex-B reader/writer facade, slice-parallel multithreaded encoding, multithreaded decoding, Win64 x64 SIMD, GPL-3.0-or-later.
  - **[Z-H265](https://gitee.com/passbyyou888/Z-H265)** — pure-Pascal H.265/HEVC intra-IRAP codec: Annex-B facade, 16x16 CTB intra coding and decoding, slice-parallel multithreading and frame-batch decoding, Win64 x64 SIMD, GPL-3.0-or-later.
- **Basic image support library (animated image / image codec, standalone repository)**
  - **[Z-GIF](https://gitee.com/passbyyou888/Z-GIF)** (this repository) — pure-Pascal GIF87a / GIF89a codec: LZW, exact palette and quantisation, dithering, delta-optimised animation, frame compositing, `TMRaster` facade, GPL-3.0-or-later.
- **Basic audio support libraries (four mutually independent codecs)**
  - **[Z-MP3](https://gitee.com/passbyyou888/Z-MP3)** — standalone pure-Pascal MP3 codec (MPEG-1 Layer III encoder + decoder, WAV / ID3 / Xing-LAME).
  - **[Z-AAC](https://gitee.com/passbyyou888/Z-AAC)** — standalone pure-Pascal AAC-LC codec (ADTS / M4A / WAV).
  - **[Z-Flac](https://gitee.com/passbyyou888/Z-Flac)** — standalone pure-Pascal native FLAC codec.
  - **[Z-Opus](https://gitee.com/passbyyou888/Z-Opus)** — standalone pure-Pascal Opus (CELT-only) and Ogg Opus codec.
- **Build tool**: **[Z-PasMake / pmmake](https://gitee.com/passbyyou888/Z-PasMake)** — generates and builds the demo projects of all repositories above.

**Where this repository fits**: Z-GIF is the **basic image support library**, responsible only for GIF codec and not depending on other codec repositories; it stands beside Z-H264 / Z-H265 and shares the same Z base and raster-library dependency closure. For containers, playback, streaming or A/V muxing use [Z-MediaKit](https://gitee.com/passbyyou888/Z-MediaKit) (its GIF support comes from the same-lineage `Z.MediaKit.GIF.*` units integrated into its format center); the audio side is covered by the four basic audio libraries ([Z-MP3](https://gitee.com/passbyyou888/Z-MP3), [Z-AAC](https://gitee.com/passbyyou888/Z-AAC), [Z-Flac](https://gitee.com/passbyyou888/Z-Flac), [Z-Opus](https://gitee.com/passbyyou888/Z-Opus)) and [MiniAudioPortPascal](https://gitee.com/passbyyou888/MiniAudioPortPascal), all meeting in Z-MediaKit.

---

## Technology stack composition

By source file category:

- GIF animated image codec system (S13)
- Rendering and graphics system (S09)
- Base library system (S01)

---

## Code statistics

- Code lines (non-empty, non-comment): 222,674
- Physical lines: 288,881
- Code files: 313
- Languages: Pascal 222,674 lines (100%)
- Breakdown (code lines): `src\` 2,640 (5 files); `demo\` 1,712 (8 `.pas` / `.lpr` files); `tests\` 615 (1 file); `dep\` 217,707 (299 `.pas` / `.inc` files).
- Methodology: code lines are non-empty, non-comment lines; binaries, forms (`.lfm`), project files (`.lpi` / `.pms`) and docs are excluded.

---

## Hypothetical AI regeneration cost estimate

> Note: this repository was not necessarily generated entirely by AI — much may be hand-written; the following is only a hypothetical "what if all code were regenerated by AI from scratch" estimate, not actual spend. Prices use December 2026 API list prices (1 USD ≈ 7.1 CNY); daytime work (no DeepSeek night discount); statistically each project fails more than 3 times, conservatively counted here as 3 failures (1 success + 3 retries = 4 attempts), each attempt charging source tokens ×5 input and ×2 output, excluding cache and Batch discounts.
>
> No project appears out of nowhere; they are built through repeated failures, falls and retries, which is the normal state of AI-agent development. Before agents and AI, the author often overturned his own design and architecture; each overturn was progress and a fresh start, as can be seen in ZServer4D and in the evolution from ZNet to ZNetV2.

- Source size: about 2,617,001 tokens (sampled at 3.34 chars/token)
- Assumed token usage: input ≈ 52,340,035 tokens, output ≈ 20,936,014 tokens
- DeepSeek (deepseek-v4-pro daytime): ≈ ¥1,036 ($146)
- Claude (Claude Sonnet 5.5/5.6): ≈ ¥2,229 ($314)
- GPT (GPT-6.2 Sol): ≈ ¥2,229 ($314)

---

## All demo screenshots

Screenshots come from the `-smoke` self-test runs of the three Lazarus / FPC labs, converted to quality-50 JPG with the bundled raster library (MemoryRaster) and stored in `demo\screenshots\`.

**_001_GIF_InspectorLab**: GIF parsing / metadata / frame compositing lab; creates a built-in 4-frame animation at startup, `Run All Checks` runs 48 self-checks, `Open GIF...` opens and parses any GIF with a preview.

![](demo/screenshots/_001_GIF_InspectorLab.jpg)

**_002_GIF_EncoderLab**: GIF encoder / palette quantisation lab; verifies lossless exact palette, 256-colour quantisation, dithering, 16 colours, interlace, alpha transparency, comment and error handling in 22 checks; `Save Source As GIF...` saves the current encode.

![](demo/screenshots/_002_GIF_EncoderLab.jpg)

**_003_GIF_AnimatorLab**: GIF animation / frame optimisation lab; verifies delta optimisation size gain, pixel-exact per-frame readback, delta crop, transparent index, static-clip degradation and loop control in 21 checks; `Play Preview` plays the animation; `Save Clip As GIF...` saves the clip.

![](demo/screenshots/_003_GIF_AnimatorLab.jpg)

---

## License and legal risk self-assessment checklist

> This checklist is an engineering self-assessment, not legal advice and not a warranty of clean title; read the root `LICENSE`, `THIRD_PARTY_NOTICES.md` and `LICENSES/` before use or distribution.

- **Root license**: GPL-3.0-or-later (root `LICENSE`); third-party components in `dep\` keep their own licenses, recorded in `THIRD_PARTY_NOTICES.md` and `LICENSES/`.
- **Source redistribution**: keep the root `LICENSE`, copyright notices, source-file attribution and third-party notices; when modifying third-party files keep the original notices and state the changes.
- **Binary and model distribution**: ship this repository's license and third-party notices with any package; if a Release asset bundles third-party binaries, include their license texts and attribution as required upstream.
- **Commercial / closed-source distribution**: GPL code and derivatives cannot be relicensed as closed-source proprietary; provide the corresponding source under GPL and keep attribution. Check third-party compatibility item by item; replace or obtain a license for anything unresolved. The Serpent reference implementation in `dep\` has no settled license — replace or license it before commercial distribution.
- **Patents and standards**: the repository license grants no patent license; most GIF / LZW patents have expired, but check the situation in your jurisdiction and any later patents for FTO.
- **No warranty**: provided "as is", without warranty of merchantability, fitness for a particular purpose or non-infringement; use at your own risk.
- **Conclusion**: if you cannot accept any residual risk above, replace the component, obtain a license, or stop using / distributing the project.

## About the author

**老张 (QQ: 600585)**

Organised the pure-Pascal GIF codec, LZW, palette quantisation, delta animation optimisation and labs accumulated in the Z family into one self-contained repository: the Z base and raster-library dependencies are not stripped, and it compiles, runs and can be re-tuned right after cloning.

Issues, PRs and direct integration are welcome. Compile and verify your own scenario before adopting it; for third-party components and GIF patents, follow GPLv3 and local law.

**2026**, maintained continuously.