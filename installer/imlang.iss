; Z.ImLang Workbench installer (Inno Setup 6)
; Build through build-installer.ps1, or call ISCC directly with:
;   ISCC.exe /DAppVersion=1.2.0 /DStageDir=<staged files> /DOutputDir=<out> /DAppIcon=<imlang.ico> imlang.iss

#ifndef AppVersion
  #define AppVersion "1.2.0"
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
AppSupportURL=https://github.com/PassByYou888/Z-ImLang
AppUpdatesURL=https://github.com/PassByYou888/Z-ImLang/releases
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
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
VersionInfoVersion={#AppVersion}
VersionInfoProductName={#AppName}
VersionInfoCompany=Z.Studio
VersionInfoDescription=Z.ImLang image generation language workbench and native MCP server
MinVersion=10.0

[Languages]
; Uses Inno Setup's built-in English messages; task and shortcut descriptions stay localized in Chinese.

[Tasks]
Name: "desktopicon"; Description: "创建桌面快捷方式"; GroupDescription: "附加任务:"; Flags: unchecked

[Files]
Source: "{#StageDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\Z.ImLang Workbench"; Filename: "{app}\{#AppExe}"; WorkingDir: "{app}"; IconFilename: "{app}\imlang.ico"
Name: "{group}\imlang 命令行工具"; Filename: "{app}\imlang-cli.exe"; WorkingDir: "{app}\examples"
Name: "{group}\MCP 接口文档 MCP_API.md"; Filename: "{app}\docs\MCP_API.md"
Name: "{group}\语言参考 LANGUAGE_REFERENCE.md"; Filename: "{app}\docs\LANGUAGE_REFERENCE.md"
Name: "{group}\Z-AgentHub 集成示例"; Filename: "{app}\integrations\z-agenthub"
Name: "{group}\示例脚本目录"; Filename: "{app}\examples"
Name: "{group}\卸载 Z.ImLang Workbench"; Filename: "{uninstallexe}"
Name: "{userdesktop}\Z.ImLang Workbench"; Filename: "{app}\{#AppExe}"; WorkingDir: "{app}"; IconFilename: "{app}\imlang.ico"; Tasks: desktopicon

[Run]
Filename: "{app}\{#AppExe}"; Description: "启动 Z.ImLang Workbench"; Flags: nowait postinstall skipifsilent

[UninstallDelete]
Type: filesandordirs; Name: "{app}\examples"
Type: filesandordirs; Name: "{app}\docs"

[Code]
function InitializeSetup(): Boolean;
begin
  Result := True;
end;