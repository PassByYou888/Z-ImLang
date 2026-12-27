program _340_ImLangFusion;

{$MODE DELPHI}{$H+}
{$APPTYPE GUI}
{$R '..\..\..\assets\imlang.res'}

uses
  Interfaces, Forms,
  _340_ImLangFusionForm;
{$R *.res}

var
  Demo: TForm;

begin
  RequireDerivedFormResource := True;
  Application.Scaled := True;
  Application.Initialize;
  Application.Title := '340_imlangfusion';
  Demo := CreateDemoForm(Application);
  Demo.Caption := 'Z.ImLang 340  -  fusion lab';
  Demo.Show;
  Application.Run;
end.
