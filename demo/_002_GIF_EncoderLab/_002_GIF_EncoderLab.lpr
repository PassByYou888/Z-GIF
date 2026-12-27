program _002_GIF_EncoderLab;

{ Z-GIF demo _002_GIF_EncoderLab: palette quantization, dithering, interlacing,
  transparency and GIF89a file output. See README in this folder. }

{$mode objfpc}{$H+}

uses
  {$IFDEF UNIX}cthreads,{$ENDIF}
  SysUtils, Interfaces, Forms, LCLProc,
  _002_GIF_EncoderLabForm;
{$R *.res}

var
  DemoForm: TGIFEncoderLabForm;

begin
  RequireDerivedFormResource := True;
  Application.Scaled := True;
  Application.Initialize;
  Application.Title := 'Z-GIF Demo';
  Application.MainFormOnTaskbar := True;
  Application.CreateForm(TGIFEncoderLabForm, DemoForm);
  DemoForm.Show;
  Application.ProcessMessages;
  if (ParamCount >= 1) and (SameText(ParamStr(1), '-smoke') or SameText(ParamStr(1), '--auto')) then
    begin
      ExitCode := DemoForm.RunSmoke;
      Halt(ExitCode);
    end;
  Application.Run;
end.