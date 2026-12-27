unit _343_ImLangWorkbenchForm;

{
  Z.ImLang Studio 2.0 - host form.

  The .lfm declares only the form and the TDrawEngine_OpenGL surface.  Every
  visible control is painted and handled by TImLangStudioView (procedural UI,
  see docs/UI_DESIGN.md).  This form wires global shortcuts, applies
  --ui-state=... for screenshot batches, creates the view in BuildScene, and
  owns the embedded native MCP HTTP server (enabled by default, click the MCP
  status pill to toggle).
}

{$IFDEF FPC}{$MODE DELPHI}{$ENDIF}{$H+}

interface

uses
  Interfaces, Forms, Classes, SysUtils,
  Z.DrawEngine.UI.Core, Z.DrawEngine.UI.Types,
  ZUIDemo.Host, Z.ImLang, Z.ImLang.MCP, ImLangStudioView;

type
  TImLangWorkbenchForm = class(TZUIDemoForm)
  private
    FStudio: TImLangStudioView;
    FMcpCore: TImMCPCore;
    FMcpHttp: TImMCPHttpServer;
    FMcpAutoStart: Boolean;
    FMcpPort: Integer;
    FMcpToken, FMcpUrl, FMcpLastErr: string;
    procedure ApplyCliState;
    procedure OpenCliProject;
    procedure InitMcpOptions;
    function StartMcpServer: Boolean;
    procedure StopMcpServer;
    procedure HandleMcpToggle(Sender: TObject);
  protected
    procedure BuildScene; override;
    procedure ExtraKey(Key: Word; Shift: TShiftState; var Handled: Boolean); override;
  public
    destructor Destroy; override;
  end;

function CreateStudioForm(AOwner: TComponent): TForm;

implementation

{$R *.lfm}

destructor TImLangWorkbenchForm.Destroy;
begin
  StopMcpServer;
  FreeAndNil(FMcpCore);
  inherited Destroy;
end;

procedure TImLangWorkbenchForm.InitMcpOptions;
var
  I: Integer;
  P, V: string;
  N: Integer;
begin
  FMcpAutoStart := True;
  FMcpPort := 19892;
  FMcpToken := '';
  FMcpUrl := '';
  FMcpLastErr := '';
  for I := 1 to ParamCount do
    begin
      P := ParamStr(I);
      if P = '--no-mcp' then
          FMcpAutoStart := False
      else if Copy(P, 1, 11) = '--mcp-port=' then
        begin
          N := StrToIntDef(Copy(P, 12, MaxInt), 0);
          if (N >= 1) and (N <= 65535) then FMcpPort := N;
        end
      else if (P = '--mcp-port') and (I < ParamCount) then
        begin
          N := StrToIntDef(ParamStr(I + 1), 0);
          if (N >= 1) and (N <= 65535) then FMcpPort := N;
        end
      else if Copy(P, 1, 12) = '--mcp-token=' then
          FMcpToken := Copy(P, 13, MaxInt)
      else if (P = '--mcp-token') and (I < ParamCount) then
          FMcpToken := ParamStr(I + 1);
    end;
  if FStudio <> nil then
      FStudio.McpToggle := HandleMcpToggle;
end;

function TImLangWorkbenchForm.StartMcpServer: Boolean;
var
  Attempt, Port: Integer;
  Srv: TImMCPHttpServer;
  Addr, Err: string;
begin
  Result := False;
  FMcpLastErr := '';
  if FMcpHttp <> nil then
    begin
      Result := True;
      Exit;
    end;
  if FMcpCore = nil then
      FMcpCore := TImMCPCore.Create(C_IMLANG_MCP_SERVER_DEFAULT, GetCurrentDir);
  Err := '';
  for Attempt := 0 to 20 do
    begin
      Port := FMcpPort + Attempt;
      if Port > 65535 then
          Break;
      Addr := '127.0.0.1:' + IntToStr(Port);
      Srv := TImMCPHttpServer.Create(FMcpCore, Addr, C_IMLANG_MCP_HTTP_PATH, FMcpToken);
      if Srv.Start then
        begin
          FMcpHttp := Srv;
          FMcpPort := Srv.Port;
          FMcpUrl := 'http://' + Srv.BindHost + ':' + IntToStr(Srv.Port) + Srv.Path;
          FMcpLastErr := '';
          if FStudio <> nil then
              FStudio.SetMcpStatus(True, FMcpUrl, '');
          Result := True;
          Exit;
        end;
      Err := Srv.LastError;
      Srv.Free;
    end;
  FMcpLastErr := Err;
  if FStudio <> nil then
      FStudio.SetMcpStatus(False, '', Err);
end;

procedure TImLangWorkbenchForm.StopMcpServer;
begin
  if FMcpHttp <> nil then
    begin
      FMcpHttp.Stop;
      FreeAndNil(FMcpHttp);
    end;
  FMcpUrl := '';
end;

procedure TImLangWorkbenchForm.HandleMcpToggle(Sender: TObject);
begin
  if FStudio = nil then
      Exit;
  if FMcpHttp <> nil then
    begin
      StopMcpServer;
      FStudio.SetMcpStatus(False, '', '');
      FStudio.ShowToast('内置 MCP 服务已关闭',
        'HTTP 端口已释放；点击状态栏 MCP 按钮可重新开启。', 0);
      Exit;
    end;
  if StartMcpServer then
      FStudio.ShowToast('内置 MCP 服务已开启',
        '地址 ' + FMcpUrl + ' · 支持 initialize / tools/list / tools/call', 1)
  else
      FStudio.ShowToast('内置 MCP 服务启动失败', FMcpLastErr, 2);
end;

procedure TImLangWorkbenchForm.BuildScene;
begin
  FStudio := TImLangStudioView.Create;
  FStudio.OwnerForm := Self;
  FStudio.Bounds := Scene.Root.ClientRect;
  FStudio.Anchors := [akLeft, akTop, akRight, akBottom];
  FStudio.Visible := True;
  FStudio.Enabled := True;
  FStudio.Focusable := True;
  FStudio.TabStop := True;
  FStudio.HitTestable := True;
  FStudio.ShowFocusRing := False;
  Scene.Root.Add(FStudio);
  FStudio.Focus;
  OpenCliProject;
  ApplyCliState;
  InitMcpOptions;
  if FMcpAutoStart then
      StartMcpServer
  else
      FStudio.SetMcpStatus(False, '', '');
end;

procedure TImLangWorkbenchForm.OpenCliProject;
var
  I: Integer;
  P: string;
begin
  if FStudio = nil then
      Exit;
  for I := 1 to ParamCount do
    begin
      P := ParamStr(I);
      if (P = '--open') and (I < ParamCount) then
          FStudio.OpenProject(ParamStr(I + 1))
      else if Copy(P, 1, 7) = '--open=' then
          FStudio.OpenProject(Copy(P, 8, MaxInt));
    end;
end;

procedure TImLangWorkbenchForm.ApplyCliState;
var
  I: Integer;
  P, V: string;
begin
  if FStudio = nil then
      Exit;
  for I := 1 to ParamCount do
    begin
      P := ParamStr(I);
      if Copy(P, 1, 11) = '--ui-state=' then
      begin
        V := Copy(P, 12, MaxInt);
        FStudio.ApplyUiState(V);
      end
      else if (P = '--ui-state') and (I < ParamCount) then
          FStudio.ApplyUiState(ParamStr(I + 1));
    end;
end;

procedure TImLangWorkbenchForm.ExtraKey(Key: Word; Shift: TShiftState;
  var Handled: Boolean);
begin
  Handled := False;
  if FStudio = nil then
      Exit;

  { F1 help, F5 render }
  if Key = 112 then
  begin
    FStudio.OpenHelp;
    Handled := True;
    Exit;
  end;
  if Key = 116 then
  begin
    FStudio.RenderNow(True);
    Handled := True;
    Exit;
  end;
  if Key = 27 then
  begin
    if FStudio.HandleEscape then
        Handled := True;
    Exit;
  end;
  if (ssCtrl in Shift) and (not (ssAlt in Shift)) then
  begin
    if (Key = Ord('S')) or (Key = 83) then
    begin
      FStudio.DoSaveFile(ssShift in Shift);
      Handled := True;
    end
    else if (Key = Ord('O')) or (Key = 79) then
    begin
      FStudio.DoOpenFile;
      Handled := True;
    end
    else if (Key = Ord('E')) or (Key = 69) then
    begin
      if ssShift in Shift then
          FStudio.DoExportAllFormats
      else
          FStudio.DoExportCurrent;
      Handled := True;
    end
    else if (Key = Ord('R')) or (Key = 82) then
    begin
      FStudio.ToggleRulers;
      Handled := True;
    end
    else if (Key = Ord('G')) or (Key = 71) then
    begin
      FStudio.ToggleGrid;
      Handled := True;
    end
    else if (Key = Ord('0')) or (Key = 48) then
    begin
      FStudio.FitPreview;
      Handled := True;
    end
    else if (Key = Ord('=')) or (Key = Ord('+')) or (Key = 187) or (Key = 61) then
    begin
      FStudio.ZoomStep(1);
      Handled := True;
    end
    else if (Key = Ord('-')) or (Key = Ord('_')) or (Key = 189) or (Key = 109) then
    begin
      FStudio.ZoomStep(-1);
      Handled := True;
    end
    else if Key = 13 then
    begin
      FStudio.RenderNow(True);
      Handled := True;
    end;
  end;
end;

function CreateStudioForm(AOwner: TComponent): TForm;
begin
  Result := TImLangWorkbenchForm.Create(AOwner);
end;

end.
