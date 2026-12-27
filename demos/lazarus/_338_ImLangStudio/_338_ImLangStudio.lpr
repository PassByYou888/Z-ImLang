program _338_ImLangStudio;

{$MODE DELPHI}{$H+}
{$APPTYPE GUI}
{$R '..\..\..\assets\imlang.res'}

uses
  Interfaces, Forms,
  _338_ImLangStudioForm;
{$R *.res}

var
  Demo: TForm;

begin
  RequireDerivedFormResource := True;
  Application.Scaled := True;
  Application.Initialize;
  Application.Title := '338_imlangstudio';
  Demo := CreateDemoForm(Application);
  Demo.Caption := 'Z.ImLang 338  -  card studio';
  Demo.Show;
  Application.Run;
end.
