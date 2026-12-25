#ifndef ReleaseVersion
  #error ReleaseVersion is required
#endif

[Setup]
AppId={{DC1F3A72-E152-4C27-906D-E6332E43AB08}
AppName=Bloodhound
AppVersion={#ReleaseVersion}
AppPublisher=Bloodhound contributors
AppPublisherURL=https://github.com/scout0773/bloodhound
AppSupportURL=https://github.com/scout0773/bloodhound/issues
DefaultDirName={localappdata}\Programs\Bloodhound
DisableDirPage=yes
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
ArchitecturesAllowed=x64os
ArchitecturesInstallIn64BitMode=x64os
ChangesEnvironment=yes
UninstallDisplayIcon={app}\hound.exe
OutputDir=..\..\build\release
OutputBaseFilename=Bloodhound-{#ReleaseVersion}-Windows-x64-Setup
Compression=lzma2
WizardStyle=modern

[Tasks]
Name: addtopath; Description: "Make hound available in new terminals"
Name: desktopicon; Description: "Create a desktop shortcut"

[Files]
Source: "..\..\build\hound.exe"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{userprograms}\Bloodhound"; Filename: "{app}\hound.exe"; WorkingDir: "{userdocs}"
Name: "{userdesktop}\Bloodhound"; Filename: "{app}\hound.exe"; WorkingDir: "{userdocs}"; Tasks: desktopicon

[Run]
Filename: "{app}\hound.exe"; WorkingDir: "{userdocs}"; Description: "Open Bloodhound"; Flags: postinstall nowait skipifsilent

[Code]
const
  EnvironmentKey = 'Environment';
  StateKey = 'Software\Bloodhound\Installer';
  OwnedPathValue = 'OwnedPath';

procedure WarnPathChange(Message: String);
begin
  Log(Message);
  if not WizardSilent then MsgBox(Message, mbInformation, MB_OK);
end;

function ComparablePath(Value: String): String;
begin
  Value := Trim(Value);
  if (Length(Value) >= 2) and (Value[1] = '"') and (Value[Length(Value)] = '"') then
    Value := Copy(Value, 2, Length(Value) - 2);
  StringChangeEx(Value, '/', '\', True);
  while (Length(Value) > 3) and (Value[Length(Value)] = '\') do
    Delete(Value, Length(Value), 1);
  Result := Value;
end;

function FindPathEntry(Value, Folder: String; var StartAt, EndAt: Integer): Boolean;
var
  Index: Integer;
begin
  Result := False;
  StartAt := 1;
  for Index := 1 to Length(Value) + 1 do
  begin
    if (Index > Length(Value)) or (Value[Index] = ';') then
    begin
      if CompareText(ComparablePath(Copy(Value, StartAt, Index - StartAt)), ComparablePath(Folder)) = 0 then
      begin
        EndAt := Index;
        Result := True;
        Exit;
      end;
      StartAt := Index + 1;
    end;
  end;
end;

procedure RemoveOwnedPath;
var
  Value, Owned: String;
  StartAt, EndAt: Integer;
begin
  if not RegQueryStringValue(HKEY_CURRENT_USER, StateKey, OwnedPathValue, Owned) then Exit;
  if RegQueryStringValue(HKEY_CURRENT_USER, EnvironmentKey, 'Path', Value) and
    FindPathEntry(Value, Owned, StartAt, EndAt) then
  begin
    if EndAt <= Length(Value) then EndAt := EndAt + 1
    else if StartAt > 1 then StartAt := StartAt - 1;
    Delete(Value, StartAt, EndAt - StartAt);
    if not RegWriteExpandStringValue(HKEY_CURRENT_USER, EnvironmentKey, 'Path', Value) then
    begin
      Log('Could not remove the Bloodhound entry from user PATH.');
      Exit;
    end;
  end;
  RegDeleteValue(HKEY_CURRENT_USER, StateKey, OwnedPathValue);
  RegDeleteKeyIfEmpty(HKEY_CURRENT_USER, StateKey);
  RegDeleteKeyIfEmpty(HKEY_CURRENT_USER, 'Software\Bloodhound');
end;

procedure CurStepChanged(Step: TSetupStep);
var
  Value, Folder, Owned: String;
  StartAt, EndAt: Integer;
begin
  if Step <> ssPostInstall then Exit;
  if not WizardIsTaskSelected('addtopath') then
  begin
    RemoveOwnedPath;
    Exit;
  end;
  Folder := ExpandConstant('{app}');
  if RegQueryStringValue(HKEY_CURRENT_USER, StateKey, OwnedPathValue, Owned) and
    (CompareText(Owned, Folder) <> 0) then RemoveOwnedPath;
  Value := '';
  RegQueryStringValue(HKEY_CURRENT_USER, EnvironmentKey, 'Path', Value);
  if FindPathEntry(Value, Folder, StartAt, EndAt) then Exit;
  if (Value <> '') and (Value[Length(Value)] <> ';') then Value := Value + ';';
  if not RegWriteStringValue(HKEY_CURRENT_USER, StateKey, OwnedPathValue, Folder) then
  begin
    WarnPathChange('Could not record PATH ownership. Use the Bloodhound shortcut to start the app.');
    Exit;
  end;
  if not RegWriteExpandStringValue(HKEY_CURRENT_USER, EnvironmentKey, 'Path', Value + Folder) then
  begin
    RegDeleteValue(HKEY_CURRENT_USER, StateKey, OwnedPathValue);
    WarnPathChange('Could not add hound to your user PATH. Use the Bloodhound shortcut to start the app.');
  end;
end;

procedure CurUninstallStepChanged(Step: TUninstallStep);
begin
  if Step = usPostUninstall then RemoveOwnedPath;
end;
