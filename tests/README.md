# tests —— 控制台自检（gif_selfcheck）

本目录放着不依赖 LCL / GUI 的纯控制台自检程序 `gif_selfcheck.pas`，用来在任意有 FPC 3.2.2（或兼容的 Delphi）的平台上验证 `src\` 的 GIF 编解码单元。它只引用 `GIF.Types`、`GIF.LZW`、`GIF.Decoder`、`GIF.Encoder`、`GIF`（通过 `Z.MemoryRaster.TMRaster` 交换像素），不依赖 `dep\` 之外的任何 C 库或 DLL。

## 构建与运行

Windows（FPC 3.2.2，`fpc.exe` 在 PATH 中）：

```bat
fpc -Mdelphi -Fu src -Fu dep -FU build\units -FE build\out tests\gif_selfcheck.pas
build\out\gif_selfcheck.exe build\out
```

Linux x86_64（FPC 3.2.2，需要资源编译器 `fpcres` 在 PATH 中）：

```sh
mkdir -p build/units build/out
fpc -Mdelphi -O1 -Fusrc -Fudep -FUbuild/units -FEbuild/out tests/gif_selfcheck.pas
./build/out/gif_selfcheck build/out
```

- 第一个命令行参数是输出目录（省略时写到 exe 所在目录的 `out\` 子目录）；程序会把测试生成的 `.gif` 与 `.raw` 中间文件写到那里，方便用其它工具（如 Pillow）交叉检查。
- 退出码 `0` 表示所有非 SKIP 项通过，非 `0` 表示存在 FAIL。
- 可选：把环境变量 `GIF_SAMPLES_DIR` 指向一个放置外部真实 GIF 样本的目录（`eg_jcm_avg_def.gif`、`eg1_rpm.gif`、`eg_jcm0.gif`），程序会额外做真实样本解析与逐帧解码检查；缺失时对应项打印 `SKIP`，不影响其余检查。

## 覆盖内容

| 分组 | 检查点 |
| --- | --- |
| B1 基础与往返 | 魔数嗅探、精确调色板单图 逐像素 0 diff 往返、`TGIFInfo` 字段与调色板表大小 |
| B2 量化 | 256 色中位切分量化 + k-means 精修，PSNR 阈值与唯一色数 ≤ 256 |
| B3 抖动 | Floyd–Steinberg 抖动，PSNR 阈值与唯一色数 ≤ 256 |
| B4 透明 | 低 alpha 映射透明索引，解码回 RGBA 逐像素一致 |
| B5 隔行 | 4-pass 隔行编码与逐行编码往返 0 diff |
| B6 动画优化 | 5 帧动画：循环次数、注释、逐帧 精确一致、帧延迟、delta 裁剪框、透明索引、子帧小于关键帧 |
| B7 关闭优化 | `OptimizeFrames=False` 的动画同样逐帧精确，且文件显著大于优化版 |
| B8 相同帧 | 连续相同帧退化为 1×1 透明帧并保留延迟；loop=0 写 NETSCAPE2.0 |
| B9 元数据 | 600 字节长注释往返；`LoopCount<0` 省略 NETSCAPE 扩展 |
| B10 错误处理 | 无帧编码、nil 栅格、帧尺寸不一致、垃圾数据均抛 `EGIFError` |
| 外部样本（可选） | `GIF_SAMPLES_DIR` 下的真实 GIF 解析与逐帧解码 |

## 最近一次实测

- **Windows x64，FPC 3.2.2**：`src` + `dep` + `tests` 编译通过，`gif_selfcheck.exe` 41 项全部 PASS（含 `GIF_SAMPLES_DIR` 外部样本），0 FAIL，exit 0；无外部样本复跑为 29 PASS / 0 FAIL / 3 SKIP。
- **Windows x86（Win32），FPC 3.2.2（`-Pi386 -Twin32`）**：编译通过，`gif_selfcheck` 29 PASS / 0 FAIL / 3 SKIP，exit 0。
- **Windows x64 / Win32，Delphi 37（dcc64 / dcc32）**：`src` + `dep` 编译通过（`-U` 需加 `src;dep` 与 Delphi RTL 的 `lib\Win64\release` 或 `lib\Win32\release`，并带 `-NS` 命名空间列表）；`gif_selfcheck` 29 PASS / 0 FAIL / 3 SKIP，exit 0；另控制台校验程序（精确调色板单图编码→嗅探→`GIFInfo`→逐像素回读）3 PASS / 0 FAIL，exit 0。
- **Linux x86_64，FPC 3.2.2**：`src` + `dep` 编译通过（`fpcres` 加入 PATH），`gif_selfcheck` 29 PASS / 0 FAIL（外部样本 3 项 SKIP，因未设置 `GIF_SAMPLES_DIR`），exit 0；生成的 9 个 GIF 输出经 Pillow 打开校验，尺寸/帧数/循环次数与预期一致。
- **FreeBSD x86_64 / macOS x86_64 / macOS arm64，FPC 3.3.1 交叉编译器**：编译与链接通过，分别产出 ELF 64-bit FreeBSD x86-64、Mach-O 64-bit x86_64、Mach-O 64-bit arm64 可执行文件（L2 编译级验证，未在目标系统运行）。
