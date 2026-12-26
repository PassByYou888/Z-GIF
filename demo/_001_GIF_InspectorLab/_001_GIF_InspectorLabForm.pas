unit _001_GIF_InspectorLabForm;

{ Demo 001 - Z-GIF Inspector Lab.

  Builds a small animated GIF89a in memory with the Z-GIF encoder, then
  parses it back with TGIFDecoder: header version, logical screen, global
  palette, loop / comment extensions, per-frame rectangles, local palettes,
  delays, disposal methods and compressed payload sizes. Every frame is
  composited to a TMRaster and shown in the preview area. }

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Classes, Forms, Controls, StdCtrls, Dialogs, Graphics,
  Z.Core, Z.MemoryRaster, Z.Agg.Color32,
  GIF.Types, GIF.LZW, GIF.Decoder, GIF.Encoder, GIF,
  GIFDemoBase, GIFDemoMedia;

type
  TGIFInspectorForm = class(TGIFDemoForm)
  private
    FSamplePath: string;
    FPreviewFrame: TMRaster;
    procedure ActionRunAll(Sender: TObject);
    procedure ActionOpen(Sender: TObject);
    procedure BuildBuiltInSample(const APath: string);
    procedure InspectSample(const APath: string);
    procedure OpenExternal(const APath: string);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    function RunSmoke: Integer; override;
  end;

implementation

constructor TGIFInspectorForm.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FPreviewFrame := nil;
  SetupDemo('GIF Inspector Lab',
    'GIF87a/89a parser, per-frame metadata, LZW decode and animation compositing',
    'Inspect a standard GIF file end to end: header, palette, extensions, every frame rectangle and the composited frames.',
    'Click "Run All Checks" to build a built-in sample, inspect it and verify the decoder (or use "-smoke"); click "Open GIF..." to inspect any .gif file.');
  EnablePreview('Decoded frame preview');
  AddButton('Run All Checks', @ActionRunAll);
  AddButton('Open GIF...', @ActionOpen);
end;

destructor TGIFInspectorForm.Destroy;
begin
  if FPreviewFrame <> nil then
    DisposeObject(FPreviewFrame);
  inherited Destroy;
end;

procedure TGIFInspectorForm.BuildBuiltInSample(const APath: string);
var
  enc: TGIFEncoder;
  opt: TGIFEncoderOptions;
  frame: TMRaster;
  i: Integer;
begin
  enc := TGIFEncoder.Create;
  try
    opt := enc.Options;
    opt.MaxColors := 256;
    opt.Dither := False;
    opt.OptimizeFrames := True;
    opt.Interlaced := False;
    opt.LoopCount := 2;
    opt.Comment := 'Z-GIF Inspector built-in sample';
    enc.Options := opt;
    for i := 0 to 3 do
      begin
        frame := MakeBallFrame(160, 112, i, 4);
        try
          enc.AddFrame(frame, 8 + i * 4);
        finally
          DisposeObject(frame);
        end;
      end;
    enc.SaveToFile(APath);
  finally
    DisposeObject(enc);
  end;
end;

procedure TGIFInspectorForm.InspectSample(const APath: string);
const
  ExpectDelay: array [0 .. 3] of Integer = (8, 12, 16, 20);
var
  dec: TGIFDecoder;
  info: TGIFInfo;
  fi: TGIFFrameInfo;
  frames: array [0 .. 3] of TMRaster;
  i, j, k: Integer;
  ok: Boolean;
  pal: TGIFColorArray;
  idx, seq, back: TBytes;
  lzwBytes: TBytes;
  raised: Boolean;
  r1, r2: TMRaster;
  gifData: TBytes;
begin
  LogLine('--- built-in sample: ' + ExtractFileName(APath) + ' (' + IntToStr(FileSizeOf(APath)) + ' bytes)');
  Check(GIFIsGIFBytes(TBytes(nil)) = False, 'sniff empty buffer is not a GIF');
  Check(GIFIsGIFFile(APath), 'sniff built-in GIF file', ExtractFileName(APath));

  dec := TGIFDecoder.Create;
  try
    dec.LoadFromFile(APath);
    Check(dec.Loaded, 'decoder loaded');
    info := dec.Info;
    LogLine(Format('header: version=%s canvas=%dx%d frames=%d loopExt=%s loop=%d gct=%s gctSize=%d bg=%d aspect=%d totalDelayCs=%d',
      [GIFVersionName(info.Version), info.Width, info.Height, info.FrameCount,
       BoolToStr(info.HasLoopExtension, True), info.LoopCount,
       BoolToStr(info.HasGlobalPalette, True), info.GlobalPaletteSize,
       info.BackgroundIndex, info.AspectRatio, info.TotalDelayCs]));
    LogLine('application=' + info.Application + ' comment=' + info.Comment);
    Check(info.Version = gvGIF89a, 'header is GIF89a');
    Check((info.Width = 160) and (info.Height = 112), 'logical screen 160x112',
      Format('%dx%d', [info.Width, info.Height]));
    Check(info.FrameCount = 4, 'frame count = 4', IntToStr(info.FrameCount));
    Check(info.HasLoopExtension and (info.LoopCount = 2), 'NETSCAPE2.0 loop = 2',
      IntToStr(info.LoopCount));
    Check(info.Comment = 'Z-GIF Inspector built-in sample', 'comment extension round-trip');
    Check(info.HasGlobalPalette and (info.GlobalPaletteSize >= 4) and (info.GlobalPaletteSize <= 256),
      'global color table present', 'entries=' + IntToStr(info.GlobalPaletteSize));
    Check(info.TotalDelayCs = 56, 'total delay = 56 cs', IntToStr(info.TotalDelayCs));
    Check(info.Application = 'NETSCAPE2.0', 'application id = NETSCAPE2.0', info.Application);

    pal := dec.GlobalPalette;
    Check((Length(pal) = info.GlobalPaletteSize) and (Length(pal) <= 256),
      'global palette decoded', 'entries=' + IntToStr(Length(pal)));

    FillChar(frames, SizeOf(frames), 0);
    for i := 0 to 3 do
      begin
        fi := dec.FrameInfo(i);
        LogLine(Format('frame %d: rect=(%d,%d) %dx%d delay=%dcs disposal=%s interlace=%s lct=%s palette=%d transp=%s csize=%d',
          [i, fi.Left, fi.Top, fi.Width, fi.Height, fi.DelayCs,
           GIFDisposalName(fi.Disposal), BoolToStr(fi.Interlaced, True),
           BoolToStr(fi.UsesLocalPalette, True), fi.PaletteSize,
           BoolToStr(fi.HasTransparency, True), fi.CompressedSize]));
        Check(fi.DelayCs = ExpectDelay[i], Format('frame %d delay = %d cs', [i, ExpectDelay[i]]),
          IntToStr(fi.DelayCs));
        Check((fi.Width > 0) and (fi.Height > 0) and (fi.Left >= 0) and (fi.Top >= 0),
          Format('frame %d rectangle inside canvas', [i]),
          Format('%dx%d at %d,%d', [fi.Width, fi.Height, fi.Left, fi.Top]));
        Check(fi.CompressedSize > 0, Format('frame %d has LZW payload', [i]),
          IntToStr(fi.CompressedSize) + ' bytes');
        Check(fi.PaletteSize <= 256, Format('frame %d palette <= 256', [i]),
          IntToStr(fi.PaletteSize));
        idx := dec.DecodeIndices(i);
        ok := Length(idx) = fi.Width * fi.Height;
        if ok then
          for j := 0 to High(idx) do
            if idx[j] >= fi.PaletteSize then
              begin
                ok := False;
                Break;
              end;
        Check(ok, Format('frame %d LZW indices = %d pixels within palette', [i, Length(idx)]),
          IntToStr(Length(idx)));
        frames[i] := dec.RenderFrameRaster(i);
        Check((frames[i] <> nil) and (frames[i].Width = info.Width) and (frames[i].Height = info.Height),
          Format('frame %d composited to %dx%d raster', [i, info.Width, info.Height]));
      end;

    for i := 1 to 3 do
      if (frames[i] <> nil) and (frames[i - 1] <> nil) then
        Check(DiffPixels(frames[i - 1], frames[i]) > 0,
          Format('composited frame %d differs from frame %d', [i, i - 1]),
          IntToStr(DiffPixels(frames[i - 1], frames[i])) + ' px');
    if (frames[0] <> nil) and (frames[3] <> nil) then
      Check(DiffPixels(frames[0], frames[3]) > 0, 'animation advances across the clip',
        IntToStr(DiffPixels(frames[0], frames[3])) + ' px');

    { Preview: show a middle frame and keep a private copy for the screenshot. }
    if frames[2] <> nil then
      begin
        if FPreviewFrame <> nil then
          DisposeObject(FPreviewFrame);
        FPreviewFrame := TMRaster.Create;
        FPreviewFrame.Assign(frames[2]);
        ShowRaster(FPreviewFrame, 'Decoded frame 2/3 - 160x112, delay 16 cs, disposal gdmKeep');
      end;

    for i := 0 to 3 do
      if frames[i] <> nil then
        begin
          DisposeObject(frames[i]);
          frames[i] := nil;
        end;
  finally
    DisposeObject(dec);
  end;

  { ---------- LZW codec stress: 8-bit codes, dictionary growth and clear ---------- }
  SetLength(seq, 30000);
  k := 1;
  for i := 0 to High(seq) do
    begin
      k := (k * 1103515245 + 12345) and $7FFFFFFF;
      seq[i] := Byte((k shr 16) and $FF);
    end;
  lzwBytes := GIFLZWEncode(seq, 8);
  GIFLZWDecode(lzwBytes, 0, Length(lzwBytes), 8, Length(seq), back);
  ok := (Length(back) = Length(seq));
  if ok then
    for i := 0 to High(seq) do
      if back[i] <> seq[i] then
        begin
          ok := False;
          Break;
        end;
  Check(ok, 'LZW 8-bit round-trip with dictionary growth and clear',
    Format('%d indices -> %d bytes -> %d indices', [Length(seq), Length(lzwBytes), Length(back)]));

  SetLength(seq, 20000);
  for i := 0 to High(seq) do
    seq[i] := Byte((i * i + i div 3) and 7);
  lzwBytes := GIFLZWEncode(seq, 3);
  GIFLZWDecode(lzwBytes, 0, Length(lzwBytes), 3, Length(seq), back);
  ok := (Length(back) = Length(seq));
  if ok then
    for i := 0 to High(seq) do
      if back[i] <> seq[i] then
        begin
          ok := False;
          Break;
        end;
  Check(ok, 'LZW 3-bit round-trip', Format('%d indices -> %d bytes', [Length(seq), Length(lzwBytes)]));

  SetLength(seq, 1);
  seq[0] := 9;
  raised := False;
  try
    GIFLZWEncode(seq, 3);
  except
    on E: EGIFError do
      raised := True;
  end;
  Check(raised, 'LZW encoder rejects index >= 2^minCodeSize');

  { ---------- facade single-frame round-trip + error handling ---------- }
  r1 := MakePosterRaster(96, 72);
  r2 := nil;
  try
    gifData := RasterToGIFBytes(r1, False);
    Check(GIFIsGIFBytes(gifData), 'facade RasterToGIFBytes produces GIF header',
      IntToStr(Length(gifData)) + ' bytes');
    info := GIFInfoFromBytes(gifData);
    Check((info.FrameCount = 1) and (info.Width = 96) and (info.Height = 72),
      'facade info 96x72 single frame');
    r2 := GIFBytesToRaster(gifData, 0);
    Check(DiffPixels(r1, r2) = 0, 'facade exact palette round-trip is lossless',
      IntToStr(CountUniqueColors(r1)) + ' source colors');
  finally
    DisposeObject(r1);
    if r2 <> nil then
      DisposeObject(r2);
  end;

  raised := False;
  try
    SetLength(gifData, 12);
    gifData[0] := Ord('N');
    gifData[1] := Ord('O');
    gifData[2] := Ord('G');
    GIFBytesToRaster(gifData, 0);
  except
    on E: EGIFError do
      raised := True;
  end;
  Check(raised, 'garbage bytes raise EGIFError');

  raised := False;
  try
    SetLength(gifData, 0);
    GIFBytesToRasters(gifData);
  except
    on E: EGIFError do
      raised := True;
  end;
  Check(raised, 'empty buffer raises EGIFError');
end;

procedure TGIFInspectorForm.ActionRunAll(Sender: TObject);
begin
  BeginRun('Build a GIF89a sample, parse every block, composite every frame and stress LZW');
  FSamplePath := ExePath('_001_builtin_anim.gif');
  BuildBuiltInSample(FSamplePath);
  InspectSample(FSamplePath);
  EndRun;
end;

procedure TGIFInspectorForm.OpenExternal(const APath: string);
var
  dec: TGIFDecoder;
  info: TGIFInfo;
  fi: TGIFFrameInfo;
  i: Integer;
begin
  dec := TGIFDecoder.Create;
  try
    try
      dec.LoadFromFile(APath);
    except
      on E: Exception do
        begin
          LogLine('[FAIL] cannot open ' + ExtractFileName(APath) + ': ' + E.Message);
          Exit;
        end;
    end;
    info := dec.Info;
    LogLine('--- opened: ' + ExtractFileName(APath) + ' (' + IntToStr(FileSizeOf(APath)) + ' bytes)');
    LogLine(Format('version=%s canvas=%dx%d frames=%d loopExt=%s loop=%d gct=%s gctSize=%d totalDelayCs=%d',
      [GIFVersionName(info.Version), info.Width, info.Height, info.FrameCount,
       BoolToStr(info.HasLoopExtension, True), info.LoopCount,
       BoolToStr(info.HasGlobalPalette, True), info.GlobalPaletteSize, info.TotalDelayCs]));
    if info.Comment <> '' then
      LogLine('comment=' + info.Comment);
    for i := 0 to info.FrameCount - 1 do
      begin
        fi := dec.FrameInfo(i);
        LogLine(Format('frame %d: (%d,%d) %dx%d delay=%dcs disposal=%s lct=%s interlace=%s',
          [i, fi.Left, fi.Top, fi.Width, fi.Height, fi.DelayCs,
           GIFDisposalName(fi.Disposal), BoolToStr(fi.UsesLocalPalette, True),
           BoolToStr(fi.Interlaced, True)]));
      end;
    if FPreviewFrame <> nil then
      DisposeObject(FPreviewFrame);
    FPreviewFrame := dec.RenderFrameRaster(0);
    if FPreviewFrame <> nil then
      ShowRaster(FPreviewFrame, Format('Decoded frame 0/%d - %dx%d', [info.FrameCount, info.Width, info.Height]));
    FStatusLabel.Caption := Format('Opened %s: %d frames, %dx%d.', [ExtractFileName(APath), info.FrameCount, info.Width, info.Height]);

  finally
    DisposeObject(dec);
  end;
end;

procedure TGIFInspectorForm.ActionOpen(Sender: TObject);
var
  dlg: TOpenDialog;
begin
  dlg := TOpenDialog.Create(Self);
  try
    dlg.Filter := 'GIF images (*.gif)|*.gif;*.GIF|All files (*.*)|*.*';
    dlg.Options := [ofFileMustExist, ofEnableSizing];
    if dlg.Execute then
      OpenExternal(dlg.FileName);
  finally
    dlg.Free;
  end;
end;

function TGIFInspectorForm.RunSmoke: Integer;
begin
  try
    ActionRunAll(nil);
    if FailCount = 0 then
      Result := 0
    else
      Result := 1;
  except
    on E: Exception do
      begin
        LogLine('[EXCEPTION] ' + E.ClassName + ': ' + E.Message);
        EndRun;
        Result := 2;
      end;
  end;
end;

end.