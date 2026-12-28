; Z.ImLang Workbench installer (Inno Setup 6)
; Build through build-installer.ps1, or call ISCC directly with:
;   ISCC.exe /DAppVersion=1.11.0 /DStageDir=<staged files> /DOutputDir=<out> /DAppIcon=<imlang.ico> imlang.iss
; The staged tree includes agenthub\ (Z-AgentHub runtime), tools\zfontstudio-cli.exe and tools\python\ (bundled Python).

#ifndef AppVersion
  #define AppVersion "1.11.0"
#endif
#ifndef StageDir
  #define StageDir "stage"
#endif
#ifndef OutputDir
  #define OutputDir "..\release"
#endif
#ifndef AppIcon
  #define AppIcon "..\assets\imlang.ico"
#endif
#ifndef AppName
  #define AppName "Z.ImLang Workbench"
#endif
#ifndef AppExe
  #define AppExe "Z.ImLang.Workbench.exe"
#endif

[Setup]
AppId={{8E0B3A2C-9F1D-4C77-A7F4-2D8B6C5E1143}
AppName={#AppName}
AppVersion={#AppVersion}
AppVerName={#AppName} {#AppVersion}
AppPublisher=Z.Studio
AppPublisherURL=https://zpascal.net/project.html?id=Z-ImLang
AppSupportURL=https://gitee.com/passbyyou888/Z-ImLang
AppUpdatesURL=https://gitee.com/passbyyou888/Z-ImLang/releases
DefaultDirName={autopf}\Z.ImLang Workbench
DefaultGroupName=Z.ImLang Workbench
DisableProgramGroupPage=yes
DisableDirPage=no
LicenseFile={#StageDir}\LICENSE
InfoBeforeFile={#StageDir}\README.md
OutputDir={#OutputDir}
OutputBaseFilename=Z.ImLang-Workbench-Setup-{#AppVersion}
SetupIconFile={#AppIcon}
UninstallDisplayIcon={app}\{#AppExe}
UninstallDisplayName={#AppName}
Compression=lzma2/ultra64
SolidCompression=yes
WizardStyle=modern
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
VersionInfoVersion={#AppVersion}
VersionInfoProductName={#AppName}
VersionInfoCompany=Z.Studio
VersionInfoDescription=Z.ImLang image generation language workbench with embedded native MCP server and bundled Z-AgentHub
MinVersion=10.0

[Languages]
; Uses Inno Setup's built-in English messages; task and shortcut descriptions stay localized in Chinese.

[Tasks]
Name: "desktopicon"; Description: "创建 Z.ImLang Workbench 桌面快捷方式"; GroupDescription: "附加任务:"; Flags: unchecked
Name: "aiicon"; Description: "创建 Z-AgentHub 图片助手桌面快捷方式"; GroupDescription: "附加任务:"; Flags: unchecked

[Files]
Source: "{#StageDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\Z.ImLang Workbench"; Filename: "{app}\{#AppExe}"; WorkingDir: "{app}"; IconFilename: "{app}\imlang.ico"
Name: "{group}\Z-AgentHub 图片助手"; Filename: "{app}\agenthub\bin\ZAgentHub.Desktop.exe"; WorkingDir: "{app}\agenthub"; IconFilename: "{app}\agenthub\bin\ZAgentHub.Desktop.exe"
Name: "{group}\imlang 命令行工具"; Filename: "{app}\imlang-cli.exe"; WorkingDir: "{app}\examples"; IconFilename: "{app}\imlang.ico"
Name: "{group}\Z-AgentHub 图片生成流程说明"; Filename: "{app}\docs\Z_AGENTHUB_INTEGRATION.md"
Name: "{group}\MCP 接口文档 MCP_API.md"; Filename: "{app}\docs\MCP_API.md"
Name: "{group}\语言参考 LANGUAGE_REFERENCE.md"; Filename: "{app}\docs\LANGUAGE_REFERENCE.md"
Name: "{group}\示例脚本目录"; Filename: "{app}\examples"
Name: "{group}\卸载 Z.ImLang Workbench"; Filename: "{uninstallexe}"
Name: "{userdesktop}\Z.ImLang Workbench"; Filename: "{app}\{#AppExe}"; WorkingDir: "{app}"; IconFilename: "{app}\imlang.ico"; Tasks: desktopicon
Name: "{userdesktop}\Z-AgentHub 图片助手"; Filename: "{app}\agenthub\bin\ZAgentHub.Desktop.exe"; WorkingDir: "{app}\agenthub"; IconFilename: "{app}\agenthub\bin\ZAgentHub.Desktop.exe"; Tasks: aiicon

[Run]
Filename: "{app}\{#AppExe}"; Description: "启动 Z.ImLang Workbench"; Flags: nowait postinstall skipifsilent
Filename: "{app}\agenthub\bin\ZAgentHub.Desktop.exe"; WorkingDir: "{app}\agenthub"; Description: "立即打开 Z-AgentHub 图片助手（首次使用请在设置中配置模型后端）"; Flags: nowait postinstall skipifsilent unchecked

[UninstallDelete]
Type: filesandordirs; Name: "{app}\examples"
Type: filesandordirs; Name: "{app}\docs"

[Code]
procedure CurStepChanged(CurStep: TSetupStep);
var
  ConfigPath, TemplatePath, WorkspacePath, McpPath, Content, EscapedMcp, EscapedWs: string;
  Raw: AnsiString;
begin
  if CurStep <> ssPostInstall then
    Exit;
  // The MCP output workspace lives under agenthub\workspace; make sure it
  // exists even when the installer did not copy the placeholder file.
  ForceDirectories(ExpandConstant('{app}\agenthub\workspace\outputs'));

  // Generate agenthub\z_agenthub.json on first install. Existing user configs
  // (model provider, API keys, extra MCP servers) are preserved on upgrade.
  ConfigPath := ExpandConstant('{app}\agenthub\z_agenthub.json');
  if FileExists(ConfigPath) then
    Exit;
  TemplatePath := ExpandConstant('{app}\agenthub\z_agenthub.template.json');
  if not FileExists(TemplatePath) then
    Exit;

  McpPath := ExpandConstant('{app}\imlang-mcp.exe');
  WorkspacePath := ExpandConstant('{app}\agenthub\workspace');
  EscapedMcp := McpPath;
  StringChangeEx(EscapedMcp, '\', '\\', False);
  StringChangeEx(EscapedMcp, '"', '\"', False);
  EscapedWs := WorkspacePath;
  StringChangeEx(EscapedWs, '\', '\\', False);
  StringChangeEx(EscapedWs, '"', '\"', False);

  if LoadStringFromFile(TemplatePath, Raw) then
  begin
    Content := Raw;
    StringChangeEx(Content, '__IMLANG_MCP__', EscapedMcp, False);
    StringChangeEx(Content, '__IMLANG_WORKSPACE__', EscapedWs, False);
    Raw := Content;
    SaveStringToFile(ConfigPath, Raw, False);
  end;
end;