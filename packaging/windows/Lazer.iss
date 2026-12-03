; Lazer Windows 安装程序（Inno Setup 6）
;
; 由 GitHub Actions 调用：
;   ISCC.exe /DVersion=2.0.300 /DSourceDir=<...>\Release /Odist Lazer.iss
;
; 约定：
; - 输入目录必须是 flutter build windows 的 Release 输出（含 lazer_nextgen.exe）。
; - 产物输出到 /O 指定的目录，文件名固定为 Lazer-Windows-x86_64-Setup.exe，
;   版本号由发布流程统一加到文件名前面。
; - per-user 安装，不需要管理员权限。

#ifndef Version
  #define Version "0.0.0"
#endif
#ifndef SourceDir
  #define SourceDir "build\windows\x64\runner\Release"
#endif

#define AppName "Lazer"
#define AppExe "lazer_nextgen.exe"
#define AppPublisher "Lazer"

[Setup]
; AppId 是升级/卸载的标识，一旦发布不要改。
AppId={{B7E4F2A1-9C3D-4E5F-8A6B-1D2C3E4F5A6B}
AppName={#AppName}
AppVersion={#Version}
AppVerName={#AppName} {#Version}
AppPublisher={#AppPublisher}
DefaultDirName={autopf}\{#AppName}
DefaultGroupName={#AppName}
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
OutputDir=dist
OutputBaseFilename=Lazer-Windows-x86_64-Setup
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern
ArchitecturesAllowed=x64
ArchitecturesInstallIn64BitMode=x64
UninstallDisplayIcon={app}\{#AppExe}

#if FileExists("windows\runner\resources\app_icon.ico")
SetupIconFile=windows\runner\resources\app_icon.ico
#endif

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Files]
Source: "{#SourceDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\{#AppName}"; Filename: "{app}\{#AppExe}"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\{#AppExe}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#AppExe}"; Description: "{cm:LaunchProgram,{#AppName}}"; Flags: nowait postinstall skipifsilent
