program gif_selfcheck;
{$IFDEF FPC}
{$MODE DELPHI}
{$ENDIF}
{$H+}

uses
  {$IFDEF UNIX}cthreads,{$ENDIF}
  SysUtils, Classes, Math, Z.Core, Z.MemoryRaster, Z.Agg.Color32,
  GIF.Types, GIF.LZW, GIF.Decoder, GIF.Encoder, GIF;

var
  gPass, gFail: Integer;
  gOutDir: string;
  gSampleDir: string;

procedure Check(ACond: Boolean; const AName: string);
begin
  if ACond then
    begin
      Inc(gPass);
      WriteLn('PASS ', AName);
    end
  else
    begin
      Inc(gFail);
      WriteLn('FAIL ', AName);
    end;
end;

function NewRaster(W, H: Integer): TMRaster;
begin
  Result := TMRaster.Create;
  Result.SetSize(W, H);
end;

procedure WriteRawBytes(const AFileName: string; const AData: TBytes);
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

procedure WriteRasterRaw(const AFileName: string; R: TMRaster);
var
  fs: TFileStream;
  x, y, i: Integer;
  row: PRColorArray;
  buf: array of Byte;
begin
  SetLength(buf, R.Width * R.Height * 4);
  i := 0;
  for y := 0 to R.Height - 1 do
    begin
      row := R.ScanLine[y];
      for x := 0 to R.Width - 1 do
        begin
          { TRColor memory is BGRA; dump as R, G, B, A bytes. }
          buf[i] := Byte((row^[x] shr 16) and $FF);
          buf[i + 1] := Byte((row^[x] shr 8) and $FF);
          buf[i + 2] := Byte(row^[x] and $FF);
          buf[i + 3] := Byte((row^[x] shr 24) and $FF);
          Inc(i, 4);
        end;
    end;
  fs := TFileStream.Create(AFileName, fmCreate);
  try
    if Length(buf) > 0 then
      fs.WriteBuffer(buf[0], Length(buf));
  finally
    fs.Free;
  end;
end;

{ Compare RGB (and optionally alpha) of two same-size rasters; returns
  number of differing pixels. }
function DiffRasters(A, B: TMRaster; ACheckAlpha: Boolean): Integer;
var
  x, y: Integer;
  ra, rb: PRColorArray;
  ca, cb: TRColor;
  da, db: Integer;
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
        begin
          ca := ra^[x];
          cb := rb^[x];
          if ACheckAlpha then
            begin
              if ca <> cb then
                Inc(Result);
            end
          else
            begin
              da := ca and $00FFFFFF;
              db := cb and $00FFFFFF;
              if da <> db then
                Inc(Result);
            end;
        end;
    end;
end;

function CountUniqueColors(R: TMRaster): Integer;
var
  x, y, i, h: Integer;
  row: PRColorArray;
  keys: array of LongWord;
  used: array of Byte;
  cap, cnt: Integer;
  c: LongWord;
  fnv: LongWord;

  procedure Insert(CV: LongWord);
  var
    hh: LongWord;
  begin
    hh := LongWord((UInt64(CV) * 40503) shr 7) and LongWord(cap - 1);
    while used[hh] <> 0 do
      begin
        if keys[hh] = CV then
          Exit;
        hh := (hh + 1) and LongWord(cap - 1);
      end;
    used[hh] := 1;
    keys[hh] := CV;
    Inc(cnt);
  end;

begin
  cap := 1;
  while cap < R.Width * R.Height * 2 do
    cap := cap * 2;
  if cap < 4096 then
    cap := 4096;
  SetLength(keys, cap);
  SetLength(used, cap);
  FillChar(used[0], cap, 0);
  cnt := 0;
  for y := 0 to R.Height - 1 do
    begin
      row := R.ScanLine[y];
      for x := 0 to R.Width - 1 do
        begin
          c := row^[x] and $00FFFFFF;
          Insert(c);
        end;
    end;
  Result := cnt;
end;

{ Mean squared error on RGB between two same-size rasters. }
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
          dr := Integer(ca and $FF) - Integer(cb and $FF);
          dg := Integer((ca shr 8) and $FF) - Integer((cb shr 8) and $FF);
          db := Integer((ca shr 16) and $FF) - Integer((cb shr 16) and $FF);
          se := se + dr * dr + dg * dg + db * db;
          Inc(n, 3);
        end;
    end;
  if se <= 0 then
    Result := 99
  else
    Result := 10 * Log10(255 * 255 / (se / n));
end;

function MakeExactRaster(W, H: Integer; ASeed: Integer): TMRaster;
var
  x, y, cell: Integer;
  row: PRColorArray;
  pal: array [0 .. 15] of TRColor;
  i: Integer;
begin
  Result := NewRaster(W, H);
  for i := 0 to 15 do
    pal[i] := RColor(Byte((i * 37 + 20 + ASeed * 13) mod 256),
      Byte((i * 71 + 40 + ASeed * 29) mod 256),
      Byte((i * 113 + 60 + ASeed * 41) mod 256), 255);
  for y := 0 to H - 1 do
    begin
      row := Result.ScanLine[y];
      for x := 0 to W - 1 do
        begin
          cell := ((x div 3) + (y div 5) * 2 + ((x * y) div 17) + ASeed) and 15;
          row^[x] := pal[cell];
        end;
    end;
end;

function MakeGradientRaster(W, H: Integer): TMRaster;
var
  x, y: Integer;
  row: PRColorArray;
begin
  Result := NewRaster(W, H);
  for y := 0 to H - 1 do
    begin
      row := Result.ScanLine[y];
      for x := 0 to W - 1 do
        row^[x] := RColor(Byte((x * 255) div (W - 1)),
          Byte((y * 255) div (H - 1)),
          Byte(((x + y) * 255) div (W + H - 2)), 255);
    end;
end;

procedure TestExternalGIF(const APath, ATag: string);
var
  info: TGIFInfo;
  r: TMRaster;
  frames: TRasterArray;
  i: Integer;
  ok: Boolean;
begin
  if not FileExists(APath) then
    begin
      WriteLn('SKIP missing ', APath);
      Exit;
    end;
  WriteLn('--- external GIF: ', APath);
  info := GIFInfoFromFile(APath);
  WriteLn('  version=', GIFVersionName(info.Version), ' size=', info.Width, 'x', info.Height,
    ' frames=', info.FrameCount, ' loop=', info.LoopCount, ' loopExt=', info.HasLoopExtension,
    ' gct=', info.HasGlobalPalette, ' gctSize=', info.GlobalPaletteSize,
    ' totalDelayCs=', info.TotalDelayCs, ' app=', info.Application);
  Check(GIFIsGIFFile(APath), 'ext sniff ' + ATag);
  Check((info.FrameCount > 0) and (info.Width > 0) and (info.Height > 0), 'ext info ' + ATag);
  frames := GIFFileToRasters(APath);
  ok := Length(frames) = info.FrameCount;
  for i := 0 to High(frames) do
    if (frames[i] = nil) or (frames[i].Width <> info.Width) or (frames[i].Height <> info.Height) then
      ok := False;
  Check(ok, 'ext decode all frames ' + ATag + ' n=' + IntToStr(Length(frames)));
  if Length(frames) > 0 then
    begin
      WriteRasterRaw(gOutDir + 'dec_' + ATag + '_f0.raw', frames[0]);
      WriteRasterRaw(gOutDir + 'dec_' + ATag + '_flast.raw', frames[High(frames)]);
      for i := 0 to High(frames) do
        DisposeObject(frames[i]);
    end;

  r := GIFFileToRaster(APath, info.FrameCount - 1);
  Check((r <> nil) and (r.Width = info.Width) and (r.Height = info.Height), 'ext single last frame ' + ATag);
  DisposeObject(r);
end;

var
  r, r2, r3, r4, r5, rdec: TMRaster;
  data: TBytes;
  enc: TGIFEncoder;
  opt: TGIFEncoderOptions;
  frames, rasters: TRasterArray;
  inf: TGIFInfo;
  fi: TGIFFrameInfo;
  dec: TGIFDecoder;
  i, x, y, diffs, uniqueColors: Integer;
  ok: Boolean;
  psnr: Double;
  sizeOpt, sizeNoOpt: Int64;
  raised: Boolean;
  row: PRColorArray;
  s: string;
  fs: TFileStream;
  i2: Int64;
begin
  gPass := 0;
  gFail := 0;
  gOutDir := IncludeTrailingPathDelimiter(ExtractFileDir(ParamStr(0)));
  gOutDir := gOutDir + 'out' + PathDelim;
  gSampleDir := IncludeTrailingPathDelimiter(GetEnvironmentVariable('GIF_SAMPLES_DIR'));
  if ParamCount >= 1 then
    gOutDir := IncludeTrailingPathDelimiter(ParamStr(1));
  ForceDirectories(gOutDir);
  WriteLn('out dir: ', gOutDir);

  { ---------- A. External GIF decoding ---------- }
  { Optional external corpus: set GIF_SAMPLES_DIR to a folder containing
    eg_jcm_avg_def.gif, eg1_rpm.gif and eg_jcm0.gif; missing files are skipped. }
  TestExternalGIF(gSampleDir + 'eg_jcm_avg_def.gif', 'eg_jcm_avg_def');
  TestExternalGIF(gSampleDir + 'eg1_rpm.gif', 'eg1_rpm');
  TestExternalGIF(gSampleDir + 'eg_jcm0.gif', 'eg_jcm0');

  { ---------- B1. Exact palette lossless roundtrip ---------- }
  r := MakeExactRaster(64, 48, 1);
  data := RasterToGIFBytes(r);
  Check(GIFIsGIFBytes(data), 'B1 sniff encoded');
  Check(GIFIsGIF(@data[0], Length(data)), 'B1 sniff ptr');
  WriteRawBytes(gOutDir + 't_exact.gif', data);
  rdec := GIFBytesToRaster(data);
  Check(DiffRasters(r, rdec, True) = 0, 'B1 exact roundtrip diffs=' + IntToStr(DiffRasters(r, rdec, True)));
  WriteRasterRaw(gOutDir + 't_exact.raw', r);
  inf := GIFInfoFromBytes(data);
  Check((inf.Version = gvGIF89a) and (inf.FrameCount = 1) and
    (inf.Width = 64) and (inf.Height = 48), 'B1 info');
  Check((inf.Version = gvGIF89a) and (inf.GlobalPaletteSize <= 16), 'B1 palette size=' + IntToStr(inf.GlobalPaletteSize));
  DisposeObject(rdec);

  { ---------- B2. Quantized >256 colors ---------- }
  DisposeObject(r);
  r := MakeGradientRaster(160, 120);
  data := RasterToGIFBytes(r, False);
  WriteRawBytes(gOutDir + 't_quant.gif', data);
  rdec := GIFBytesToRaster(data);
  psnr := ComputePSNR(r, rdec);
  uniqueColors := CountUniqueColors(rdec);
  WriteLn('  B2 quantized psnr=', FormatFloat('0.00', psnr), ' unique=', uniqueColors, ' bytes=', Length(data));
  Check(uniqueColors <= 256, 'B2 quantized colors <=256 (' + IntToStr(uniqueColors) + ')');
  Check(psnr > 28, 'B2 psnr ' + FormatFloat('0.00', psnr));
  DisposeObject(rdec);

  { ---------- B3. Dithering ---------- }
  enc := TGIFEncoder.Create;
  try
    opt := enc.Options;
    opt.Dither := True;
    opt.LoopCount := -1;
    enc.Options := opt;
    enc.AddFrame(r, 10);
    data := enc.EncodeToBytes;
  finally
    DisposeObject(enc);
  end;
  WriteRawBytes(gOutDir + 't_dither.gif', data);
  rdec := GIFBytesToRaster(data);
  psnr := ComputePSNR(r, rdec);
  uniqueColors := CountUniqueColors(rdec);
  WriteLn('  B3 dithered psnr=', FormatFloat('0.00', psnr), ' unique=', uniqueColors, ' bytes=', Length(data));
  Check(uniqueColors <= 256, 'B3 dither colors <=256 (' + IntToStr(uniqueColors) + ')');
  Check(psnr > 25, 'B3 dither psnr ' + FormatFloat('0.00', psnr));
  DisposeObject(rdec);
  DisposeObject(r);

  { ---------- B4. Transparency + soft alpha ---------- }
  r := NewRaster(80, 60);
  for y := 0 to r.Height - 1 do
    begin
      row := r.ScanLine[y];
      for x := 0 to r.Width - 1 do
        begin
          if x < 30 then
            row^[x] := RColor(200, 30, 40, 255)
          else if x < 50 then
            row^[x] := RColor(10, 200, 30, 255)
          else
            row^[x] := RColor(10, 20, 220, 0);
        end;
    end;
  WriteRasterRaw(gOutDir + 't_alpha_expected_rgba.raw', r);
  data := RasterToGIFBytes(r, False);
  WriteRawBytes(gOutDir + 't_alpha.gif', data);
  inf := GIFInfoFromBytes(data);
  rdec := GIFBytesToRaster(data);
  diffs := 0;
  for y := 0 to r.Height - 1 do
    begin
      for x := 0 to r.Width - 1 do
        begin
          row := r.ScanLine[y];
          if x < 50 then
            begin
              if (row^[x] and $00FFFFFF) <> (r.ScanLine[y]^[x] and $00FFFFFF) then
                Inc(diffs);
              if (rdec.ScanLine[y]^[x] shr 24) <> 255 then
                Inc(diffs);
            end
          else
            begin
              if (rdec.ScanLine[y]^[x] shr 24) <> 0 then
                Inc(diffs);
            end;
        end;
    end;
  { above compares r to itself for opaque check; do explicit compare rdec vs r for x<50 }
  diffs := 0;
  for y := 0 to r.Height - 1 do
    begin
      for x := 0 to r.Width - 1 do
        begin
          if x < 30 then
            begin
              if (r.ScanLine[y]^[x] and $00FFFFFF) <> (rdec.ScanLine[y]^[x] and $00FFFFFF) then Inc(diffs);
              if (rdec.ScanLine[y]^[x] shr 24) <> 255 then Inc(diffs);
            end
          else if x < 50 then
            begin
              if (r.ScanLine[y]^[x] and $00FFFFFF) <> (rdec.ScanLine[y]^[x] and $00FFFFFF) then Inc(diffs);
              if (rdec.ScanLine[y]^[x] shr 24) <> 255 then Inc(diffs);
            end
          else
            begin
              if (rdec.ScanLine[y]^[x] shr 24) <> 0 then Inc(diffs);
            end;
        end;
    end;
  Check(diffs = 0, 'B4 alpha/transparency diffs=' + IntToStr(diffs));
  WriteRasterRaw(gOutDir + 't_alpha_dec.raw', rdec);
  DisposeObject(rdec);
  DisposeObject(r);

  { ---------- B5. Interlaced odd-size exact ---------- }
  r := MakeExactRaster(37, 29, 3);
  enc := TGIFEncoder.Create;
  try
    opt := enc.Options;
    opt.Interlaced := True;
    opt.LoopCount := -1;
    enc.Options := opt;
    enc.AddFrame(r, 10);
    data := enc.EncodeToBytes;
  finally
    DisposeObject(enc);
  end;
  WriteRawBytes(gOutDir + 't_interlace.gif', data);
  rdec := GIFBytesToRaster(data);
  Check(DiffRasters(r, rdec, True) = 0, 'B5 interlace roundtrip diffs=' + IntToStr(DiffRasters(r, rdec, True)));
  WriteRasterRaw(gOutDir + 't_interlace.raw', r);
  DisposeObject(rdec);
  DisposeObject(r);

  { ---------- B6. Animation with delta optimization ---------- }
  SetLength(frames, 5);
  for i := 0 to 4 do
    frames[i] := MakeExactRaster(96, 64, 10);
  { make frames 1..4 differ only in a small moving square }
  for i := 1 to 4 do
    begin
      for y := 10 to 19 do
        begin
          row := frames[i].ScanLine[y];
          for x := (10 + i * 8) to (19 + i * 8) do
            row^[x] := RColor(255, 255, 0, 255);
        end;
    end;
  for i := 0 to 4 do
    WriteRasterRaw(gOutDir + 't_anim_f' + IntToStr(i) + '.raw', frames[i]);

  enc := TGIFEncoder.Create;
  try
    opt := enc.Options;
    opt.OptimizeFrames := True;
    opt.LoopCount := 3;
    opt.Comment := 'Z-GIF pure Pascal animation test';
    enc.Options := opt;
    for i := 0 to 4 do
      enc.AddFrame(frames[i], 4 + i * 2);
    data := enc.EncodeToBytes;
  finally
    DisposeObject(enc);
  end;
  sizeOpt := Length(data);
  WriteRawBytes(gOutDir + 't_anim.gif', data);
  inf := GIFInfoFromBytes(data);
  Check((inf.FrameCount = 5) and (inf.HasLoopExtension) and (inf.LoopCount = 3), 'B6 anim info loop=' + IntToStr(inf.LoopCount));
  Check(inf.Comment = 'Z-GIF pure Pascal animation test', 'B6 comment roundtrip');
  rasters := GIFBytesToRasters(data);
  ok := Length(rasters) = 5;
  if ok then
    for i := 0 to 4 do
      if DiffRasters(frames[i], rasters[i], True) <> 0 then
        begin
          ok := False;
          WriteLn('  B6 frame ', i, ' diffs=', DiffRasters(frames[i], rasters[i], True));
        end;
  Check(ok, 'B6 optimized animation frames exact');
  if ok then
    for i := 0 to 4 do
      DisposeObject(rasters[i]);
  rasters := nil;
  { delays and per-frame compressed sizes }
  begin
    dec := TGIFDecoder.Create;
    try
      dec.LoadFromMemory(data);
      ok := True;
      for i := 0 to 4 do
        begin
          fi := dec.FrameInfo(i);
          if fi.DelayCs <> 4 + i * 2 then ok := False;
          WriteLn('  B6 frame ', i, ' crop=', fi.Left, ',', fi.Top, ',', fi.Width, 'x', fi.Height,
            ' delay=', fi.DelayCs, ' lzw=', fi.CompressedSize, ' transparent=', fi.HasTransparency,
            ' disposal=', GIFDisposalName(fi.Disposal));
        end;
      Check(ok, 'B6 delays preserved');
      fi := dec.FrameInfo(2);
      Check(fi.Width <= 48, 'B6 delta crop width=' + IntToStr(fi.Width));
      Check(fi.HasTransparency, 'B6 delta frame uses transparency');
      Check(fi.CompressedSize < dec.FrameInfo(0).CompressedSize div 2, 'B6 delta smaller than key frame');
    finally
      DisposeObject(dec);
    end;
  end;

  { ---------- B7. Same animation without optimization ---------- }
  enc := TGIFEncoder.Create;
  try
    opt := enc.Options;
    opt.OptimizeFrames := False;
    opt.LoopCount := 3;
    enc.Options := opt;
    for i := 0 to 4 do
      enc.AddFrame(frames[i], 4 + i * 2);
    data := enc.EncodeToBytes;
  finally
    DisposeObject(enc);
  end;
  sizeNoOpt := Length(data);
  WriteRawBytes(gOutDir + 't_anim_noopt.gif', data);
  rasters := GIFBytesToRasters(data);
  ok := Length(rasters) = 5;
  if ok then
    for i := 0 to 4 do
      if DiffRasters(frames[i], rasters[i], True) <> 0 then
        ok := False;
  Check(ok, 'B7 non-optimized animation frames exact');
  WriteLn('  B7 size optimized=', sizeOpt, ' non-optimized=', sizeNoOpt);
  Check(sizeOpt < sizeNoOpt, 'B7 delta optimization shrinks file');
  if Length(rasters) > 0 then
    for i := 0 to High(rasters) do
      DisposeObject(rasters[i]);
  rasters := nil;

  { ---------- B8. Identical consecutive frames ---------- }
  enc := TGIFEncoder.Create;
  try
    opt := enc.Options;
    opt.OptimizeFrames := True;
    opt.LoopCount := 0;
    enc.Options := opt;
    enc.AddFrame(frames[0], 5);
    enc.AddFrame(frames[0], 7);
    enc.AddFrame(frames[1], 9);
    data := enc.EncodeToBytes;
  finally
    DisposeObject(enc);
  end;
  WriteRawBytes(gOutDir + 't_same.gif', data);
  rasters := GIFBytesToRasters(data);
  ok := Length(rasters) = 3;
  if ok then
    begin
      if DiffRasters(frames[0], rasters[0], True) <> 0 then ok := False;
      if DiffRasters(frames[0], rasters[1], True) <> 0 then ok := False;
      if DiffRasters(frames[1], rasters[2], True) <> 0 then ok := False;
    end;
  Check(ok, 'B8 identical frames roundtrip');
  begin
    dec := TGIFDecoder.Create;
    try
      dec.LoadFromMemory(data);
      Check((dec.FrameInfo(1).Width = 1) and (dec.FrameInfo(1).Height = 1) and
        (dec.FrameInfo(1).DelayCs = 7), 'B8 identical frame is 1x1 transparent with delay=7');
      Check(dec.Info.LoopCount = 0, 'B8 loop 0 infinite');
    finally
      DisposeObject(dec);
    end;
  end;
  if Length(rasters) > 0 then
    for i := 0 to High(rasters) do
      DisposeObject(rasters[i]);
  rasters := nil;

  { ---------- B9. Long comment > 255 chars ---------- }
  s := '';
  for i := 1 to 600 do
    s := s + Chr(Ord('A') + (i mod 26));
  enc := TGIFEncoder.Create;
  try
    opt := enc.Options;
    opt.Comment := s;
    opt.LoopCount := -1;
    enc.Options := opt;
    enc.AddFrame(frames[0], 10);
    data := enc.EncodeToBytes;
  finally
    DisposeObject(enc);
  end;
  WriteRawBytes(gOutDir + 't_comment.gif', data);
  inf := GIFInfoFromBytes(data);
  Check(inf.Comment = s, 'B9 long comment roundtrip len=' + IntToStr(Length(inf.Comment)));
  Check(not inf.HasLoopExtension, 'B9 LoopCount<0 omits NETSCAPE ext');

  { ---------- B10. Error handling ---------- }
  enc := TGIFEncoder.Create;
  raised := False;
  try
    try
      enc.EncodeToBytes;
    except
      on E: EGIFError do raised := True;
    end;
    Check(raised, 'B10 encode with no frames raises EGIFError');
    raised := False;
    try
      enc.AddFrame(nil);
    except
      on E: EGIFError do raised := True;
    end;
    Check(raised, 'B10 nil raster raises EGIFError');
    enc.AddFrame(frames[0], 10);
  finally
    DisposeObject(enc);
  end;

  { mismatched frame size }
  enc := TGIFEncoder.Create;
  try
    enc.AddFrame(frames[0], 10);
    raised := False;
    try
      try
        enc.AddFrame(MakeExactRaster(10, 10, 1), 10);
      except
        on E: EGIFError do raised := True;
      end;
    finally
      { leaked 10x10 if added; acceptable in test but clean via temp variable }
    end;
    Check(raised, 'B10 mismatched frame size raises EGIFError');
  finally
    DisposeObject(enc);
  end;

  { decode garbage }
  raised := False;
  try
    try
      SetLength(data, 10);
      data[0] := Ord('N');
      GIFBytesToRaster(data);
    except
      on E: EGIFError do raised := True;
    end;
    Check(raised, 'B10 garbage data raises EGIFError');
  finally
  end;

  WriteLn('==== SUMMARY pass=', gPass, ' fail=', gFail, ' ====');
  if gFail > 0 then
    Halt(1);
end.