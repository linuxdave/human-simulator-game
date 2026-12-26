; Public installer: entirely offline and per-user, no private updater, feed, keys or account data.
Unicode true
Name "The Human Simulator"
OutFile "Human-Simulator-Setup-0.20.0.exe"
InstallDir "$LOCALAPPDATA\Programs\Human Simulator Public"
InstallDirRegKey HKCU "Software\HumanSimulatorPublicInstaller" "InstallDir"
RequestExecutionLevel user
SetCompressor /SOLID lzma
VIProductVersion "0.20.0.0"
VIAddVersionKey "ProductName" "The Human Simulator"
VIAddVersionKey "FileDescription" "Human Simulator Windows x64 Setup"
VIAddVersionKey "FileVersion" "0.20.0"
VIAddVersionKey "ProductVersion" "0.20.0"

!include "MUI2.nsh"
!include "x64.nsh"
!define MUI_ABORTWARNING
!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_DIRECTORY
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
FunctionEnd

Section "Install game" SEC_MAIN
  SetShellVarContext current
  SetOutPath "$INSTDIR"
  File /r "payload/*"
  WriteUninstaller "$INSTDIR\Uninstall.exe"
  CreateDirectory "$SMPROGRAMS\Human Simulator Public"
  CreateShortCut "$SMPROGRAMS\Human Simulator Public\Human Simulator.lnk" "$INSTDIR\Human Simulator.exe"
  CreateShortCut "$SMPROGRAMS\Human Simulator Public\Uninstall.lnk" "$INSTDIR\Uninstall.exe"
  WriteRegStr HKCU "Software\HumanSimulatorPublicInstaller" "InstallDir" "$INSTDIR"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\HumanSimulatorPublic" "DisplayName" "The Human Simulator"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\HumanSimulatorPublic" "DisplayVersion" "0.20.0"
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\HumanSimulatorPublic" "UninstallString" '$\"$INSTDIR\Uninstall.exe$\"'
  WriteRegStr HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\HumanSimulatorPublic" "InstallLocation" "$INSTDIR"
  WriteRegDWORD HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\HumanSimulatorPublic" "NoModify" 1
  WriteRegDWORD HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\HumanSimulatorPublic" "NoRepair" 1
SectionEnd

Section "Uninstall"
  SetShellVarContext current
  Delete "$SMPROGRAMS\Human Simulator Public\Human Simulator.lnk"
  Delete "$SMPROGRAMS\Human Simulator Public\Uninstall.lnk"
  RMDir "$SMPROGRAMS\Human Simulator Public"
  Delete "$INSTDIR\Human Simulator.exe"
  Delete "$INSTDIR\Human Simulator.pck"
  Delete "$INSTDIR\Read me first.txt"
  Delete "$INSTDIR\Who made what.txt"
  RMDir /r "$INSTDIR\licenses"
  Delete "$INSTDIR\Uninstall.exe"
  RMDir "$INSTDIR"
  DeleteRegKey HKCU "Software\Microsoft\Windows\CurrentVersion\Uninstall\HumanSimulatorPublic"
  DeleteRegKey HKCU "Software\HumanSimulatorPublicInstaller"
  ; Game save data is deliberately untouched.
SectionEnd
