unit _003_GIF_AnimatorLabForm;

{ Demo 003 - Z-GIF Animator Lab.

  Builds a six-frame flat-color clip (moving ball, growing progress bar,
  cycling accent block on a static grid frame) and writes it as an animated
  GIF89a twice: once with OptimizeFrames (delta bounding box + transparent
  unchanged pixels, disposal keep) and once without. Both files are decoded
  back frame by frame and compared pixel-exactly with the source frames;
  sizes, frame rectangles, delays, loop count and comment are reported. }

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Classes, Math, Forms, Controls, StdCtrls, Dialogs, Graphics,
  Z.Core, Z.MemoryRaster, Z.Agg.Color32,
  GIF.Types, GIF.LZW, GIF.Decoder, GIF.Encoder, GIF,
  GIFDemoBase, GIFDemoMedia;

type
  TGIFAnimatorLabForm = class(TGIFDemoForm)
  private
    FClip: TMRasterList;
    FDecoded: TMRasterList;
    FPreviewFrame: TMRaster;
    procedure ClearDecoded;
    procedure ClearPreview;
    procedure BuildClip;
    procedure ActionRunAll(Sender: TObject);
    procedure ActionPlay(Sender: TObject);
    procedure ActionSaveAs(Sender: TObject);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    function RunSmoke: Integer; override;
  end;

const
  ClipFrames = 6;
  ClipW = 128;
  ClipH = 96;
  ClipDelay: array [0 .. ClipFrames - 1] of Integer = (6, 8, 10, 12, 14, 16);

implementation

constructor TGIFAnimatorLabForm.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FPreviewFrame := nil;
  BuildClip;
  SetupDemo('GIF Animator Lab',
    'Animated GIF89a writer: frame-delta optimization, per-frame delays, NETSCAPE2.0 loop and lossless playback check',
    'Encode a built-in moving-ball clip as an animated GIF with and without frame-delta optimization and prove the decoded frames equal the source.',
    'Click "Run All Checks" to encode both variants and compare sizes and pixels (or use "-smoke"); click "Play Preview" to replay the decoded frames; click "Save Clip As GIF..." to export the clip.');
  EnablePreview('Composited frame preview');
  AddButton('Run All Checks', @ActionRunAll);
  AddButton('Play Preview', @ActionPlay);
  AddButton('Save Clip As GIF...', @ActionSaveAs);
  if Length(FClip) > 0 then
    ShowRaster(FClip[0], 'Source clip frame 0/5 - 128x96');
end;

destructor TGIFAnimatorLabForm.Destroy;
begin
  ClearDecoded;
  ClearPreview;
  DisposeRasterList(FClip);
  inherited Destroy;
end;

procedure TGIFAnimatorLabForm.ClearDecoded;
begin
  DisposeRasterList(FDecoded);
end;

procedure TGIFAnimatorLabForm.ClearPreview;
begin
  if FPreviewFrame <> nil then
    begin
      DisposeObject(FPreviewFrame);
      FPreviewFrame := nil;
    end;
end;

procedure TGIFAnimatorLabForm.BuildClip;
var
  i: Integer;
begin
  SetLength(FClip, ClipFrames);
  for i := 0 to ClipFrames - 1 do
    FClip[i] := MakeBallFrame(ClipW, ClipH, i, ClipFrames);
end;

function EncodeClip(const AFrames: TMRasterList; const APath: string;
  AOptimize: Boolean; ALoop: Integer; const AComment: string): Int64;
var
  enc: TGIFEncoder;
  opt: TGIFEncoderOptions;
  i: Integer;
begin
  enc := TGIFEncoder.Create;
  try
    opt := enc.Options;
    opt.MaxColors := 256;
    opt.Dither := False;
    opt.OptimizeFrames := AOptimize;
    opt.Interlaced := False;
    opt.LoopCount := ALoop;
    opt.Comment := AComment;
    enc.Options := opt;
    for i := 0 to High(AFrames) do
      enc.AddFrame(AFrames[i], ClipDelay[i]);
    enc.SaveToFile(APath);
    Result := FileSizeOf(APath);
  finally
    DisposeObject(enc);
  end;
end;

procedure EncodeStaticClip(const APath: string; AFrame: TMRaster);
var
  enc: TGIFEncoder;
  opt: TGIFEncoderOptions;
  i: Integer;
begin
  enc := TGIFEncoder.Create;
  try
    opt := enc.Options;
    opt.MaxColors := 256;
    opt.Dither := False;
    opt.OptimizeFrames := True;
    opt.LoopCount := 0;
    enc.Options := opt;
    for i := 0 to 2 do
      enc.AddFrame(AFrame, 10);
    enc.SaveToFile(APath);
  finally
    DisposeObject(enc);
  end;
end;

procedure TGIFAnimatorLabForm.ActionRunAll(Sender: TObject);
var
  fOpt, fRaw, fStatic, fNoLoop: string;
  sizeOpt, sizeRaw, sizeStatic: Int64;
  dec: TGIFDecoder;
  info: TGIFInfo;
  fi: TGIFFrameInfo;
  i: Integer;
  ok: Boolean;
  staticFrame: TMRaster;
  r: TMRaster;
  data: TBytes;
  ratio: Double;
begin
  BeginRun('Encode the 6-frame clip optimized and raw, decode both and compare every frame with the source');
  ClearDecoded;
  ClearPreview;

  fOpt := ExePath('_003_anim_opt.gif');
  fRaw := ExePath('_003_anim_raw.gif');
  fStatic := ExePath('_003_static.gif');
  fNoLoop := ExePath('_003_noloop.gif');

  { ---- optimized animation ---- }
  sizeOpt := EncodeClip(FClip, fOpt, True, 3, 'Z-GIF Animator built-in clip');
  sizeRaw := EncodeClip(FClip, fRaw, False, 3, 'Z-GIF Animator built-in clip');
  ratio := sizeRaw / Max(1, sizeOpt);
  LogLine(Format('size: optimized=%d bytes, unoptimized=%d bytes, ratio=%.2fx', [sizeOpt, sizeRaw, ratio]));
  Check((sizeOpt > 0) and (sizeRaw > 0), 'both animation files written', IntToStr(sizeOpt) + ' / ' + IntToStr(sizeRaw) + ' bytes');
  Check(sizeOpt < sizeRaw, 'OptimizeFrames produces a smaller file than full frames',
    Format('%d < %d bytes (%.2fx smaller)', [sizeOpt, sizeRaw, ratio]));

  info := GIFInfoFromFile(fOpt);
  LogLine(Format('opt info: version=%s canvas=%dx%d frames=%d loopExt=%s loop=%d comment="%s" totalDelayCs=%d',
    [GIFVersionName(info.Version), info.Width, info.Height, info.FrameCount,
     BoolToStr(info.HasLoopExtension, True), info.LoopCount, info.Comment, info.TotalDelayCs]));
  Check(info.Version = gvGIF89a, 'optimized file is GIF89a');
  Check((info.Width = ClipW) and (info.Height = ClipH), 'canvas is 128x96', Format('%dx%d', [info.Width, info.Height]));
  Check(info.FrameCount = ClipFrames, 'optimized frame count = 6', IntToStr(info.FrameCount));
  Check(info.HasLoopExtension and (info.LoopCount = 3), 'NETSCAPE2.0 loop = 3', IntToStr(info.LoopCount));
  Check(info.TotalDelayCs = 66, 'total delay = 66 cs', IntToStr(info.TotalDelayCs));
  Check(info.Comment = 'Z-GIF Animator built-in clip', 'comment extension round-trip');

  dec := TGIFDecoder.Create;
  try
    dec.LoadFromFile(fOpt);
    SetLength(FDecoded, dec.FrameCount);
    ok := True;
    for i := 0 to dec.FrameCount - 1 do
      begin
        fi := dec.FrameInfo(i);
        LogLine(Format('opt frame %d: rect=(%d,%d) %dx%d delay=%dcs disposal=%s lct=%s transp=%s csize=%d',
          [i, fi.Left, fi.Top, fi.Width, fi.Height, fi.DelayCs,
           GIFDisposalName(fi.Disposal), BoolToStr(fi.UsesLocalPalette, True),
           BoolToStr(fi.HasTransparency, True), fi.CompressedSize]));
        if fi.DelayCs <> ClipDelay[i] then
          ok := False;
        FDecoded[i] := dec.RenderFrameRaster(i);
        if (FDecoded[i] = nil) or (DiffPixels(FDecoded[i], FClip[i]) <> 0) then
          ok := False;
      end;
    Check(ok, 'every optimized frame decodes pixel-exact with the source and keeps its delay');
    fi := dec.FrameInfo(1);
    Check((fi.Width < ClipW) or (fi.Height < ClipH),
      'delta optimizer crops frame 1 to the changed bounding box',
      Format('%dx%d at (%d,%d)', [fi.Width, fi.Height, fi.Left, fi.Top]));
    Check(dec.FrameInfo(1).HasTransparency, 'delta frame uses a transparent index for unchanged pixels');
    Check(dec.FrameInfo(1).Disposal = gdmKeep, 'delta frame uses disposal keep',
      GIFDisposalName(dec.FrameInfo(1).Disposal));
    Check(DiffPixels(FDecoded[0], FDecoded[ClipFrames - 1]) > 0,
      'composited first and last frames differ', IntToStr(DiffPixels(FDecoded[0], FDecoded[ClipFrames - 1])) + ' px');
  finally
    DisposeObject(dec);
  end;

  { ---- unoptimized animation ---- }
  info := GIFInfoFromFile(fRaw);
  Check((info.FrameCount = ClipFrames) and (info.LoopCount = 3) and (info.TotalDelayCs = 66),
    'raw animation keeps 6 frames, loop 3 and all delays');
  dec := TGIFDecoder.Create;
  try
    dec.LoadFromFile(fRaw);
    ok := True;
    for i := 0 to dec.FrameCount - 1 do
      begin
        fi := dec.FrameInfo(i);
        if (fi.Width <> ClipW) or (fi.Height <> ClipH) or (fi.Left <> 0) or (fi.Top <> 0) then
          ok := False;
        r := dec.RenderFrameRaster(i);
        try
          if (r = nil) or (DiffPixels(r, FClip[i]) <> 0) then
            ok := False;
        finally
          if r <> nil then
            DisposeObject(r);
        end;
      end;
    Check(ok, 'unoptimized frames are full-canvas 128x96 and decode pixel-exact');
  finally
    DisposeObject(dec);
  end;

  { ---- static clip: identical consecutive frames collapse to 1x1 transparent frames ---- }
  staticFrame := MakeBallFrame(96, 64, 2, ClipFrames);
  try
    EncodeStaticClip(fStatic, staticFrame);
    sizeStatic := FileSizeOf(fStatic);
    info := GIFInfoFromFile(fStatic);
    LogLine(Format('static 3 identical frames: %d bytes, frames=%d loop=%d', [sizeStatic, info.FrameCount, info.LoopCount]));
    Check((info.FrameCount = 3) and (info.LoopCount = 0), 'static clip keeps 3 frames and loop 0 (forever)');
    Check(sizeStatic < 2500, 'static clip is tiny (unchanged frames stored as transparent)', IntToStr(sizeStatic) + ' bytes');
    dec := TGIFDecoder.Create;
    try
      dec.LoadFromFile(fStatic);
      fi := dec.FrameInfo(1);
      Check((fi.Width = 1) and (fi.Height = 1), 'identical frame after the first is a 1x1 transparent frame',
        Format('%dx%d', [fi.Width, fi.Height]));
      ok := True;
      for i := 0 to 2 do
        begin
          r := dec.RenderFrameRaster(i);
          try
            if (r = nil) or (DiffPixels(r, staticFrame) <> 0) then
              ok := False;
          finally
            if r <> nil then
              DisposeObject(r);
          end;
        end;
      Check(ok, 'all three static frames composite back to the original image');
    finally
      DisposeObject(dec);
    end;
  finally
    DisposeObject(staticFrame);
  end;

  { ---- loop count < 0 omits the NETSCAPE2.0 extension ---- }
  EncodeClip(FClip, fNoLoop, True, -1, '');
  info := GIFInfoFromFile(fNoLoop);
  Check(not info.HasLoopExtension, 'LoopCount < 0 omits NETSCAPE2.0 (plays once)');

  { ---- facade RastersToGIFBytes over the whole clip ---- }
  data := RastersToGIFBytes(FClip, 10, 0, False);
  info := GIFInfoFromBytes(data);
  LogLine(Format('facade: RastersToGIFBytes 6 frames delay=10cs loop=0 -> %d bytes, frames=%d, totalDelayCs=%d',
    [Length(data), info.FrameCount, info.TotalDelayCs]));
  Check((info.FrameCount = ClipFrames) and (info.LoopCount = 0) and (info.TotalDelayCs = 60),
    'facade RastersToGIFBytes writes 6 frames with uniform delay 10 cs');

  { ---- preview: composited frame 3 of the optimized decoding ---- }
  if Length(FDecoded) > 3 then
    begin
      FPreviewFrame := TMRaster.Create;
      FPreviewFrame.Assign(FDecoded[3]);
      ShowRaster(FPreviewFrame,
        Format('Optimized GIF, composited frame 3/5: %d bytes total (%.2fx smaller than raw)',
          [sizeOpt, ratio]));
    end;
  FStatusLabel.Caption := Format('Optimized %d bytes vs raw %d bytes.', [sizeOpt, sizeRaw]);
  EndRun;
end;

procedure TGIFAnimatorLabForm.ActionPlay(Sender: TObject);
var
  i, loops: Integer;
begin
  if Length(FDecoded) = 0 then
    begin
      LogLine('Nothing decoded yet - run "Run All Checks" first.');
      Exit;
    end;
  for loops := 1 to 2 do
    for i := 0 to High(FDecoded) do
      begin
        ShowRaster(FDecoded[i], Format('Playing frame %d/%d - delay %d cs', [i, High(FDecoded), ClipDelay[i]]));
        Repaint;
        Application.ProcessMessages;
        Sleep(ClipDelay[i] * 10);
      end;
  ShowRaster(FDecoded[3], 'Playback finished - composited frame 3/5');
end;

procedure TGIFAnimatorLabForm.ActionSaveAs(Sender: TObject);
var
  dlg: TSaveDialog;
  size: Int64;
begin
  dlg := TSaveDialog.Create(Self);
  try
    dlg.Filter := 'GIF images (*.gif)|*.gif';
    dlg.DefaultExt := 'gif';
    dlg.FileName := 'z-gif-animator-lab.gif';
    if not dlg.Execute then
      Exit;
    size := EncodeClip(FClip, dlg.FileName, True, 0, 'Created with Z-GIF Animator Lab');
    LogLine(Format('saved %s (%d bytes, optimized, loop forever)', [ExtractFileName(dlg.FileName), size]));
    FStatusLabel.Caption := Format('Saved %s (%d bytes).', [ExtractFileName(dlg.FileName), size]);
  finally
    dlg.Free;
  end;
end;

function TGIFAnimatorLabForm.RunSmoke: Integer;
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