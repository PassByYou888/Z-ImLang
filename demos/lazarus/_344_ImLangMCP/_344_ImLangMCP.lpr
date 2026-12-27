program _344_ImLangMCP;

{
  _344_ImLangMCP - native MCP server for the Z.ImLang image generation language.

  Transports
    --stdio                 newline-delimited JSON-RPC on stdin/stdout (default)
    --http 127.0.0.1:19892  Streamable HTTP: POST /mcp and GET /health

  Common options
    --workspace DIR         base folder for relative paths (default current dir)
    --server-name NAME      serverInfo.name (default imlang-mcp)
    --token TOKEN           optional Bearer token for HTTP
    --http-path /mcp        HTTP endpoint path
    --run-ms N              HTTP mode: stop after N milliseconds (0 = run forever)
    --version               print language + MCP version
    --help                  show usage

  Tools (10): imlang_capabilities, imlang_render, imlang_render_card,
    imlang_render_pack, imlang_fuse_images, imlang_list_styles,
    imlang_list_palettes, imlang_list_examples, imlang_get_example,
    imlang_language_reference.
}

{$IFDEF FPC}
{$mode delphi}{$H+}
{$R '..\..\..\assets\imlang.res'}
{$ENDIF}

uses
  {$IFDEF UNIX}{$IFDEF FPC}cthreads,{$ENDIF}{$ENDIF}
  SysUtils, Classes, Z.Core, Z.ImLang, Z.ImLang.MCP
  {$IFDEF MSWINDOWS}, Windows{$ENDIF};

procedure Usage;
begin
  WriteLn('Z.ImLang MCP ' + C_IMLANG_MCP_VERSION + ' (language ' + ZImLangVersion + ')');
  WriteLn('  _344_ImLangMCP --stdio [--workspace DIR] [--server-name NAME]');
  WriteLn('  _344_ImLangMCP --http 127.0.0.1:19892 [--http-path /mcp] [--token TOKEN]');
  WriteLn('                 [--workspace DIR] [--run-ms 0]');
  WriteLn('  --version | --help');
  WriteLn('  HTTP endpoints: POST /mcp (JSON-RPC 2.0) and GET /health');
  WriteLn('  Tools: imlang_capabilities, imlang_render, imlang_render_card,');
  WriteLn('         imlang_render_pack, imlang_fuse_images, imlang_list_styles,');
  WriteLn('         imlang_list_palettes, imlang_list_examples, imlang_get_example,');
  WriteLn('         imlang_language_reference');
end;

var
  Transport, Workspace, ServerName, HttpListen, HttpPath, Token, Arg, Next: string;
  RunMS: Int64;
  Core: TImMCPCore;
  HttpServer: TImMCPHttpServer;
  Line, Resp: string;
  Buf: RawByteString;
  H: THandle;
  I: Integer;
  StartTick: TTimeTick;

function TakeValue(const Name: string): string;
begin
  if I >= ParamCount then
    begin
      WriteLn(StdErr, 'missing value for ' + Name);
      Halt(2);
    end;
  Inc(I);
  Result := ParamStr(I);
end;

begin
  Transport := 'stdio';
  Workspace := GetCurrentDir;
  ServerName := C_IMLANG_MCP_SERVER_DEFAULT;
  HttpListen := '127.0.0.1:19892';
  HttpPath := C_IMLANG_MCP_HTTP_PATH;
  Token := '';
  RunMS := 0;
  I := 1;
  while I <= ParamCount do
    begin
      Arg := ParamStr(I);
      if Arg = '--stdio' then Transport := 'stdio'
      else if Arg = '--http' then begin Transport := 'http'; HttpListen := TakeValue('--http'); end
      else if Arg = '--http-listen' then begin Transport := 'http'; HttpListen := TakeValue('--http-listen'); end
      else if Arg = '--http-path' then HttpPath := TakeValue('--http-path')
      else if Arg = '--token' then Token := TakeValue('--token')
      else if Arg = '--workspace' then Workspace := TakeValue('--workspace')
      else if Arg = '--server-name' then ServerName := TakeValue('--server-name')
      else if Arg = '--run-ms' then RunMS := StrToInt64Def(TakeValue('--run-ms'), 0)
      else if Arg = '--version' then begin WriteLn('Z.ImLang MCP ' + C_IMLANG_MCP_VERSION + ' language ' + ZImLangVersion); Halt(0); end
      else if (Arg = '-h') or (Arg = '--help') or (Arg = '/?') then begin Usage; Halt(0); end
      else
        begin
          WriteLn(StdErr, 'unknown argument: ' + Arg);
          Usage;
          Halt(2);
        end;
      Inc(I);
    end;
  if (Transport <> 'stdio') and (Transport <> 'http') then
    begin
      WriteLn(StdErr, 'unsupported transport: ' + Transport);
      Halt(2);
    end;
  if not DirectoryExists(Workspace) then
      ForceDirectories(Workspace);
  Core := TImMCPCore.Create(ServerName, Workspace);
  HttpServer := nil;
  try
    if Transport = 'stdio' then
      begin
        WriteLn(StdErr, '[ready] Z.ImLang MCP stdio server="' + ServerName +
          '" workspace="' + Core.Workspace + '" tools=' + IntToStr(C_IMLANG_MCP_TOOL_COUNT));
        Flush(StdErr);
        while not EOF(Input) do
          begin
            ReadLn(Line);
            if (Length(Line) >= 3) and (Line[1] = #$EF) and (Line[2] = #$BB) and (Line[3] = #$BF) then
                Delete(Line, 1, 3);
            Line := Trim(Line);
            if Line = '' then
                Continue;
            Core.HandleJson(Line, Resp);
            if Resp <> '' then
              begin
                { Write raw UTF-8 bytes: WriteLn would re-encode through the
                  console code page and corrupt non-ASCII JSON (e.g. Chinese). }
                Buf := Resp;
                SetLength(Buf, Length(Buf) + 1);
                Buf[Length(Buf)] := #10;
                {$IFDEF MSWINDOWS}
                H := GetStdHandle(STD_OUTPUT_HANDLE);
                {$ELSE}
                H := 1;
                {$ENDIF}
                FileWrite(H, Buf[1], Length(Buf));
              end;
          end;
      end
    else
      begin
        HttpServer := TImMCPHttpServer.Create(Core, HttpListen, HttpPath, Token);
        if not HttpServer.Start then
          begin
            WriteLn(StdErr, '[error] MCP HTTP start failed: ' + HttpServer.LastError);
            Halt(1);
          end;
        WriteLn(StdErr, '[ready] Z.ImLang MCP http="http://' + HttpServer.BindHost + ':' +
          IntToStr(HttpServer.Port) + HttpServer.Path + '" tools=' + IntToStr(C_IMLANG_MCP_TOOL_COUNT) +
          ' auth=' + BoolToStr(Trim(Token) <> '', 'True', 'False') +
          ' workspace="' + Core.Workspace + '"');
        Flush(StdErr);
        StartTick := GetTimeTick;
        while True do
          begin
            Sleep(100);
            if (RunMS > 0) and ((GetTimeTick - StartTick) >= TTimeTick(RunMS)) then
                Break;
          end;
        HttpServer.Stop;
        WriteLn(StdErr, '[stopped] requests=' + IntToStr(HttpServer.RequestCount));
      end;
  finally
    HttpServer.Free;
    Core.Free;
  end;
end.

