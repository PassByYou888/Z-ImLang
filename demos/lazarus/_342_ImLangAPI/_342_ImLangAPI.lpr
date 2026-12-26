program _342_ImLangAPI;

{ _342_ImLangAPI - console demo of the Z.ImLang Pascal API (no script file).

  Shows the three layers a host program can call directly:
    1. Surface layer  - TImSurface drawing primitives (roundrect, text, image)
    2. Catalog layer  - ImDrawCardWithPalette for the 29 built-in card styles
    3. Facade layer   - ImRunText(...) for text scripts, plus the reference text }

{$MODE DELPHI}{$H+}
{$R '..\..\..\assets\imlang.res'}

uses
  {$IFDEF UNIX}cthreads,{$ENDIF}
  SysUtils, Classes, Math, Z.Core, Z.Geometry2D, Z.MemoryRaster,
  Z.ImLang.Types, Z.ImLang.Syntax, Z.ImLang.Surface, Z.ImLang.Catalog,
  Z.ImLang.Engine, Z.ImLang;

var
  Dir: string;
  R: TImRunResult;
  I: Integer;
  Ref: TStringArray;
begin
  Dir := ExtractFilePath(ParamStr(0)) + 'imlang_out' + PathDelim + 'api';
  ForceDirectories(Dir);
  WriteLn('Z.ImLang API demo  version ', ZImLangVersion);
  WriteLn('styles=', ImCardStyleCount, '  palettes=', Length(ImSplit(ImPaletteNames, ',')));
  WriteLn('first styles: ', ImStyleListText(' | '));

  { 1. Text script via the facade }
  R := ImRunText(
    'let who = "Z.ImLang"' + #10 +
    'card style=hero theme=ocean tag="API DEMO" title="Hello $who" subtitle="rendered by ImRunText from a string" author="Z-Studio" footer="zpascal.net" out="api_script.png"' + #10 +
    'save "' + StringReplace(Dir + PathDelim + 'api_script.png', '\', '/', [rfReplaceAll]) + '"', Dir);
  { the card already wrote api_script.png; keep the demo output tidy }
  WriteLn('script run ok=', R.Ok, ' outputs=', Length(R.Outputs), ' stmts=', R.StmtCount);

  { 2. Full reference text produced by the language itself }
  Ref := ImSplit(ImLanguageReference, #10);
  WriteLn('reference lines=', Length(Ref));
  for I := 0 to Min(5, High(Ref)) do
      WriteLn('  ', Ref[I]);

  WriteLn('done. See imlang_out\api\');
end.
