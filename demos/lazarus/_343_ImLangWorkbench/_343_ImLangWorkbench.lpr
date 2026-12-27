program _343_ImLangWorkbench;

{$MODE DELPHI}{$H+}
{$APPTYPE GUI}
{$R '..\..\..\assets\imlang.res'}

{
  Z.ImLang Studio - GUI workbench and embedded native MCP server.

  Normal launch opens the Studio UI and automatically exposes the native MCP
  HTTP endpoint on 127.0.0.1:19892 (POST /mcp, GET /health).  The same binary
  also speaks MCP directly without starting the UI:

    Z.ImLang.Workbench.exe --mcp
        newline-delimited JSON-RPC over stdin/stdout
    Z.ImLang.Workbench.exe --mcp-http [127.0.0.1:19892]
        Streamable HTTP (POST /mcp, GET /health)
    --workspace DIR, --server-name NAME, --token TOKEN, --http-path /mcp,
    --run-ms N, --version, --mcp-help

  UI options (normal GUI launch):
    --open FILE.ims          open a project file on startup
    --no-mcp                 disable the built-in MCP HTTP server
    --mcp-port=19892         change the built-in MCP HTTP port
    --mcp-token=TOKEN        require Bearer / X-MCP-Token on HTTP calls
    --soft --shot=FILE       screenshot/self-test mode (see UI docs)
}

uses
  {$IFDEF UNIX}cthreads,{$ENDIF}
  {$IFDEF MSWINDOWS}Windows,{$ENDIF}
  SysUtils, Classes, Z.Core, Z.ImLang, Z.ImLang.MCP,
  Interfaces, Graphics, Forms, ExtCtrls, Controls, _343_ImLangWorkbenchForm;
{$R *.res}

type
  TPreviewWatchForm = class(TForm)
  public
    Img: TImage;
    Timer: TTimer;
    WatchFile: string;
    LastStamp: string;
    procedure Tick(Sender: TObject);
    procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
  end;

procedure TPreviewWatchForm.Tick(Sender: TObject);
var
  Stamp: string;
  FS: TFileStream;
begin
  if not FileExists(WatchFile) then
      Exit;
  Stamp := IntToStr(FileAge(WatchFile));
  try
    FS := TFileStream.Create(WatchFile, fmOpenRead or fmShareDenyNone);
    try
      Stamp := Stamp + ':' + IntToStr(FS.Size);
    finally
      FS.Free;
    end;
  except
    Exit;
  end;
  if Stamp = LastStamp then
      Exit;
  try
    Img.Picture.LoadFromFile(WatchFile);
    LastStamp := Stamp;
    Caption := Format('Z.ImLang 实时预览  ·  %dx%d  ·  可拖到任意显示器  ·  Esc 关闭',
      [Img.Picture.Width, Img.Picture.Height]);
  except
    { keep polling; the writer may still be flushing the file }
  end;
end;

procedure TPreviewWatchForm.FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if Key = 27 then
      Close;
end;

function RunPreviewWindowMode: Boolean;
var
  I: Integer;
  HasPreview: Boolean;
  Arg, Watch: string;
  PF: TPreviewWatchForm;
begin
  Result := False;
  HasPreview := False;
  Watch := '';
  for I := 1 to ParamCount do
    begin
      Arg := ParamStr(I);
      if Arg = '--preview-window' then
          HasPreview := True
      else if Copy(Arg, 1, 8) = '--watch=' then
          Watch := Copy(Arg, 9, MaxInt)
      else if (Arg = '--watch') and (I < ParamCount) then
          Watch := ParamStr(I + 1);
    end;
  if not HasPreview then
      Exit;
  Result := True;
  RequireDerivedFormResource := True;
  Application.Scaled := True;
  Application.Initialize;
  Application.Title := 'Z.ImLang Preview';
  PF := TPreviewWatchForm.Create(Application);
  PF.WatchFile := Watch;
  PF.Caption := 'Z.ImLang 实时预览  ·  Esc 关闭';
  PF.ClientWidth := 1024;
  PF.ClientHeight := 640;
  PF.Color := clBlack;
  PF.KeyPreview := True;
  PF.OnKeyDown := PF.FormKeyDown;
  PF.Img := TImage.Create(PF);
  PF.Img.Parent := PF;
  PF.Img.Align := alClient;
  PF.Img.Stretch := True;
  PF.Img.Proportional := True;
  PF.Img.Center := True;
  PF.Timer := TTimer.Create(PF);
  PF.Timer.Interval := 350;
  PF.Timer.OnTimer := PF.Tick;
  PF.Timer.Enabled := True;
  PF.Show;
  PF.Tick(nil);
  Application.Run;
  Application.Terminate;
end;

{$IFDEF MSWINDOWS}
var
  GInBuf: RawByteString;
  GInPos: Integer;

function StdWrite(const H: THandle; const S: RawByteString): Boolean;
var
  Data: RawByteString;
  Written, Left: DWORD;
  P: PByte;
begin
  Result := False;
  if H = 0 then
      Exit;
  Data := S;
  Left := Length(Data);
  if Left = 0 then
      Exit(True);
  P := PByte(@Data[1]);
  while Left > 0 do
    begin
      if (not WriteFile(H, P^, Left, Written, nil)) or (Written = 0) then
          Exit;
      Inc(P, Written);
      Dec(Left, Written);
    end;
  Result := True;
end;

procedure McpOutLine(const S: RawByteString);
begin
  StdWrite(GetStdHandle(STD_OUTPUT_HANDLE), S + #10);
end;

procedure McpErrLine(const S: RawByteString);
begin
  StdWrite(GetStdHandle(STD_ERROR_HANDLE), S + #10);
end;

function McpReadLine(out ALine: string): Boolean;
var
  H: THandle;
  Buf: array[0..4095] of Byte;
  N: DWORD;
  I, LF: Integer;
  Chunk, Line: RawByteString;
begin
  Line := '';
  Result := False;
  H := GetStdHandle(STD_INPUT_HANDLE);
  while True do
    begin
      LF := 0;
      for I := GInPos to Length(GInBuf) do
        if GInBuf[I] = #10 then
          begin
            LF := I;
            Break;
          end;
      if LF > 0 then
        begin
          Line := Copy(GInBuf, GInPos, LF - GInPos);
          GInPos := LF + 1;
          if (Length(Line) > 0) and (Line[Length(Line)] = #13) then
              Delete(Line, Length(Line), 1);
          ALine := Line;
          Exit(True);
        end;
      if GInPos > Length(GInBuf) then
        begin
          GInBuf := '';
          GInPos := 1;
        end;
      if (H = 0) or (not ReadFile(H, Buf[0], SizeOf(Buf), N, nil)) or (N = 0) then
        begin
          if GInPos <= Length(GInBuf) then
            begin
              Line := Copy(GInBuf, GInPos, MaxInt);
              GInPos := Length(GInBuf) + 1;
              if (Length(Line) > 0) and (Line[Length(Line)] = #13) then
                  Delete(Line, Length(Line), 1);
              ALine := Line;
              Exit(Line <> '');
            end;
          ALine := '';
          Exit(False);
        end;
      SetLength(Chunk, N);
      Move(Buf[0], Chunk[1], N);
      GInBuf := GInBuf + Chunk;
    end;
end;
{$ELSE}
procedure McpOutLine(const S: string);
begin
  WriteLn(S);
  Flush(Output);
end;

procedure McpErrLine(const S: string);
begin
  WriteLn(StdErr, S);
  Flush(StdErr);
end;

function McpReadLine(out Line: string): Boolean;
begin
  if EOF(Input) then
    begin
      Line := '';
      Exit(False);
    end;
  ReadLn(Line);
  Result := True;
end;
{$ENDIF}

function TakeMcpValue(var I: Integer; const Name: string): string;
begin
  if I >= ParamCount then
    begin
      McpErrLine('missing value for ' + Name);
      Halt(2);
    end;
  Inc(I);
  Result := ParamStr(I);
end;

procedure McpUsage;
begin
  McpOutLine('Z.ImLang Studio ' + ZImLangVersion + ' - embedded MCP server ' + C_IMLANG_MCP_VERSION);
  McpOutLine('  Z.ImLang.Workbench.exe --mcp [--workspace DIR] [--server-name NAME]');
  McpOutLine('  Z.ImLang.Workbench.exe --mcp-http [127.0.0.1:19892] [--http-path /mcp] [--token TOKEN]');
  McpOutLine('                         [--workspace DIR] [--run-ms 0]');
  McpOutLine('  Z.ImLang.Workbench.exe --mcp-help | --version');
  McpOutLine('  HTTP endpoints: POST /mcp (JSON-RPC 2.0) and GET /health');
  McpOutLine('  Tools (10): imlang_capabilities, imlang_render, imlang_render_card,');
  McpOutLine('    imlang_render_pack, imlang_fuse_images, imlang_list_styles,');
  McpOutLine('    imlang_list_palettes, imlang_list_examples, imlang_get_example,');
  McpOutLine('    imlang_language_reference');
end;

{ Returns True after running an MCP console session.  The caller exits
  immediately afterwards; normal GUI startup is untouched. }
function RunEmbeddedMcpMode: Boolean;
var
  I: Integer;
  HasMcp: Boolean;
  Arg, Transport, Workspace, ServerName, HttpListen, HttpPath, Token, Line, Resp: string;
  RunMS, StartTick: Int64;
  Core: TImMCPCore;
  HttpServer: TImMCPHttpServer;
begin
  Result := False;
  HasMcp := False;
  for I := 1 to ParamCount do
    begin
      Arg := ParamStr(I);
      if (Arg = '--mcp') or (Arg = '--mcp-stdio') or (Arg = '--stdio') or
         (Arg = '--mcp-http') or (Copy(Arg, 1, 11) = '--mcp-http=') or
         (Arg = '--mcp-listen') or (Copy(Arg, 1, 13) = '--mcp-listen=') or
         (Arg = '--http') or (Copy(Arg, 1, 7) = '--http=') or
         (Arg = '--mcp-help') then
        HasMcp := True;
    end;
  if not HasMcp then
      Exit;

  {$IFDEF MSWINDOWS}
  GInBuf := '';
  GInPos := 1;
  {$ENDIF}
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
      if (Arg = '--mcp') or (Arg = '--mcp-stdio') or (Arg = '--stdio') then
          Transport := 'stdio'
      else if Arg = '--mcp-http' then
        begin
          Transport := 'http';
          if (I < ParamCount) and (Copy(ParamStr(I + 1), 1, 2) <> '--') then
            begin
              Inc(I);
              HttpListen := ParamStr(I);
            end;
        end
      else if Copy(Arg, 1, 11) = '--mcp-http=' then
        begin
          Transport := 'http';
          HttpListen := Copy(Arg, 12, MaxInt);
        end
      else if Arg = '--mcp-listen' then
        begin
          Transport := 'http';
          HttpListen := TakeMcpValue(I, '--mcp-listen');
        end
      else if Copy(Arg, 1, 13) = '--mcp-listen=' then
        begin
          Transport := 'http';
          HttpListen := Copy(Arg, 14, MaxInt);
        end
      else if Arg = '--http' then
        begin
          Transport := 'http';
          if (I < ParamCount) and (Copy(ParamStr(I + 1), 1, 2) <> '--') then
            begin
              Inc(I);
              HttpListen := ParamStr(I);
            end;
        end
      else if Copy(Arg, 1, 7) = '--http=' then
        begin
          Transport := 'http';
          HttpListen := Copy(Arg, 8, MaxInt);
        end
      else if Arg = '--workspace' then Workspace := TakeMcpValue(I, '--workspace')
      else if Copy(Arg, 1, 12) = '--workspace=' then Workspace := Copy(Arg, 13, MaxInt)
      else if Arg = '--server-name' then ServerName := TakeMcpValue(I, '--server-name')
      else if Copy(Arg, 1, 14) = '--server-name=' then ServerName := Copy(Arg, 15, MaxInt)
      else if Arg = '--http-path' then HttpPath := TakeMcpValue(I, '--http-path')
      else if Copy(Arg, 1, 12) = '--http-path=' then HttpPath := Copy(Arg, 13, MaxInt)
      else if Arg = '--token' then Token := TakeMcpValue(I, '--token')
      else if Copy(Arg, 1, 8) = '--token=' then Token := Copy(Arg, 9, MaxInt)
      else if Arg = '--run-ms' then RunMS := StrToInt64Def(TakeMcpValue(I, '--run-ms'), 0)
      else if Copy(Arg, 1, 9) = '--run-ms=' then RunMS := StrToInt64Def(Copy(Arg, 10, MaxInt), 0)
      else if Arg = '--version' then
        begin
          McpOutLine('Z.ImLang Studio ' + ZImLangVersion + ' MCP ' + C_IMLANG_MCP_VERSION);
          Halt(0);
        end
      else if (Arg = '--mcp-help') or (Arg = '-h') or (Arg = '--help') then
        begin
          McpUsage;
          Halt(0);
        end
      else
        begin
          McpErrLine('unknown argument: ' + Arg);
          McpUsage;
          Halt(2);
        end;
      Inc(I);
    end;

  if Trim(HttpListen) = '' then
      HttpListen := '127.0.0.1:19892';
  if not DirectoryExists(Workspace) then
      ForceDirectories(Workspace);

  Core := TImMCPCore.Create(ServerName, Workspace);
  HttpServer := nil;
  try
    if Transport = 'stdio' then
      begin
        McpErrLine('[ready] Z.ImLang Studio MCP stdio server="' + ServerName +
          '" workspace="' + Core.Workspace + '" tools=' + IntToStr(C_IMLANG_MCP_TOOL_COUNT));
        while McpReadLine(Line) do
          begin
            if (Length(Line) >= 3) and (Line[1] = #$EF) and (Line[2] = #$BB) and (Line[3] = #$BF) then
                Delete(Line, 1, 3);
            Line := Trim(Line);
            if Line = '' then
                Continue;
            Core.HandleJson(Line, Resp);
            if Resp <> '' then
              begin
                McpOutLine(Resp);
              end;
          end;
      end
    else
      begin
        HttpServer := TImMCPHttpServer.Create(Core, HttpListen, HttpPath, Token);
        if not HttpServer.Start then
          begin
            McpErrLine('[error] MCP HTTP start failed: ' + HttpServer.LastError);
            Halt(1);
          end;
        McpErrLine('[ready] Z.ImLang Studio MCP http="http://' + HttpServer.BindHost + ':' +
          IntToStr(HttpServer.Port) + HttpServer.Path + '" tools=' + IntToStr(C_IMLANG_MCP_TOOL_COUNT) +
          ' auth=' + BoolToStr(Trim(Token) <> '', 'True', 'False') +
          ' workspace="' + Core.Workspace + '"');
        StartTick := GetTimeTick;
        while True do
          begin
            Sleep(100);
            if (RunMS > 0) and ((GetTimeTick - StartTick) >= TTimeTick(RunMS)) then
                Break;
          end;
        HttpServer.Stop;
        McpErrLine('[stopped] requests=' + IntToStr(HttpServer.RequestCount));
      end;
  finally
    HttpServer.Free;
    Core.Free;
  end;
  Result := True;
end;

var
  F: TForm;

begin
  if RunEmbeddedMcpMode then
      Halt(0);
  if RunPreviewWindowMode then
      Halt(0);
  Application.Initialize;
  Application.Title := 'Z.ImLang Studio ' + ZImLangVersion;
  F := CreateStudioForm(Application);
  F.Caption := 'Z.ImLang Studio ' + ZImLangVersion + '  ·  图片生成语言工作台';
  F.Show;
  Application.Run;
end.