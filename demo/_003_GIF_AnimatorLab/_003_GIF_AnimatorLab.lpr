program _003_GIF_AnimatorLab;

{ Z-GIF demo _003_GIF_AnimatorLab: animated GIF89a writer with frame-delta
  optimization, per-frame delays and NETSCAPE2.0 looping. See README in this
  folder. }

{$mode objfpc}{$H+}

uses
  {$IFDEF UNIX}cthreads,{$ENDIF}
  SysUtils, Interfaces, Forms, LCLProc,
  _003_GIF_AnimatorLabForm;
{$R *.res}

var
  DemoForm: TGIFAnimatorLabForm;

begin
  RequireDerivedFormResource := True;
  Application.Scaled := True;
  Application.Initialize;
  Application.Title := 'Z-GIF Demo';
  Application.MainFormOnTaskbar := True;
  Application.CreateForm(TGIFAnimatorLabForm, DemoForm);
  DemoForm.Show;
  Application.ProcessMessages;
  if (ParamCount >= 1) and (SameText(ParamStr(1), '-smoke') or SameText(ParamStr(1), '--auto')) then
    begin
      ExitCode := DemoForm.RunSmoke;
      Halt(ExitCode);
    end;
  Application.Run;
end.