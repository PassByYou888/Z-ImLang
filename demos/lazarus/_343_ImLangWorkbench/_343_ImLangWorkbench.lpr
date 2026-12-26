program _343_ImLangWorkbench;

{$MODE DELPHI}{$H+}
{$APPTYPE GUI}

uses
  Interfaces, Forms,
  _343_ImLangWorkbenchForm;

begin
  Application.Initialize;
  Application.Title := 'Z.ImLang Workbench';
  Application.CreateForm(TImLangWorkbenchForm, ImLangWorkbenchForm);
  Application.Run;
end.