program _339_ImLangPack;

{$MODE DELPHI}{$H+}
{$APPTYPE GUI}
{$R '..\..\..\assets\imlang.res'}

uses
  Interfaces, Forms,
  _339_ImLangPackForm;
{$R *.res}

var
  Demo: TForm;

begin
  RequireDerivedFormResource := True;
  Application.Scaled := True;
  Application.Initialize;
  Application.Title := '339_imlangpack';
  Demo := CreateDemoForm(Application);
  Demo.Caption := 'Z.ImLang 339  -  card pack factory';
  Demo.Show;
  Application.Run;
end.
