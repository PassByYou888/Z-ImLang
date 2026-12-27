program _337_ImLangCLI;

{
  _337_ImLangCLI - command line front end of the Z.ImLang image generation language.

  Examples
    _337_ImLangCLI -e "card style=hero title=\"Hello\" out=hello.png"
    _337_ImLangCLI -f pack.ims -d cards
    _337_ImLangCLI -e "canvas 800x400 bg=#0f172a; text \"Hi\" 40 60 size=48 color=#fff" -o hi.png
    _337_ImLangCLI --list-styles
    _337_ImLangCLI --ref
}

{$MODE DELPHI}{$H+}
{$R '..\..\..\assets\imlang.res'}

uses
  {$IFDEF UNIX}cthreads,{$ENDIF}
  SysUtils, Classes, Z.Core, Z.Geometry2D, Z.MemoryRaster,
  Z.ImLang.Types, Z.ImLang.Syntax, Z.ImLang.Surface, Z.ImLang.Catalog,
  Z.ImLang.Engine, Z.ImLang;

var
  Src: string;
  ScriptFile: string;
  OutFile: string;
  OutDir: string;
  Theme: string;
  FontFile: string;
  FontDir: string;
  Quiet: Boolean;
  Mode: string;
  I, J, K: Integer;
  Opt: TImRunOptions;
  R: TImRunResult;
  Arg: string;

procedure Usage;
begin
  WriteLn('Z.ImLang CLI ' + ImLangVersion + ' - image generation language');
  WriteLn('');
  WriteLn('Usage:');
  WriteLn('  _337_ImLangCLI -e "<script>" [-o out.png] [-d outdir] [--theme name] [-q]');
  WriteLn('  _337_ImLangCLI -f script.ims [-d outdir] [--theme name] [--font-dir fonts] [--font file.zFont] [-q]');
  WriteLn('  _337_ImLangCLI "<script>" [-o out.png]');
  WriteLn('  _337_ImLangCLI --card "style=hero title=Hello out=hello.png"');
  WriteLn('  _337_ImLangCLI --list-styles | --list-templates | --list-palettes | --cheatsheet | --ref | --version');
  WriteLn('');
  WriteLn('The script is the Z.ImLang text language: card, pack, fuse, canvas, text, roundrect ...');
  WriteLn('Run --cheatsheet for a one-screen summary, --ref for the full reference.');
end;

function NextArg(var K: Integer; const Name: string): string;
begin
  if K >= ParamCount then
    begin
      WriteLn('missing value for ', Name);
      Halt(2);
    end;
  Inc(K);
  Result := ParamStr(K);
end;

begin
  Src := '';
  ScriptFile := '';
  OutFile := '';
  OutDir := '';
  Theme := '';
  FontFile := '';
  FontDir := '';
  Quiet := False;
  Mode := '';
  K := 1;
  while K <= ParamCount do
    begin
      Arg := ParamStr(K);
      if (Arg = '-h') or (Arg = '--help') or (Arg = '/?') then
        begin
          Usage;
          Exit;
        end
      else if Arg = '--version' then
        begin
          WriteLn(ImLangVersion);
          Exit;
        end
      else if Arg = '--ref' then
        begin
          Write(ImLanguageReference);
          Exit;
        end
      else if Arg = '--cheatsheet' then
        begin
          WriteLn(ImCheatSheet);
          Exit;
        end
      else if Arg = '--list-styles' then
  begin
    for J := 0 to ImCardStyleCount - 1 do
      WriteLn(Format('%.2d  %-6s %4dx%-4d %s', [J, ImCardStyleCategory(J),
        ImCardStyleDefaultW(J), ImCardStyleDefaultH(J), ImCardStyleName(J)]));
    Exit;
  end
  else if Arg = '--list-templates' then
  begin
    for J := 0 to ImTemplateCount - 1 do
      WriteLn(Format('%.2d  %-24s %4dx%-4d %-10s %-14s %s', [J, ImTemplateName(J),
        ImTemplateWidth(J), ImTemplateHeight(J), ImTemplateTheme(J),
        ImTemplateStyle(J), ImTemplateScene(J)]));
    Exit;
  end
      else if Arg = '--list-palettes' then
        begin
          WriteLn(ImPaletteListText(' '));
          Exit;
        end
      else if Arg = '-e' then
          Src := NextArg(K, '-e')
      else if Arg = '-f' then
          ScriptFile := NextArg(K, '-f')
      else if Arg = '-o' then
          OutFile := NextArg(K, '-o')
      else if Arg = '-d' then
          OutDir := NextArg(K, '-d')
      else if Arg = '--theme' then
          Theme := NextArg(K, '--theme')
      else if Arg = '--font' then
          FontFile := NextArg(K, '--font')
      else if (Arg = '--font-dir') or (Arg = '--fonts') then
          FontDir := NextArg(K, '--font-dir')
      else if (Arg = '-q') or (Arg = '--quiet') then
          Quiet := True
      else if Arg = '--card' then
          begin
            Src := 'card ' + NextArg(K, '--card');
            Mode := 'card';
          end
      else if (Length(Arg) > 0) and (Arg[1] <> '-') then
        begin
          Src := Arg;
          Mode := 'text';
        end
      else
        begin
          WriteLn('unknown option: ', Arg);
          Usage;
          Halt(2);
        end;
      Inc(K);
    end;

  if (Src = '') and (ScriptFile = '') then
    begin
      Usage;
      Halt(0);
    end;

  Opt := ImDefaultOptions;
  Opt.OutputFile := OutFile;
  Opt.Theme := Theme;
  Opt.FontFile := FontFile;
  Opt.FontDir := FontDir;
  Opt.Quiet := Quiet;
  if OutDir <> '' then
    Opt.OutputDir := ExpandFileName(OutDir);
  if ScriptFile <> '' then
    begin
      if not FileExists(ScriptFile) then
        begin
          WriteLn('script not found: ', ScriptFile);
          Halt(2);
        end;
      R := ImRunFile(ScriptFile, Opt);
    end
  else
      R := ImRunScript(Src, Opt);

  for J := 0 to High(R.Diags) do
    if not Quiet then
        WriteLn('diag: ', ImDiagText(R.Diags));
  for J := 0 to High(R.Outputs) do
    if not Quiet then
        WriteLn('out: ', R.Outputs[J]);
  if not Quiet then
      WriteLn('ok=', R.Ok, ' stmts=', R.StmtCount, ' outputs=', Length(R.Outputs));
  if R.Ok then
      Halt(0)
  else
      Halt(1);
end.


