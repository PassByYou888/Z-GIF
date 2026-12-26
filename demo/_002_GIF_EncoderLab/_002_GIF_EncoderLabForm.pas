unit _002_GIF_EncoderLabForm;

{ Demo 002 - Z-GIF Encoder Lab.

  Exercises TGIFEncoder with a built-in synthetic spectrum raster:
    - exact-palette lossless path (<= 256 colors)
    - median-cut quantization to 256 colors (PSNR measured against source)
    - Floyd-Steinberg dithering
    - reduced palette (16 colors)
    - interlaced encoding (decodes pixel-identical to progressive)
    - alpha threshold / transparent index
    - comment extension round-trip
    - error handling and multi-frame facade helpers }

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Classes, Forms, Controls, StdCtrls, Dialogs, Graphics,
  Z.Core, Z.MemoryRaster, Z.Agg.Color32,
  GIF.Types, GIF.LZW, GIF.Decoder, GIF.Encoder, GIF,
  GIFDemoBase, GIFDemoMedia;

type
  TGIFEncoderLabForm = class(TGIFDemoForm)
  private
    FSource: TMRaster;
    FPreviewRaster: TMRaster;
    procedure ClosePreviewRaster;
    procedure SetPreview(ARaster: TMRaster; const ACaption: string);
    procedure ActionRunAll(Sender: TObject);
    procedure ActionSaveAs(Sender: TObject);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    function RunSmoke: Integer; override;
  end;

implementation

constructor TGIFEncoderLabForm.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FPreviewRaster := nil;
  FSource := MakeSpectrumRaster(192, 144);
  SetupDemo('GIF Encoder Lab',
    'Palette quantization, Floyd-Steinberg dithering, interlacing, alpha threshold and GIF89a output',
    'Encode a built-in synthetic image with every encoder mode and prove each output decodes back with the expected quality and colour budget.',
    'Click "Run All Checks" to encode all variants and print size / PSNR / unique colours (or use "-smoke"); click "Save Source As GIF..." to export the gradient.');
  EnablePreview('Encoded preview');
  AddButton('Run All Checks', @ActionRunAll);
  AddButton('Save Source As GIF...', @ActionSaveAs);
  ShowRaster(FSource, 'Source 192x144 synthetic spectrum (tens of thousands of colors)');
end;

destructor TGIFEncoderLabForm.Destroy;
begin
  ClosePreviewRaster;
  if FSource <> nil then
    DisposeObject(FSource);
  inherited Destroy;
end;

procedure TGIFEncoderLabForm.ClosePreviewRaster;
begin
  if FPreviewRaster <> nil then
    begin
      DisposeObject(FPreviewRaster);
      FPreviewRaster := nil;
    end;
end;

procedure TGIFEncoderLabForm.SetPreview(ARaster: TMRaster; const ACaption: string);
begin
  ClosePreviewRaster;
  FPreviewRaster := TMRaster.Create;
  FPreviewRaster.Assign(ARaster);
  ShowRaster(FPreviewRaster, ACaption);
end;

procedure TGIFEncoderLabForm.ActionRunAll(Sender: TObject);
var
  poster, back, backQuant, backDither, backInter, back16, alphaSrc, alphaBack, r1, r2: TMRaster;
  data, dataQuant, dataDither, dataInter, data16: TBytes;
  enc: TGIFEncoder;
  opt: TGIFEncoderOptions;
  info: TGIFInfo;
  dec: TGIFDecoder;
  fi: TGIFFrameInfo;
  fExact, fQuant, fDither, fInter, f16, fAlpha, fComment, fAnim: string;
  psnrQuant, psnrDither: Double;
  ok, raised: Boolean;
  i: Integer;
  c: TRColor;
  files: array [0 .. 6] of string;
  uniqueCount: Integer;
  opt2: TGIFEncoderOptions;
begin
  BeginRun('Encode the synthetic raster in every mode and verify decoded pixels, PSNR and file sizes');

  fExact := ExePath('_002_exact.gif');
  fQuant := ExePath('_002_quant.gif');
  fDither := ExePath('_002_dither.gif');
  fInter := ExePath('_002_interlace.gif');
  f16 := ExePath('_002_16colors.gif');
  fAlpha := ExePath('_002_alpha.gif');
  fComment := ExePath('_002_comment.gif');
  fAnim := ExePath('_002_anim2.gif');

  { ---- 1. exact palette lossless path ---- }
  poster := MakePosterRaster(128, 96);
  back := nil;
  try
    uniqueCount := CountUniqueColors(poster);
    data := RasterToGIFBytes(poster, False);
    info := GIFInfoFromBytes(data);
    back := GIFBytesToRaster(data, 0);
    LogLine(Format('exact:   %d unique colors -> %d bytes, decoded %dx%d, diffs=%d',
      [uniqueCount, Length(data), back.Width, back.Height, DiffPixels(poster, back)]));
    Check((uniqueCount <= 256) and (DiffPixels(poster, back) = 0),
      'exact palette path is lossless', IntToStr(uniqueCount) + ' colors, ' + IntToStr(Length(data)) + ' bytes');
    Check((info.Version = gvGIF89a) and (info.FrameCount = 1) and (info.Width = 128) and (info.Height = 96),
      'exact output header GIF89a 128x96 single frame');
    SaveBytesToFile(fExact, data);
  finally
    DisposeObject(poster);
    if back <> nil then
      DisposeObject(back);
  end;

  { ---- 2. quantized 256 colors ---- }
  enc := TGIFEncoder.Create;
  try
    opt := enc.Options;
    opt.MaxColors := 256;
    opt.Dither := False;
    opt.OptimizeFrames := True;
    opt.Interlaced := False;
    opt.LoopCount := 0;
    opt.Comment := '';
    enc.Options := opt;
    enc.AddFrame(FSource, 10);
    enc.SaveToFile(fQuant);
    dataQuant := ReadFileBytes(fQuant);
    backQuant := GIFFileToRaster(fQuant, 0);
  finally
    DisposeObject(enc);
  end;
  psnrQuant := ComputePSNR(FSource, backQuant);
  LogLine(Format('quant:   256 colors, no dither -> %d bytes, PSNR=%.2f dB, decoded unique=%d',
    [Length(dataQuant), psnrQuant, CountUniqueColors(backQuant)]));
  Check(Length(dataQuant) > 0, 'quantized file written', IntToStr(Length(dataQuant)) + ' bytes');
  Check(CountUniqueColors(backQuant) <= 256, 'quantized image uses at most 256 colors',
    IntToStr(CountUniqueColors(backQuant)));
  Check(psnrQuant > 30.0, 'quantized PSNR > 30 dB', Format('%.2f dB', [psnrQuant]));
  Check((backQuant.Width = 192) and (backQuant.Height = 144), 'quantized decode size 192x144');

  { ---- 3. Floyd-Steinberg dithering ---- }
  enc := TGIFEncoder.Create;
  try
    opt := enc.Options;
    opt.MaxColors := 256;
    opt.Dither := True;
    opt.OptimizeFrames := True;
    opt.Interlaced := False;
    enc.Options := opt;
    enc.AddFrame(FSource, 10);
    enc.SaveToFile(fDither);
    dataDither := ReadFileBytes(fDither);
    backDither := GIFFileToRaster(fDither, 0);
  finally
    DisposeObject(enc);
  end;
  psnrDither := ComputePSNR(FSource, backDither);
  LogLine(Format('dither:  256 colors, Floyd-Steinberg -> %d bytes, PSNR=%.2f dB, differs from plain quant=%s',
    [Length(dataDither), psnrDither, BoolToStr(DiffPixels(backQuant, backDither) > 0, True)]));
  Check(DiffPixels(backQuant, backDither) > 0, 'dither output differs from non-dithered output',
    IntToStr(DiffPixels(backQuant, backDither)) + ' pixels changed');
  Check(psnrDither > 25.0, 'dithered PSNR > 25 dB', Format('%.2f dB', [psnrDither]));
  Check(CountUniqueColors(backDither) <= 256, 'dithered image uses at most 256 colors',
    IntToStr(CountUniqueColors(backDither)));

  { ---- 4. reduced palette: 16 colors ---- }
  enc := TGIFEncoder.Create;
  try
    opt := enc.Options;
    opt.MaxColors := 16;
    opt.Dither := False;
    opt.OptimizeFrames := True;
    enc.Options := opt;
    enc.AddFrame(FSource, 10);
    enc.SaveToFile(f16);
    data16 := ReadFileBytes(f16);
    back16 := GIFFileToRaster(f16, 0);
  finally
    DisposeObject(enc);
  end;
  LogLine(Format('16colors: MaxColors=16 -> %d bytes, decoded unique=%d, PSNR=%.2f dB',
    [Length(data16), CountUniqueColors(back16), ComputePSNR(FSource, back16)]));
  Check(CountUniqueColors(back16) <= 16, 'MaxColors=16 produces at most 16 colors',
    IntToStr(CountUniqueColors(back16)));
  Check(ComputePSNR(FSource, back16) > 20.0, '16-color PSNR > 20 dB',
    Format('%.2f dB', [ComputePSNR(FSource, back16)]));

  { ---- 5. interlaced encoding decodes identically to progressive ---- }
  enc := TGIFEncoder.Create;
  try
    opt := enc.Options;
    opt.MaxColors := 256;
    opt.Dither := False;
    opt.Interlaced := True;
    opt.OptimizeFrames := True;
    enc.Options := opt;
    enc.AddFrame(FSource, 10);
    enc.SaveToFile(fInter);
    dataInter := ReadFileBytes(fInter);
    backInter := GIFFileToRaster(fInter, 0);
    dec := TGIFDecoder.Create;
    try
      dec.LoadFromFile(fInter);
      fi := dec.FrameInfo(0);
    finally
      DisposeObject(dec);
    end;
  finally
    DisposeObject(enc);
  end;
  LogLine(Format('interlace: flag=%s -> %d bytes, pixel diffs vs progressive decode=%d',
    [BoolToStr(fi.Interlaced, True), Length(dataInter), DiffPixels(backQuant, backInter)]));
  Check(fi.Interlaced, 'interlaced flag is written to the image descriptor');
  Check(DiffPixels(backQuant, backInter) = 0, 'interlaced decode equals progressive decode pixel for pixel');

  { ---- 6. alpha threshold / transparent index ---- }
  alphaSrc := NewRaster(64, 64);
  try
    for i := 0 to 63 do
      begin
        { Rows 0..31 are fully transparent; rows 32..63 are opaque and
          alternate green / blue in 4 px blocks. }
        FillPixels(alphaSrc, 0, i, 32, 1, RColor(220, 40, 40, 0));
        if i < 32 then
          FillPixels(alphaSrc, 32, i, 32, 1, RColor(220, 40, 40, 0))
        else if ((i shr 2) and 1) = 0 then
          FillPixels(alphaSrc, 32, i, 32, 1, RColor(40, 200, 60, 255))
        else
          FillPixels(alphaSrc, 32, i, 32, 1, RColor(50, 90, 230, 255));
      end;
    enc := TGIFEncoder.Create;
    try
      opt := enc.Options;
      opt.MaxColors := 256;
      opt.Dither := False;
      opt.AlphaThreshold := 128;
      enc.Options := opt;
      enc.AddFrame(alphaSrc, 10);
      enc.SaveToFile(fAlpha);
      alphaBack := GIFFileToRaster(fAlpha, 0);
    finally
      DisposeObject(enc);
    end;
    LogLine(Format('alpha:   left half alpha=0 -> decoded alpha at (4,4)=%d, right half alpha at (40,40)=%d',
      [Integer((alphaBack.ScanLine[4]^[4] shr 24) and $FF),
       Integer((alphaBack.ScanLine[40]^[40] shr 24) and $FF)]));
    Check(((alphaBack.ScanLine[4]^[4] shr 24) and $FF) = 0,
      'alpha below threshold decodes as transparent (alpha=0)');
    Check(((alphaBack.ScanLine[40]^[40] shr 24) and $FF) = 255,
      'opaque pixels stay opaque (alpha=255)');
    c := alphaBack.ScanLine[40]^[40];
    Check(((c shr 16) and $FF = 40) and ((c shr 8) and $FF = 200) and (c and $FF = 60),
      'opaque green pixel survives round-trip', IntToHex(c, 8));
    c := alphaBack.ScanLine[44]^[44];
    Check(((c shr 16) and $FF = 50) and ((c shr 8) and $FF = 90) and (c and $FF = 230),
      'opaque blue pixel survives round-trip', IntToHex(c, 8));
    DisposeObject(alphaBack);
  finally
    DisposeObject(alphaSrc);
  end;

  { ---- 7. comment extension + multi-frame facade ---- }
  enc := TGIFEncoder.Create;
  try
    opt := enc.Options;
    opt.MaxColors := 256;
    opt.Comment := 'Z-GIF Encoder Lab comment extension';
    enc.Options := opt;
    enc.AddFrame(FSource, 10);
    enc.SaveToFile(fComment);
    info := GIFInfoFromFile(fComment);
  finally
    DisposeObject(enc);
  end;
  Check(info.Comment = 'Z-GIF Encoder Lab comment extension', 'comment extension round-trip', info.Comment);

  r1 := MakeBallFrame(64, 48, 0, 2);
  r2 := MakeBallFrame(64, 48, 1, 2);
  try
    ok := RastersToGIFFile(fAnim, [r1, r2], 9, 4, False) > 0;
    info := GIFInfoFromFile(fAnim);
    LogLine(Format('facade:  RastersToGIFFile 2 frames -> %d bytes, frames=%d loop=%d totalDelayCs=%d',
      [FileSizeOf(fAnim), info.FrameCount, info.LoopCount, info.TotalDelayCs]));
    Check(ok and (info.FrameCount = 2) and (info.LoopCount = 4) and (info.TotalDelayCs = 18),
      'facade RastersToGIFFile writes 2 frames, loop 4, delay 18 cs');
  finally
    DisposeObject(r1);
    DisposeObject(r2);
  end;

  { ---- 8. error handling ---- }
  raised := False;
  try
    RasterToGIFBytes(nil);
  except
    on E: EGIFError do
      raised := True;
  end;
  Check(raised, 'nil raster raises EGIFError');

  raised := False;
  enc := TGIFEncoder.Create;
  try
    opt2 := enc.Options;
    opt2.MaxColors := 64;
    enc.Options := opt2;
    r1 := NewRaster(32, 32);
    r2 := NewRaster(16, 16);
    try
      enc.AddFrame(r1, 5);
      try
        enc.AddFrame(r2, 5);
      except
        on E: EGIFError do
          raised := True;
      end;
    finally
      DisposeObject(r1);
      DisposeObject(r2);
    end;
  finally
    DisposeObject(enc);
  end;
  Check(raised, 'canvas size mismatch raises EGIFError');

  raised := False;
  enc := TGIFEncoder.Create;
  try
    try
      enc.EncodeToBytes;
    except
      on E: EGIFError do
        raised := True;
    end;
  finally
    DisposeObject(enc);
  end;
  Check(raised, 'encoding with no frames raises EGIFError');

  { ---- preview: quantized decode ---- }
  SetPreview(backQuant,
    Format('256-color decode: %d bytes, PSNR %.2f dB, %d colors',
      [Length(dataQuant), psnrQuant, CountUniqueColors(backQuant)]));

  files[0] := fExact;
  files[1] := fQuant;
  files[2] := fDither;
  files[3] := fInter;
  files[4] := f16;
  files[5] := fAlpha;
  files[6] := fAnim;
  for i := 0 to High(files) do
    if FileExists(files[i]) then
      LogLine(Format('artifact: %s (%d bytes)', [ExtractFileName(files[i]), FileSizeOf(files[i])]));

  DisposeObject(backQuant);
  DisposeObject(backDither);
  DisposeObject(backInter);
  DisposeObject(back16);
  EndRun;
end;

procedure TGIFEncoderLabForm.ActionSaveAs(Sender: TObject);
var
  dlg: TSaveDialog;
  enc: TGIFEncoder;
  opt: TGIFEncoderOptions;
begin
  dlg := TSaveDialog.Create(Self);
  try
    dlg.Filter := 'GIF images (*.gif)|*.gif';
    dlg.DefaultExt := 'gif';
    dlg.FileName := 'z-gif-encoder-lab.gif';
    if not dlg.Execute then
      Exit;
    enc := TGIFEncoder.Create;
    try
      opt := enc.Options;
      opt.MaxColors := 256;
      opt.Dither := True;
      opt.Comment := 'Created with Z-GIF Encoder Lab';
      enc.Options := opt;
      enc.AddFrame(FSource, 10);
      enc.SaveToFile(dlg.FileName);
    finally
      DisposeObject(enc);
    end;
    LogLine(Format('saved %s (%d bytes)', [ExtractFileName(dlg.FileName), FileSizeOf(dlg.FileName)]));
    FStatusLabel.Caption := Format('Saved %s (%d bytes).', [ExtractFileName(dlg.FileName), FileSizeOf(dlg.FileName)]);
  finally
    dlg.Free;
  end;
end;

function TGIFEncoderLabForm.RunSmoke: Integer;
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