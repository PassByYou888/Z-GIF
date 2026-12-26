unit GIFDemoBase;

{ Shared LCL shell for the Z-GIF demo suite.

  Every demo gets the same readable layout: a title header, a PURPOSE /
  CLICK PATH brief panel, a three-button action bar, a monospaced log view,
  an optional right-hand preview area and a status line. Body text is at
  least 12 pt so screenshots stay legible.

  All standard controls, layout, fonts and colours live in the paired
  Lazarus Form Designer resource gifdemobase.lfm; this unit keeps only
  events, bindings and demo support logic. The form writes
  <exe_prefix>_run.log and a quality-50 JPEG window screenshot
  <exe_prefix>_screen.jpg next to the executable on close or when EndRun is
  called. The JPEG is produced by the Z raster library (TMRaster): the
  captured window is stored as a temporary PNG and converted in-process. }

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Classes, Forms, Controls, StdCtrls, ExtCtrls, Graphics, LCLType,
  Z.Core, Z.MemoryRaster;

const
  GIFDemoShotQuality = 50;

type
  TGIFDemoForm = class(TForm)
    FStack: TPanel;
    FHeader: TPanel;
    FTitleLabel: TLabel;
    FSubTitleLabel: TLabel;
    FBriefPanel: TPanel;
    FBriefLabel: TLabel;
    FControlPanel: TPanel;
    FBtnAction1: TButton;
    FBtnAction2: TButton;
    FBtnAction3: TButton;
    FStatusPanel: TPanel;
    FStatusLabel: TLabel;
    FMemo: TMemo;
    FPreviewHost: TPanel;
    FPreviewCaptionLabel: TLabel;
    FPreviewClientPanel: TPanel;
    FPreviewImage: TImage;
  private
    FPreviewRaster: TMRaster;
    FButtonCount: Integer;
    FPassCount: Integer;
    FFailCount: Integer;
    FSaved: Boolean;
    FLogPath: string;
    FShotPath: string;
    procedure HandleClose(Sender: TObject; var CloseAction: TCloseAction);
    procedure ButtonClicked(Sender: TObject);
  protected
    procedure SetupDemo(const ATitle, ASubtitle, APurpose, AClickPath: string);
    function AddButton(const ACaption: string; AHandler: TNotifyEvent): TButton;
    procedure LogLine(const AText: string);
    procedure Check(AOk: Boolean; const AName: string; const ADetail: string = '');
    procedure BeginRun(const AName: string);
    function EndRun: Boolean;
    procedure SaveOutputs;
    { Opens the right-hand preview area below a caption bar and returns the
      client panel that hosts the designer TImage. }
    function EnablePreview(const ACaption: string; AWidth: Integer = 640): TPanel;
    { Displays ARaster (borrowed, not owned) in the preview image and keeps it
      for the screenshot overlay. The raster is staged through a temporary
      PNG next to the executable and deleted right after loading. }
    procedure ShowRaster(ARaster: TMRaster; const ACaption: string = '');
    property PassCount: Integer read FPassCount;
    property FailCount: Integer read FFailCount;
  public
    constructor Create(AOwner: TComponent); override;
    function RunSmoke: Integer; virtual; abstract;
  end;

function ExeFolder: string;
function ExePrefix: string;
function ExePath(const ASuffix: string): string;
function FileSizeOf(const AFileName: string): Int64;

implementation

{$R *.lfm}

function ExeFolder: string;
begin
  Result := ExtractFilePath(ParamStr(0));
end;

function ExePrefix: string;
begin
  Result := ChangeFileExt(ExtractFileName(ParamStr(0)), '');
end;

function ExePath(const ASuffix: string): string;
begin
  Result := ExeFolder + ExePrefix + ASuffix;
end;

function FileSizeOf(const AFileName: string): Int64;
var
  fs: TFileStream;
begin
  Result := 0;
  if not FileExists(AFileName) then
    Exit;
  fs := TFileStream.Create(AFileName, fmOpenRead or fmShareDenyWrite);
  try
    Result := fs.Size;
  finally
    fs.Free;
  end;
end;

constructor TGIFDemoForm.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FLogPath := ExePath('_run.log');
  FShotPath := ExePath('_screen.jpg');
  FSaved := False;
  FPassCount := 0;
  FFailCount := 0;
  FButtonCount := 0;
  FPreviewRaster := nil;
  FMemo.Lines.Clear;
  OnClose := @HandleClose;
end;

procedure TGIFDemoForm.SetupDemo(const ATitle, ASubtitle, APurpose,
  AClickPath: string);
begin
  Caption := ATitle + ' - Z-GIF Demo';
  FTitleLabel.Caption := ATitle;
  FSubTitleLabel.Caption := ASubtitle;
  FBriefLabel.Caption := 'PURPOSE: ' + APurpose + LineEnding +
    'CLICK PATH: ' + AClickPath;
end;

function TGIFDemoForm.AddButton(const ACaption: string;
  AHandler: TNotifyEvent): TButton;
begin
  case FButtonCount of
    0: Result := FBtnAction1;
    1: Result := FBtnAction2;
    2: Result := FBtnAction3;
  else
    raise Exception.Create('GIFDemoBase: at most three action buttons are designed');
  end;
  Inc(FButtonCount);
  Result.Caption := ACaption;
  Result.OnClick := AHandler;
  Result.Visible := True;
end;

function TGIFDemoForm.EnablePreview(const ACaption: string;
  AWidth: Integer): TPanel;
begin
  FPreviewCaptionLabel.Caption := ACaption;
  FPreviewHost.Width := AWidth;
  FPreviewHost.Visible := True;
  Result := FPreviewClientPanel;
end;

procedure TGIFDemoForm.ShowRaster(ARaster: TMRaster;
  const ACaption: string);
var
  LTmp: string;
begin
  FPreviewRaster := ARaster;
  if ACaption <> '' then
    FPreviewCaptionLabel.Caption := ACaption;
  if (ARaster = nil) or (ARaster.Width <= 0) or (ARaster.Height <= 0) then
    begin
      FPreviewImage.Picture.Clear;
      Exit;
    end;
  LTmp := ExePath('_preview.png');
  try
    ARaster.SaveToPNGFile(LTmp);
    if FileExists(LTmp) then
      FPreviewImage.Picture.LoadFromFile(LTmp);
  except
  end;
  if FileExists(LTmp) then
    DeleteFile(LTmp);
  Repaint;
  Application.ProcessMessages;
end;

procedure TGIFDemoForm.ButtonClicked(Sender: TObject);
begin
  Application.ProcessMessages;
end;

procedure TGIFDemoForm.LogLine(const AText: string);
begin
  FMemo.Lines.Add(AText);
  try
    FMemo.Lines.SaveToFile(FLogPath + '.live');
  except
  end;
end;

procedure TGIFDemoForm.BeginRun(const AName: string);
begin
  FPassCount := 0;
  FFailCount := 0;
  FSaved := False;
  FMemo.Lines.Clear;
  LogLine('Z-GIF demo: ' + Caption);
  LogLine('ACTION: ' + AName);
  LogLine('------------------------------------------------------------');
  FStatusLabel.Caption := 'Running: ' + AName;
  Application.ProcessMessages;
end;

procedure TGIFDemoForm.Check(AOk: Boolean; const AName, ADetail: string);
var
  LTag: string;
begin
  if AOk then
    begin
      Inc(FPassCount);
      LTag := '[PASS] ';
    end
  else
    begin
      Inc(FFailCount);
      LTag := '[FAIL] ';
    end;
  if ADetail <> '' then
    LogLine(LTag + AName + ' | ' + ADetail)
  else
    LogLine(LTag + AName);
end;

function TGIFDemoForm.EndRun: Boolean;
begin
  LogLine('------------------------------------------------------------');
  LogLine(Format('SUMMARY pass=%d fail=%d', [FPassCount, FFailCount]));
  if FFailCount = 0 then
    FStatusLabel.Caption := Format('Done: %d checks passed.', [FPassCount])
  else
    FStatusLabel.Caption := Format('Done: %d passed, %d failed.', [FPassCount, FFailCount]);
  Repaint;
  Application.ProcessMessages;
  SaveOutputs;
  Result := FFailCount = 0;
end;

procedure TGIFDemoForm.SaveOutputs;
var
  bmp: Graphics.TBitmap;
  png: Graphics.TPortableNetworkGraphic;
  LPic: Graphics.TPortableNetworkGraphic;
  LOrigin, LPreview: TPoint;
  LRect: TRect;
  LTmp, LTmpPrev: string;
  LShot: TMRaster;
begin
  if FSaved then
    Exit;
  FSaved := True;
  try
    FMemo.Lines.Add('');
    FMemo.Lines.Add(Format('SUMMARY pass=%d fail=%d', [FPassCount, FFailCount]));
    FMemo.Lines.SaveToFile(FLogPath);
    DeleteFile(FLogPath + '.live');
    FMemo.Lines.Delete(FMemo.Lines.Count - 1);
    FMemo.Lines.Delete(FMemo.Lines.Count - 1);
  except
  end;
  try
    if HandleAllocated then
      begin
        bmp := Graphics.TBitmap.Create;
        png := Graphics.TPortableNetworkGraphic.Create;
        try
          GetFormImage(bmp);
          if (bmp.Width > 0) and (bmp.Height > 0) then
            begin
              { A TImage hosted in a nested panel can be missed by a GDI
                window capture; stamp the current preview raster over its
                rectangle so the saved JPEG always shows the decoded frame. }
              if (FPreviewHost <> nil) and FPreviewHost.Visible and
                (FPreviewRaster <> nil) and (FPreviewRaster.Width > 0) and
                (FPreviewRaster.Height > 0) and (FPreviewImage <> nil) and
                (FPreviewImage.Width > 0) and (FPreviewImage.Height > 0) then
                begin
                  LOrigin := Self.ClientToScreen(Point(0, 0));
                  LPreview := FPreviewImage.ClientToScreen(Point(0, 0));
                  LRect := Rect(LPreview.X - LOrigin.X, LPreview.Y - LOrigin.Y,
                    LPreview.X - LOrigin.X + FPreviewImage.ClientWidth,
                    LPreview.Y - LOrigin.Y + FPreviewImage.ClientHeight);
                  if (LRect.Right > LRect.Left) and (LRect.Bottom > LRect.Top) then
                    begin
                      LTmpPrev := FShotPath + '.preview.png';
                      FPreviewRaster.SaveToPNGFile(LTmpPrev);
                      if FileExists(LTmpPrev) then
                        begin
                          LPic := Graphics.TPortableNetworkGraphic.Create;
                          try
                            LPic.LoadFromFile(LTmpPrev);
                            bmp.Canvas.Brush.Color := clBlack;
                            bmp.Canvas.FillRect(LRect);
                            bmp.Canvas.StretchDraw(LRect, LPic);
                          finally
                            LPic.Free;
                            DeleteFile(LTmpPrev);
                          end;
                        end;
                    end;
                end;
              png.Assign(bmp);
              LTmp := FShotPath + '.tmp.png';
              png.SaveToFile(LTmp);
              if FileExists(LTmp) then
                begin
                  LShot := TMRaster.Create;
                  try
                    LShot.LoadFromFile(LTmp);
                    LShot.SaveToJpegYCbCrFile(FShotPath, GIFDemoShotQuality);
                  finally
                    DisposeObject(LShot);
                  end;
                  DeleteFile(LTmp);
                end;
            end;
        finally
          png.Free;
          bmp.Free;
        end;
      end;
  except
  end;
end;

procedure TGIFDemoForm.HandleClose(Sender: TObject;
  var CloseAction: TCloseAction);
begin
  SaveOutputs;
end;

end.