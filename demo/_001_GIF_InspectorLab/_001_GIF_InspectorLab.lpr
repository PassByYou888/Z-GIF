program _001_GIF_InspectorLab;

{ Z-GIF demo _001_GIF_InspectorLab: GIF87a/89a inspector, decoder and
  animation preview. See README in this folder. }

{$mode objfpc}{$H+}

uses
  {$IFDEF UNIX}cthreads,{$ENDIF}
  SysUtils, Interfaces, Forms, LCLProc,
  _001_GIF_InspectorLabForm;
{$R *.res}

var
  DemoForm: TGIFInspectorForm;

begin
  RequireDerivedFormResource := True;
  Application.Scaled := True;
  Application.Initialize;
  Application.Title := 'Z-GIF Demo';
  Application.MainFormOnTaskbar := True;
  Application.CreateForm(TGIFInspectorForm, DemoForm);
  DemoForm.Show;
  Application.ProcessMessages;
  if (ParamCount >= 1) and (SameText(ParamStr(1), '-smoke') or SameText(ParamStr(1), '--auto')) then
    begin
      ExitCode := DemoForm.RunSmoke;
      Halt(ExitCode);
    end;
  Application.Run;
end.