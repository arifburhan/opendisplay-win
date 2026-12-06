; Inno Setup script for OpenDisplay for Windows. Built by
; scripts\build-installer.ps1, which fills the staging folder (Stage) and
; passes AppVersion / VersionInfo. Compile by hand with:
;   ISCC.exe /DStage=<stage dir> /DAppVersion=0.2.6-android.1 /DVersionInfo=0.2.6.1 OpenDisplay.iss

#ifndef Stage
  #error Pass /DStage=<folder with OpenDisplay.exe, opendisplay-win.exe, driver\, adb\>
#endif
#ifndef AppVersion
  #define AppVersion "0.0.0"
#endif
#ifndef VersionInfo
  #define VersionInfo "0.0.0.0"
#endif
#ifndef OutputDir
  #define OutputDir "..\..\dist"
#endif

#define AppName "OpenDisplay for Windows"
#define RegKey "Software\OpenDisplay for Windows"
#define FwTray "OpenDisplay (tray app)"
#define FwCli "OpenDisplay (opendisplay-win)"

[Setup]
; Never change AppId: upgrades and uninstall find earlier installs by it.
AppId={{4A9EBEFF-D9B8-43F9-AE7A-521BFF8732EB}
AppName={#AppName}
AppVersion={#AppVersion}
AppVerName={#AppName} {#AppVersion}
AppPublisher=TARHAN AI WORKS
AppCopyright=Copyright (C) 2026 Arif Burhan TARHAN, TARHAN AI WORKS. Based on opendisplay-win and OpenDisplay (GPL-3.0).
VersionInfoVersion={#VersionInfo}
VersionInfoCompany=TARHAN AI WORKS
VersionInfoCopyright=Copyright (C) 2026 Arif Burhan TARHAN, TARHAN AI WORKS
VersionInfoDescription={#AppName} Setup
VersionInfoProductName={#AppName}
DefaultDirName={autopf}\OpenDisplay
DefaultGroupName=OpenDisplay
DisableProgramGroupPage=yes
OutputDir={#OutputDir}
OutputBaseFilename=OpenDisplay-Setup-{#AppVersion}
SetupIconFile=..\..\assets\opendisplay.ico
UninstallDisplayIcon={app}\OpenDisplay.exe
UninstallDisplayName={#AppName}
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
; The virtual display driver needs Windows 10 1903 or later.
MinVersion=10.0.18362
; Driver install, Program Files and firewall rules need administrator rights.
PrivilegesRequired=admin
; The tray app and the CLI hold this mutex: Setup asks to quit them first.
AppMutex=Local\OpenDisplaySender
CloseApplications=yes
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern

[Languages]
Name: "en"; MessagesFile: "compiler:Default.isl"
Name: "tr"; MessagesFile: "compiler:Languages\Turkish.isl"

[CustomMessages]
en.DesktopIcon=Create a &desktop shortcut
tr.DesktopIcon=&Masaüstü kısayolu oluştur
en.StartApp=Start OpenDisplay now
tr.StartApp=OpenDisplay'i şimdi başlat
en.DriverStatus=Installing the virtual screen driver...
tr.DriverStatus=Sanal ekran sürücüsü kuruluyor...
en.DriverFailed=The virtual screen driver could not be installed (code %1). OpenDisplay will mirror your main screen until it is installed; you can retry later from its tray menu ("Install virtual display driver...").
tr.DriverFailed=Sanal ekran sürücüsü kurulamadı (kod %1). Sürücü kurulana kadar OpenDisplay ana ekranınızı yansıtır; daha sonra tepsi menüsünden ("Install virtual display driver...") yeniden deneyebilirsiniz.
en.ReadmeLink=OpenDisplay - Read me
tr.ReadmeLink=OpenDisplay - Beni oku

[Tasks]
Name: "desktopicon"; Description: "{cm:DesktopIcon}"; Flags: unchecked

[Files]
Source: "{#Stage}\OpenDisplay.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#Stage}\opendisplay-win.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#Stage}\README.txt"; DestDir: "{app}"; Flags: ignoreversion isreadme
Source: "{#Stage}\LICENSE.txt"; DestDir: "{app}"; Flags: ignoreversion
; The tray's "Install virtual display driver..." reads driver\ next to the exe.
Source: "{#Stage}\driver\*"; DestDir: "{app}\driver"; Flags: ignoreversion
; adb for Android devices on USB (used when no other adb is installed).
Source: "{#Stage}\adb\*"; DestDir: "{app}\adb"; Flags: ignoreversion

[Icons]
Name: "{autoprograms}\OpenDisplay"; Filename: "{app}\OpenDisplay.exe"
Name: "{autoprograms}\{cm:ReadmeLink}"; Filename: "{app}\README.txt"
Name: "{autodesktop}\OpenDisplay"; Filename: "{app}\OpenDisplay.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\OpenDisplay.exe"; Description: "{cm:StartApp}"; Flags: nowait postinstall skipifsilent runasoriginaluser

[UninstallRun]
; Stop an ADB server so the bundled adb.exe can be deleted.
Filename: "{app}\adb\adb.exe"; Parameters: "kill-server"; Flags: runhidden skipifdoesntexist; RunOnceId: "AdbKill"
Filename: "{sys}\netsh.exe"; Parameters: "advfirewall firewall delete rule name=""{#FwTray}"""; Flags: runhidden; RunOnceId: "FwTray"
Filename: "{sys}\netsh.exe"; Parameters: "advfirewall firewall delete rule name=""{#FwCli}"""; Flags: runhidden; RunOnceId: "FwCli"

[UninstallDelete]
Type: dirifempty; Name: "{app}\adb"
Type: dirifempty; Name: "{app}\driver"
Type: dirifempty; Name: "{app}"

[Code]
function RunHidden(const FileName, Params: String): Integer;
var
  Code: Integer;
begin
  if not Exec(FileName, Params, '', SW_HIDE, ewWaitUntilTerminated, Code) then
    Code := -1;
  Result := Code;
end;

procedure AddFirewallRule(const Name, ExePath: String);
begin
  { Delete first so an upgrade or repair does not pile up duplicates. }
  RunHidden(ExpandConstant('{sys}\netsh.exe'),
    'advfirewall firewall delete rule name="' + Name + '"');
  { Private and domain networks only; on a public network Windows asks. }
  RunHidden(ExpandConstant('{sys}\netsh.exe'),
    'advfirewall firewall add rule name="' + Name + '" dir=in action=allow enable=yes profile=private,domain program="' + ExePath + '"');
end;

function PrepareToInstall(var NeedsRestart: Boolean): String;
var
  OldAdb: String;
begin
  { An ADB server started by the previous version keeps adb.exe locked. }
  OldAdb := ExpandConstant('{app}\adb\adb.exe');
  if FileExists(OldAdb) then
    RunHidden(OldAdb, 'kill-server');
  Result := '';
end;

procedure InstallDriver;
var
  Cli: String;
  HadDriver: Boolean;
  Code: Integer;
begin
  Cli := ExpandConstant('{app}\opendisplay-win.exe');
  HadDriver := RunHidden(Cli, 'driver-installed') = 0;
  WizardForm.StatusLabel.Caption := CustomMessage('DriverStatus');
  { Also on upgrades: it refreshes the screen sizes the driver offers. }
  Code := RunHidden(Cli, 'install-driver --no-pause');
  if Code <> 0 then
    SuppressibleMsgBox(FmtMessage(CustomMessage('DriverFailed'), [IntToStr(Code)]), mbError, MB_OK, IDOK)
  else if not HadDriver then
    { Remember that this setup added the driver, so uninstall removes it, but
      never a driver another program installed. }
    RegWriteDWordValue(HKLM64, '{#RegKey}', 'DriverInstalledBySetup', 1);
end;

procedure CurStepChanged(CurStep: TSetupStep);
begin
  if CurStep = ssPostInstall then
  begin
    AddFirewallRule('{#FwTray}', ExpandConstant('{app}\OpenDisplay.exe'));
    AddFirewallRule('{#FwCli}', ExpandConstant('{app}\opendisplay-win.exe'));
    InstallDriver;
  end;
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
var
  Flag: Cardinal;
  RunValue: String;
begin
  if CurUninstallStep = usUninstall then
  begin
    if RegQueryDWordValue(HKLM64, '{#RegKey}', 'DriverInstalledBySetup', Flag) and (Flag = 1) then
      RunHidden(ExpandConstant('{app}\opendisplay-win.exe'), 'uninstall-driver --no-pause');
    { "Start with Windows" from the tray menu: drop it when it points here. }
    if RegQueryStringValue(HKCU, 'Software\Microsoft\Windows\CurrentVersion\Run', 'OpenDisplay', RunValue) and
       (Pos(Lowercase(ExpandConstant('{app}')), Lowercase(RunValue)) > 0) then
      RegDeleteValue(HKCU, 'Software\Microsoft\Windows\CurrentVersion\Run', 'OpenDisplay');
  end;
  if CurUninstallStep = usPostUninstall then
    RegDeleteKeyIncludingSubkeys(HKLM64, '{#RegKey}');
end;
