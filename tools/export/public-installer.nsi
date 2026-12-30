Unicode true
!include "MUI2.nsh"
!include "x64.nsh"
!include "FileFunc.nsh"
!include "LogicLib.nsh"
!include "WordFunc.nsh"
!insertmacro VersionCompare
!ifndef VERSION
!error "Specify VERSION"
!endif
!ifndef PAYLOAD
!error "Specify PAYLOAD"
!endif
!ifndef OUTPUT
!error "Specify OUTPUT"
!endif
Name "The Human Simulator Public ${VERSION}"
OutFile "${OUTPUT}"
InstallDir "$LOCALAPPDATA\Programs\Human Simulator Public"
InstallDirRegKey HKCU "Software\HumanSimulatorPublicInstaller" "InstallDir"
RequestExecutionLevel user
SetCompressor zlib
; ZIP is already compressed: store it directly, with no size/quality loss.
SetCompress off
!ifndef MANIFEST_SHA
!error "Specify MANIFEST_SHA"
!endif
VIProductVersion "${VERSION}.0"
VIAddVersionKey "ProductName" "The Human Simulator"
VIAddVersionKey "FileDescription" "The Human Simulator Setup"
VIAddVersionKey "FileVersion" "${VERSION}"
VIAddVersionKey "ProductVersion" "${VERSION}"
VIAddVersionKey "LegalCopyright" "David & Otto"
!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "English"

Function .onInit
  ${IfNot} ${RunningX64}
    MessageBox MB_ICONSTOP "This game requires 64-bit Windows."
    Abort
  ${EndIf}
  SetShellVarContext current
  ReadRegStr $0 HKCU "Software\HumanSimulatorPublicInstaller" "Version"
  ${If} $0 != ""
    ${VersionCompare} "${VERSION}" "$0" $1
    ${If} $1 == "2"
      MessageBox MB_OK|MB_ICONEXCLAMATION "A newer version is installed. Use Previous Version in the Start menu if available."
      Abort
    ${EndIf}
  ${EndIf}
FunctionEnd

Section "The Human Simulator"
  SetShellVarContext current
  ReadRegStr $0 HKCU "Software\HumanSimulatorPublicInstaller" "Version"
  ; The version registry key is absent on first installation. Its expected error
  ; must not propagate to extraction or masquerade as an actual write failure.
  ClearErrors
  ; The NSIS raw datablock is limited to signed 32-bit size. Embed the
  ; independently verified compressed ZIP intact, with the manifest inside.
  InitPluginsDir
  SetOutPath "$PLUGINSDIR"
  File /oname=payload.zip "${PAYLOAD}"
  IfErrors install_error
  CreateDirectory "$INSTDIR\versions"
  IfErrors install_error
  StrCpy $3 "$INSTDIR\versions\${VERSION}"
  IfFileExists "$3\manifest.json" verify_payload
  IfFileExists "$3\*.*" install_error
  ; A unique same-volume staging directory avoids changing any existing version.
  GetTempFileName $3 "$INSTDIR\versions"
  IfErrors install_error
  Delete "$3"
  CreateDirectory "$3"
  IfErrors install_error
  System::Call 'Kernel32::SetEnvironmentVariableW(w "HS_PAYLOAD_ZIP", w "$PLUGINSDIR\payload.zip") i.r2'
  StrCmp $2 1 0 install_error
  System::Call 'Kernel32::SetEnvironmentVariableW(w "HS_STAGE_DIR", w "$3") i.r2'
  StrCmp $2 1 0 install_error
  ExecWait `"$SYSDIR\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -NonInteractive -Command "$$ErrorActionPreference='Stop'; Add-Type -AssemblyName System.IO.Compression.FileSystem; [IO.Compression.ZipFile]::ExtractToDirectory($$env:HS_PAYLOAD_ZIP,$$env:HS_STAGE_DIR)"` $2
  IfErrors install_error
  StrCmp $2 0 0 install_error
verify_payload:
  System::Call 'Kernel32::SetEnvironmentVariableW(w "HS_STAGE_DIR", w "$3") i.r2'
  StrCmp $2 1 0 install_error
  ExecWait `"$SYSDIR\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -NonInteractive -Command "$$ErrorActionPreference='Stop'; $$d=$$env:HS_STAGE_DIR; $$m=Join-Path $$d 'manifest.json'; if((Get-FileHash -Algorithm SHA256 -LiteralPath $$m).Hash -ne '${MANIFEST_SHA}'){exit 1}; $$j=Get-Content -Raw -LiteralPath $$m|ConvertFrom-Json; foreach($$p in $$j.files.PSObject.Properties){if((Get-FileHash -Algorithm SHA256 -LiteralPath (Join-Path $$d $$p.Name)).Hash -ne $$p.Value){exit 1}}"` $2
  IfErrors install_error
  StrCmp $2 0 0 install_error
  StrCmp $3 "$INSTDIR\versions\${VERSION}" payload_ready
  Rename "$3" "$INSTDIR\versions\${VERSION}"
  IfErrors install_error
payload_ready:
  ClearErrors
  SetOutPath "$INSTDIR"
  IfErrors install_error
  ClearErrors
  FileOpen $1 "$INSTDIR\installed-version.txt" w
  IfErrors install_error
  FileWrite $1 "${VERSION}$\r$\n"
  FileClose $1
  CreateDirectory "$SMPROGRAMS\Human Simulator Public"
  SetOutPath "$INSTDIR\versions\${VERSION}"
  CreateShortCut "$SMPROGRAMS\Human Simulator Public\Human Simulator.lnk" "$INSTDIR\versions\${VERSION}\Human Simulator.exe"
  ${If} $0 != ""
  ${AndIf} $0 != "${VERSION}"
    IfFileExists "$INSTDIR\versions\$0\Human Simulator.exe" 0 no_previous
    CreateShortCut "$SMPROGRAMS\Human Simulator Public\Previous Version.lnk" "$INSTDIR\versions\$0\Human Simulator.exe"
  ${EndIf}
no_previous:
  ${If} $0 == ""
    IfFileExists "$INSTDIR\Human Simulator.exe" 0 no_legacy
    CreateShortCut "$SMPROGRAMS\Human Simulator Public\Previous Version.lnk" "$INSTDIR\Human Simulator.exe"
  ${EndIf}
no_legacy:
  SetOutPath "$INSTDIR"
  WriteUninstaller "$INSTDIR\Uninstall.exe"
  CreateShortCut "$SMPROGRAMS\Human Simulator Public\Uninstall.lnk" "$INSTDIR\Uninstall.exe"
  WriteRegStr HKCU "Software\HumanSimulatorPublicInstaller" "InstallDir" "$INSTDIR"
  WriteRegStr HKCU "Software\HumanSimulatorPublicInstaller" "Version" "${VERSION}"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\HumanSimulatorPublic" "DisplayName" "The Human Simulator"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\HumanSimulatorPublic" "DisplayVersion" "${VERSION}"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\HumanSimulatorPublic" "Publisher" "David and Otto"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\HumanSimulatorPublic" "UninstallString" '"$INSTDIR\Uninstall.exe"'
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\HumanSimulatorPublic" "InstallLocation" "$INSTDIR"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\HumanSimulatorPublic" "DisplayIcon" "$INSTDIR\versions\${VERSION}\Human Simulator.exe"
  WriteRegDWORD HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\HumanSimulatorPublic" "NoModify" 1
  WriteRegDWORD HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\HumanSimulatorPublic" "NoRepair" 1
  Goto install_done
install_error:
  MessageBox MB_OK|MB_ICONSTOP "Setup could not finish. The previous game version was not removed."
  Abort
install_done:
SectionEnd

Section "Uninstall"
  SetShellVarContext current
  Delete "$SMPROGRAMS\Human Simulator Public\Human Simulator.lnk"
  Delete "$SMPROGRAMS\Human Simulator Public\Previous Version.lnk"
  Delete "$SMPROGRAMS\Human Simulator Public\Uninstall.lnk"
  RMDir "$SMPROGRAMS\Human Simulator Public"
  DeleteRegKey HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\HumanSimulatorPublic"
  DeleteRegKey HKCU "Software\HumanSimulatorPublicInstaller"
  RMDir /r "$INSTDIR\versions"
  Delete "$INSTDIR\Human Simulator.exe"
  Delete "$INSTDIR\Human Simulator.pck"
  Delete "$INSTDIR\Read me first.txt"
  Delete "$INSTDIR\Who made what.txt"
  RMDir /r "$INSTDIR\licenses"
  Delete "$INSTDIR\installed-version.txt"
  Delete "$INSTDIR\Uninstall.exe"
  RMDir "$INSTDIR"
  ; Godot user data, saves, settings and separately staged updates are untouched.
SectionEnd
