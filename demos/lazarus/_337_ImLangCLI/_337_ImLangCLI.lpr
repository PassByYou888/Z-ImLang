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
  {$IFDEF MSWINDOWS}Windows, ShellAPI,{$ENDIF}
  SysUtils, Classes, Z.Core, Z.Geometry2D, Z.MemoryRaster,
  Z.ImLang.Types, Z.ImLang.Syntax, Z.ImLang.Surface, Z.ImLang.Catalog,
  Z.ImLang.Engine, Z.ImLang.Integrations, Z.ImLang.AutoMatch, Z.ImLang.Industries, Z.ImLang;

function ArgUtf8(const S: string): string;
begin
  Result := S;
end;

{$IFDEF MSWINDOWS}
function WinArgUtf8(K: Integer): string;
var
  Cmd: UnicodeString;
  Argv: array of PWideChar;
  P: PPWideChar;
  N, I, M: Integer;
  W: UnicodeString;
begin
  Result := '';
  Cmd := GetCommandLineW;
  if Cmd = '' then Exit;
  P := CommandLineToArgvW(PWideChar(Cmd), @N);
  if (P = nil) or (K < 0) or (K >= N) then Exit;
  SetLength(Argv, N);
  for I := 0 to N - 1 do Argv[I] := P[I];
  if K < N then
    begin
      W := UnicodeString(Argv[K]);
      M := WideCharToMultiByte(CP_UTF8, 0, PWideChar(W), Length(W), nil, 0, nil, nil);
      SetLength(Result, M);
      if M > 0 then
          WideCharToMultiByte(CP_UTF8, 0, PWideChar(W), Length(W), PAnsiChar(Result), M, nil, nil);
    end;
  LocalFree(HLOCAL(P));
end;
{$ENDIF}

function GetArgUtf8(K: Integer): string;
begin
  {$IFDEF MSWINDOWS}
  Result := WinArgUtf8(K);
  {$ELSE}
  Result := GetArgUtf8(K);
  {$ENDIF}
end;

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
  AiPrompt: string;
  I, J, K: Integer;
  Opt: TImRunOptions;
  R: TImRunResult;
  Arg: string;
  AutoPath, AutoText, Intent, AutoName: string;
  AutoTop: Integer;
  AutoNoRender, AutoMode: Boolean;
  AutoRes: TImAutoResult;

procedure Usage;
begin
  WriteLn('Z.ImLang CLI ' + ImLangVersion + ' - image generation language');
  WriteLn('');
  WriteLn('Usage:');
  WriteLn('  _337_ImLangCLI -e "<script>" [-o out.png] [-d outdir] [--theme name] [-q]');
  WriteLn('  _337_ImLangCLI -f script.ims [-d outdir] [--theme name] [--font-dir fonts] [--font file.zFont] [-q]');
  WriteLn('  _337_ImLangCLI "<script>" [-o out.png]');
  WriteLn('  _337_ImLangCLI --card "style=hero title=Hello out=hello.png"');
  WriteLn('  _337_ImLangCLI --ai "一张赛博朋克风格的产品海报" --theme ocean -o poster.png');
  WriteLn('  _337_ImLangCLI --auto data_folder --intent "季度汇报 数据看板" --top 3 -d out');
  WriteLn('  _337_ImLangCLI --auto-text "标题: ...\n- 要点1\n- 要点2" --intent "海报"');
  WriteLn('  _337_ImLangCLI --sd-status | --llm-status');
  WriteLn('  _337_ImLangCLI --list-styles | --list-templates | --list-palettes | --list-industries | --cheatsheet | --ref | --version');
  WriteLn('');
  WriteLn('Integrated services:');
  WriteLn('  zSD Studio : Z_SD_API_URL (default http://127.0.0.1:8795), script sd_image "prompt" out="ai.png"');
  WriteLn('  LLM        : Z_IMLANG_LLM_URL (auto-discovers 1234/18080/19100/8080), script llm_script "request"');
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
  Result := GetArgUtf8(K);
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
  AutoPath := '';
  AutoText := '';
  Intent := '';
  AutoName := '';
  AutoTop := 3;
  AutoNoRender := False;
  AutoMode := False;
  K := 1;
  while K <= ParamCount do
    begin
      Arg := GetArgUtf8(K);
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
      else if Arg = '--sd-status' then
        begin
          if ImSDHealth('', ImSDDefaultToken, Src, Arg) then
              WriteLn('zSD OK: ', Src)
          else
            begin
              WriteLn('zSD FAIL: ', Arg);
              Halt(1);
            end;
          Exit;
        end
      else if Arg = '--llm-status' then
        begin
          if ImLLMHealth('', '', Src, Arg) then
              WriteLn('LLM OK: ', Src)
          else
            begin
              WriteLn('LLM FAIL: ', Arg);
              Halt(1);
            end;
          Exit;
        end
      else if Arg = '--ai' then
        begin
          AiPrompt := NextArg(K, '--ai');
          AiPrompt := StringReplace(StringReplace(AiPrompt, '\', '\\', [rfReplaceAll]), '"', '\"', [rfReplaceAll]);
          Mode := 'ai';
          Src := 'llm_script "' + AiPrompt + '" out="ai_cli.ims"';
        end
      else if Arg = '--auto' then
        begin
          AutoPath := NextArg(K, '--auto');
          AutoMode := True;
        end
      else if Arg = '--auto-text' then
        begin
          AutoText := NextArg(K, '--auto-text');
          AutoMode := True;
        end
      else if Arg = '--intent' then
          Intent := NextArg(K, '--intent')
      else if Arg = '--top' then
          AutoTop := StrToIntDef(NextArg(K, '--top'), 3)
      else if Arg = '--name' then
          AutoName := NextArg(K, '--name')
      else if Arg = '--no-render' then
          AutoNoRender := True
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
      else if Arg = '--list-industries' then
        begin
          Write(ImIndustryCatalogText);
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

  if AutoMode then
    begin
      if not ImAutoRun(AutoPath, AutoText, Intent, Theme, OutDir, AutoName,
        AutoTop, not AutoNoRender, AutoRes) then
        begin
          WriteLn('auto: FAIL: ', AutoRes.Error);
          for J := 0 to High(AutoRes.Candidates) do
            WriteLn(Format('  #%d %-24s score=%d  %s', [J + 1,
              AutoRes.Candidates[J].Template, AutoRes.Candidates[J].Score,
              AutoRes.Candidates[J].Reason]));
          Halt(1);
        end;
      WriteLn('auto: ', AutoRes.Profile.Summary);
      if AutoRes.IndustryLine <> '' then
        WriteLn('industry: ', AutoRes.IndustryLine);
      for J := 0 to High(AutoRes.Candidates) do
        WriteLn(Format('  #%d %-24s score=%-3d %dx%d  %s', [J + 1,
          AutoRes.Candidates[J].Template, AutoRes.Candidates[J].Score,
          AutoRes.Candidates[J].W, AutoRes.Candidates[J].H,
          AutoRes.Candidates[J].Reason]));
      WriteLn('selected: ', AutoRes.Selected.Template);
      WriteLn('script: ', AutoRes.ScriptPath);
      if AutoRes.RenderOk then
        WriteLn('out: ', AutoRes.ImagePath)
      else
        WriteLn('render: skipped');
      if AutoRes.Ok then Halt(0) else Halt(1);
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
  if Mode = 'ai' then
    begin
      if Theme <> '' then Src := Src + ' theme=' + Theme;
      Src := Src + ' w=1200 h=630';
    end;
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


