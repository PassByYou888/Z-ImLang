program _343_ImLangWorkbench;

{$MODE DELPHI}{$H+}
{$APPTYPE GUI}

uses
  Interfaces, Forms,
  _343_ImLangWorkbenchForm;

var
  F: TForm;

begin
  Application.Initialize;
  Application.Title := 'Z.ImLang Studio 2.0';
  F := CreateStudioForm(Application);
  F.Caption := 'Z.ImLang Studio 2.0  ·  图片生成语言工作台';
  F.Show;
  Application.Run;
end.