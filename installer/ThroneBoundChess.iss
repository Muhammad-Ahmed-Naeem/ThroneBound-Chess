; ThroneBound Chess - Official Windows x64 Installer (Inno Setup 6.7+)
; Built by SkyVault Studios. Self-contained and offline; bundles Stockfish 16.1 (x86-64, GPLv3) as a separate executable.

#ifndef MyAppVersion
  #define MyAppVersion "1.0.0"
#endif

#ifndef PayloadDir
  #define PayloadDir "..\build"
#endif

#ifndef StockfishDir
  #define StockfishDir "stage\stockfish"
#endif

#define MyAppName "ThroneBound Chess"
#define MyAppPublisher "SkyVault Studios"
#define MyAppCopyright "Copyright (c) 2026 SkyVault Studios"
#define MyAppURL "https://github.com/Muhammad-Ahmed-Naeem/ThroneBound-Chess"
#define GameExeName "Thronebound Chess.exe"

[Setup]
; Permanent AppId: do NOT change across releases so upgrades replace the existing install.
AppId={{C95BF7DA-4719-47D1-BDC3-33370A06C787}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppVerName={#MyAppName} {#MyAppVersion}
AppPublisher={#MyAppPublisher}
AppPublisherURL={#MyAppURL}
AppSupportURL={#MyAppURL}/issues
AppUpdatesURL={#MyAppURL}/releases
AppCopyright={#MyAppCopyright}

; Per-user installation in LocalAppData\Programs\ThroneBound Chess (no admin required).
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=commandline
DefaultDirName={autopf}\{#MyAppName}
DefaultGroupName={#MyAppName}
UsePreviousAppDir=yes
UsePreviousTasks=yes

; Architecture: Windows x64 (also runs on Windows 11 Arm64 via x64 emulation).
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible

; Wizard pages and copy.
DisableWelcomePage=no
DisableDirPage=no
DisableProgramGroupPage=yes
DisableReadyPage=no
DisableFinishedPage=no
ShowLanguageDialog=no

; Branding and icons (palette: charcoal #161318, burgundy, ivory, antique gold #bf995b).
SetupIconFile=..\assets\branding\thronebound.ico
UninstallDisplayIcon={app}\{#GameExeName}
UninstallDisplayName={#MyAppName}
WizardStyle=modern dark hidebevels includetitlebar
WizardBackColor=#161318
WizardImageFile=assets\wizard-side-240x459.png,assets\wizard-side-328x628.png,assets\wizard-side-492x942.png
WizardSmallImageFile=assets\wizard-small-64.png,assets\wizard-small-96.png,assets\wizard-small-128.png,assets\wizard-small-192.png
WizardImageStretch=yes

; Upgrade / running-process handling via Windows Restart Manager.
CloseApplications=yes
CloseApplicationsFilter={#GameExeName},stockfish.exe
RestartApplications=no

; Offline self-contained output.
OutputDir=..\release
OutputBaseFilename=ThroneBound-Chess-Setup-{#MyAppVersion}-win-x64
Compression=lzma2/max
SolidCompression=yes

; Windows PE metadata on the installer executable.
VersionInfoVersion={#MyAppVersion}.0
VersionInfoCompany={#MyAppPublisher}
VersionInfoProductName={#MyAppName}
VersionInfoProductVersion={#MyAppVersion}
VersionInfoDescription={#MyAppName} Setup
VersionInfoCopyright={#MyAppCopyright}

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Messages]
WelcomeLabel1=Welcome to {#MyAppName}
WelcomeLabel2=This installs {#MyAppName} {#MyAppVersion} by {#MyAppPublisher} on your computer.%n%nIncludes local two-player mode and Computer mode powered by Stockfish 16.1 (separate GPLv3 executable). Setup is self-contained and offline.%n%nClick Next to continue.
FinishedHeadingLabel={#MyAppName} is ready
FinishedLabelNoIcons={#MyAppName} has been installed.
FinishedLabel={#MyAppName} has been installed. Click Finish to close Setup.

[Tasks]
Name: "desktopicon"; Description: "Create a &desktop shortcut"; GroupDescription: "Shortcuts:"; Flags: unchecked

[Files]
; Game executable (exported with embedded PCK, version info, and gold knight icon).
Source: "{#PayloadDir}\{#GameExeName}"; DestDir: "{app}"; Flags: ignoreversion

; Bundled Stockfish 16.1 (x86-64 SSE2) as an independent separate executable (GPLv3) + corresponding source.
Source: "{#StockfishDir}\stockfish.exe"; DestDir: "{app}\stockfish"; Flags: ignoreversion
Source: "{#StockfishDir}\Copying.txt"; DestDir: "{app}\stockfish"; Flags: ignoreversion
Source: "{#StockfishDir}\AUTHORS.txt"; DestDir: "{app}\stockfish"; Flags: ignoreversion
Source: "{#StockfishDir}\Top CPU Contributors.txt"; DestDir: "{app}\stockfish"; Flags: ignoreversion
Source: "{#StockfishDir}\README.md"; DestDir: "{app}\stockfish"; Flags: ignoreversion
Source: "{#StockfishDir}\src\*"; DestDir: "{app}\stockfish\src"; Flags: ignoreversion recursesubdirs createallsubdirs

; Preserve required attribution and third-party notices.
Source: "..\licenses\ASSET_SOURCES.md"; DestDir: "{app}\licenses"; Flags: ignoreversion
Source: "..\licenses\STOCKFISH_LICENSE.md"; DestDir: "{app}\licenses"; Flags: ignoreversion
Source: "{#StockfishDir}\Copying.txt"; DestDir: "{app}\licenses"; DestName: "STOCKFISH_GPLv3.txt"; Flags: ignoreversion
Source: "notices\STOCKFISH_SOURCE.txt"; DestDir: "{app}\licenses"; Flags: ignoreversion
Source: "..\assets\models\pieces\license.txt"; DestDir: "{app}\licenses"; DestName: "CHESS_SET_LICENSE.txt"; Flags: ignoreversion
Source: "notices\GODOT_LICENSE.txt"; DestDir: "{app}\licenses"; Flags: ignoreversion
Source: "notices\CINZEL_NOTICE.txt"; DestDir: "{app}\licenses"; Flags: ignoreversion

[Icons]
Name: "{autoprograms}\{#MyAppName}\{#MyAppName}"; Filename: "{app}\{#GameExeName}"; WorkingDir: "{app}"; IconFilename: "{app}\{#GameExeName}"
Name: "{autodesktop}\{#MyAppName}"; Filename: "{app}\{#GameExeName}"; WorkingDir: "{app}"; IconFilename: "{app}\{#GameExeName}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#GameExeName}"; Description: "Launch {#MyAppName}"; Flags: nowait postinstall skipifsilent

[Code]
const
  GENERIC_WRITE = $40000000;
  OPEN_EXISTING = 3;
  INVALID_HANDLE_VALUE = $FFFFFFFF;
  ERROR_SHARING_VIOLATION = 32;

function CreateFileW(
  lpFileName: String;
  dwDesiredAccess: Cardinal;
  dwShareMode: Cardinal;
  lpSecurityAttributes: LongInt;
  dwCreationDisposition: Cardinal;
  dwFlagsAndAttributes: Cardinal;
  hTemplateFile: THandle
): THandle; external 'CreateFileW@kernel32.dll stdcall';

function CloseHandle(hObject: THandle): Boolean;
  external 'CloseHandle@kernel32.dll stdcall';

function IsFileInUse(const FilePath: String): Boolean;
var
  Handle: THandle;
begin
  Result := False;
  if not FileExists(FilePath) then
    Exit;
  Handle := CreateFileW(FilePath, GENERIC_WRITE, 0, 0, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, 0);
  if Handle = INVALID_HANDLE_VALUE then
  begin
    Result := (DLLGetLastError = ERROR_SHARING_VIOLATION);
  end
  else
  begin
    CloseHandle(Handle);
  end;
end;

function IsInstalledAppRunning(): Boolean;
begin
  Result :=
    IsFileInUse(ExpandConstant('{app}\{#GameExeName}')) or
    IsFileInUse(ExpandConstant('{app}\stockfish\stockfish.exe'));
end;

function InitializeUninstall(): Boolean;
var
  Answer: Integer;
begin
  Result := True;
  while IsInstalledAppRunning() do
  begin
    if UninstallSilent() then
    begin
      Result := False;
      Exit;
    end;
    Answer := MsgBox(
      '{#MyAppName} is currently running.' + #13#10 + #13#10 +
      'Please close {#MyAppName} before uninstalling, then click Retry.' + #13#10 +
      'Player preferences and saved data will be preserved.',
      mbInformation,
      MB_RETRYCANCEL
    );
    if Answer = IDCANCEL then
    begin
      Result := False;
      Exit;
    end;
  end;
end;
