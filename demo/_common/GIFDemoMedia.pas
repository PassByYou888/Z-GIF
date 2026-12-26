unit GIFDemoMedia;

{ Synthetic raster helpers shared by the Z-GIF demos.

  Every demo builds its own input frames in memory from these helpers, so
  the suite is self-contained: no sample files, no network and no external
  image tools are required. Rasters are plain Z.MemoryRaster.TMRaster
  instances (32-bit TRColor created with RColor from Z.Agg.Color32). }

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Classes, Math, Z.Core, Z.MemoryRaster, Z.Agg.Color32;

type
  TMRasterList = array of TMRaster;

function NewRaster(W, H: Integer): TMRaster;

{ Smooth three-channel gradient with thousands of distinct colors: forces the
  median-cut quantizer and is used for PSNR / dither checks. }
function MakeSpectrumRaster(W, H: Integer): TMRaster;

{ Flat-color poster with a few dozen distinct colors: small enough for the
  lossless exact-palette path of the encoder. }
function MakePosterRaster(W, H: Integer): TMRaster;

{ Opaque frame of a flat-color clip: static frame, grid and header plus a
  moving ball, a growing progress bar and a cycling accent block. Adjacent
  frames differ only inside a small region, which is exactly what the
  OptimizeFrames delta path compresses. }
function MakeBallFrame(W, H, AIndex, ACount: Integer): TMRaster;

{ Number of distinct RGB colors (alpha ignored). }
function CountUniqueColors(R: TMRaster): Integer;

{ Number of pixels whose RGB differs (alpha ignored). }
function DiffPixels(A, B: TMRaster): Integer;

{ PSNR in dB over RGB channels; returns 99 when the images are identical. }
function ComputePSNR(A, B: TMRaster): Double;

procedure DisposeRasterList(var A: TMRasterList);

{ Write a byte array to a file (creates or overwrites). }
procedure SaveBytesToFile(const AFileName: string; const AData: TBytes);

{ Fill an axis-aligned rectangle of R with C (clipped to the raster). }
procedure FillPixels(R: TMRaster; AX, AY, AW, AH: Integer; C: TRColor);

{ Read a whole file into a byte array (empty when the file is missing). }
function ReadFileBytes(const AFileName: string): TBytes;

implementation

function NewRaster(W, H: Integer): TMRaster;
begin
  Result := TMRaster.Create;
  Result.SetSize(W, H);
end;

function MakeSpectrumRaster(W, H: Integer): TMRaster;
var
  x, y: Integer;
  row: PRColorArray;
  r, g, b: Byte;
begin
  Result := NewRaster(W, H);
  for y := 0 to H - 1 do
    begin
      row := Result.ScanLine[y];
      for x := 0 to W - 1 do
        begin
          r := Byte((x * 255) div Max(1, W - 1));
          g := Byte((y * 255) div Max(1, H - 1));
          b := Byte(((x + y) * 255) div Max(1, W + H - 2));
          { Diagonal stripe keeps the gradient non-separable so palette
            quantization has to work on all three channels. }
          if ((x div 8) + (y div 8)) and 1 = 1 then
            b := Byte(255 - (b shr 1));
          row^[x] := RColor(r, g, b, 255);
        end;
    end;
end;

function MakePosterRaster(W, H: Integer): TMRaster;
const
  PalCount = 32;
var
  x, y, idx: Integer;
  row: PRColorArray;
  pal: array [0 .. PalCount - 1] of TRColor;
  i: Integer;
begin
  for i := 0 to PalCount - 1 do
    pal[i] := RColor(Byte(20 + (i * 53) mod 220),
      Byte(30 + (i * 97) mod 200),
      Byte(40 + (i * 149) mod 190), 255);
  Result := NewRaster(W, H);
  for y := 0 to H - 1 do
    begin
      row := Result.ScanLine[y];
      for x := 0 to W - 1 do
        begin
          idx := ((x div 12) + (y div 10) * 3 + ((x * y) div 61)) mod PalCount;
          row^[x] := pal[idx];
        end;
    end;
end;

function MakeBallFrame(W, H, AIndex, ACount: Integer): TMRaster;
const
  ClrBack = $0016120A;      { packed $00RRGGBB reference constants }
  ClrPanel = $0036241E;
  ClrGrid = $00402C24;
  ClrHeader = $0080602A;
  ClrBall = $003CC8F0;
  ClrBallHi = $008CE0FF;
  ClrBar = $0050D060;
  ClrBarBg = $00402C24;
var
  x, y, cx, cy, r2, dx, dy, dist: Integer;
  row: PRColorArray;
  accent: TRColor;
  barW, ballX, ballY: Integer;
  t: Integer;

  function Mix(const RGB: LongWord; A: Byte): TRColor;
  begin
    Result := RColor(Byte((RGB shr 16) and $FF), Byte((RGB shr 8) and $FF),
      Byte(RGB and $FF), A);
  end;

begin
  Result := NewRaster(W, H);
  if ACount < 1 then
    ACount := 1;
  if AIndex < 0 then
    AIndex := 0;
  if AIndex >= ACount then
    AIndex := ACount - 1;
  case AIndex mod 5 of
    0: accent := Mix($00F0C83C, 255);
    1: accent := Mix($003CC8F0, 255);
    2: accent := Mix($0068E068, 255);
    3: accent := Mix($00F07878, 255);
  else
    accent := Mix($00C878F0, 255);
  end;
  for y := 0 to H - 1 do
    begin
      row := Result.ScanLine[y];
      for x := 0 to W - 1 do
        begin
          { Static body: dark background with a framed panel and a 16 px grid
            inside the panel. This area never changes between frames. }
          row^[x] := Mix(ClrBack, 255);
          if (x >= 8) and (x < W - 8) and (y >= 24) and (y < H - 8) then
            row^[x] := Mix(ClrPanel, 255);
          if ((x = 8) or (x = W - 9) or (y = 24) or (y = H - 9)) and
            (x >= 8) and (x <= W - 9) and (y >= 24) and (y <= H - 9) then
            row^[x] := accent;
          if (x >= 8) and (x < W - 8) and (y >= 24) and (y < H - 8) and
            (((x - 8) mod 16 = 0) or ((y - 24) mod 16 = 0)) then
            row^[x] := Mix(ClrGrid, 255);
        end;
    end;
  { Static header bar with a fixed highlight: does not move between frames. }
  for y := 4 to 18 do
    begin
      row := Result.ScanLine[y];
      for x := 12 to W - 13 do
        if (y = 4) or (y = 18) then
          row^[x] := Mix(ClrBack, 255)
        else
          row^[x] := Mix(ClrHeader, 255);
    end;

  { Moving parts: ball, progress bar and accent block. }
  ballX := 20 + ((W - 56) * AIndex) div Max(1, ACount - 1);
  ballY := 36 + ((H - 96) * (AIndex mod 2)) div Max(1, 1);
  r2 := 14 * 14;
  cx := ballX + 14;
  cy := ballY + 14;
  for y := Max(24, ballY) to Min(H - 10, ballY + 28) do
    begin
      row := Result.ScanLine[y];
      for x := Max(9, ballX) to Min(W - 10, ballX + 28) do
        begin
          dx := x - cx;
          dy := y - cy;
          dist := dx * dx + dy * dy;
          if dist <= r2 then
            begin
              if dist <= (r2 div 4) then
                row^[x] := Mix(ClrBallHi, 255)
              else
                row^[x] := Mix(ClrBall, 255);
            end;
        end;
    end;
  { Progress bar grows from left to right along the bottom of the panel. }
  barW := ((W - 40) * (AIndex + 1)) div ACount;
  for y := H - 28 to H - 15 do
    begin
      row := Result.ScanLine[y];
      for x := 20 to W - 21 do
        if (y = H - 28) or (y = H - 15) then
          row^[x] := Mix(ClrBack, 255)
        else if x < 20 + barW then
          row^[x] := Mix(ClrBar, 255)
        else
          row^[x] := Mix(ClrBarBg, 255);
    end;
  { Cycling accent block in the top-right corner of the panel. }
  for y := 30 to 46 do
    begin
      row := Result.ScanLine[y];
      for x := W - 46 to W - 30 do
        row^[x] := accent;
    end;
  t := 0;
  if t = 1 then ;
end;

function ColorKeyOf(C: TRColor): LongWord;
begin
  Result := C and $00FFFFFF;
end;

function CountUniqueColors(R: TMRaster): Integer;
var
  seen: TStringList;
  x, y: Integer;
  row: PRColorArray;
  key: string;
begin
  { A hash set keyed by the 24-bit color. TStringList is only used as a
    convenience lookup; the workload is at most a few hundred thousand
    pixels, good enough for a demo diagnostic. }
  seen := TStringList.Create;
  try
    seen.CaseSensitive := True;
    seen.Sorted := True;
    seen.Duplicates := dupIgnore;
    for y := 0 to R.Height - 1 do
      begin
        row := R.ScanLine[y];
        for x := 0 to R.Width - 1 do
          begin
            key := IntToHex(ColorKeyOf(row^[x]), 6);
            if seen.IndexOf(key) < 0 then
              seen.Add(key);
          end;
      end;
    Result := seen.Count;
  finally
    seen.Free;
  end;
end;

function DiffPixels(A, B: TMRaster): Integer;
var
  x, y: Integer;
  ra, rb: PRColorArray;
begin
  Result := 0;
  if (A.Width <> B.Width) or (A.Height <> B.Height) then
    begin
      Result := MaxInt;
      Exit;
    end;
  for y := 0 to A.Height - 1 do
    begin
      ra := A.ScanLine[y];
      rb := B.ScanLine[y];
      for x := 0 to A.Width - 1 do
        if ColorKeyOf(ra^[x]) <> ColorKeyOf(rb^[x]) then
          Inc(Result);
    end;
end;

function ComputePSNR(A, B: TMRaster): Double;
var
  x, y: Integer;
  ra, rb: PRColorArray;
  ca, cb: TRColor;
  dr, dg, db: Integer;
  se: Double;
  n: Int64;
begin
  se := 0;
  n := 0;
  for y := 0 to A.Height - 1 do
    begin
      ra := A.ScanLine[y];
      rb := B.ScanLine[y];
      for x := 0 to A.Width - 1 do
        begin
          ca := ra^[x];
          cb := rb^[x];
          dr := Integer((ca shr 16) and $FF) - Integer((cb shr 16) and $FF);
          dg := Integer((ca shr 8) and $FF) - Integer((cb shr 8) and $FF);
          db := Integer(ca and $FF) - Integer(cb and $FF);
          se := se + dr * dr + dg * dg + db * db;
          Inc(n, 3);
        end;
    end;
  if se <= 0 then
    Result := 99
  else
    Result := 10 * Log10(255 * 255 / (se / n));
end;

procedure DisposeRasterList(var A: TMRasterList);
var
  i: Integer;
begin
  for i := 0 to High(A) do
    if A[i] <> nil then
      DisposeObject(A[i]);
  SetLength(A, 0);
end;

procedure SaveBytesToFile(const AFileName: string; const AData: TBytes);
var
  fs: TFileStream;
begin
  fs := TFileStream.Create(AFileName, fmCreate);
  try
    if Length(AData) > 0 then
      fs.WriteBuffer(AData[0], Length(AData));
  finally
    fs.Free;
  end;
end;

procedure FillPixels(R: TMRaster; AX, AY, AW, AH: Integer; C: TRColor);
var
  x, y, x0, x1, y0, y1: Integer;
  row: PRColorArray;
begin
  x0 := Max(0, AX);
  y0 := Max(0, AY);
  x1 := Min(R.Width, AX + AW);
  y1 := Min(R.Height, AY + AH);
  for y := y0 to y1 - 1 do
    begin
      row := R.ScanLine[y];
      for x := x0 to x1 - 1 do
        row^[x] := C;
    end;
end;

function ReadFileBytes(const AFileName: string): TBytes;
var
  fs: TFileStream;
begin
  SetLength(Result, 0);
  if not FileExists(AFileName) then
    Exit;
  fs := TFileStream.Create(AFileName, fmOpenRead or fmShareDenyWrite);
  try
    SetLength(Result, fs.Size);
    if fs.Size > 0 then
      fs.ReadBuffer(Result[0], fs.Size);
  finally
    fs.Free;
  end;
end;

end.