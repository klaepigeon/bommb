; MEAT PARTY Windows installer (NSIS 3). Build from the repository root after exporting
; build/MeatParty.exe ("MEAT PARTY Windows" export preset):
;   makensis party/installer/meatparty.nsi    ->  build/MeatParty-Setup.exe
Unicode true
SetCompressor /SOLID lzma
SetCompressorDictSize 64
RequestExecutionLevel admin

!define APP "MEAT PARTY"
!define EXE "MeatParty.exe"
!define VERSION "0.3.0"
!define UNINST_KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\MeatParty"
!define ROOT "..\.."

Name "${APP}"
OutFile "${ROOT}\build\MeatParty-Setup.exe"
InstallDir "$PROGRAMFILES64\${APP}"
InstallDirRegKey HKLM "Software\MeatParty" "InstallDir"
BrandingText "${APP} ${VERSION}"
VIProductVersion "${VERSION}.0"
VIAddVersionKey "ProductName" "${APP}"
VIAddVersionKey "FileDescription" "${APP} installer"
VIAddVersionKey "FileVersion" "${VERSION}"
VIAddVersionKey "LegalCopyright" "MEAT PARTY and Super Tux Party contributors (GPL-3)"

!include "MUI2.nsh"
!define MUI_ICON "${ROOT}\party\assets_mp\ui\icon.ico"
!define MUI_UNICON "${ROOT}\party\assets_mp\ui\icon.ico"
!define MUI_ABORTWARNING
!define MUI_FINISHPAGE_RUN "$INSTDIR\${EXE}"
!define MUI_FINISHPAGE_RUN_TEXT "Play ${APP} now"

!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_LICENSE "${ROOT}\party\licenses\LICENSE"
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_COMPONENTS
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "English"

Section "${APP} (required)" SecMain
	SectionIn RO
	SetOutPath "$INSTDIR"
	File "${ROOT}\build\${EXE}"
	SetOutPath "$INSTDIR\licenses"
	File /r "${ROOT}\party\licenses\*"
	SetOutPath "$INSTDIR"
	WriteUninstaller "$INSTDIR\Uninstall.exe"
	CreateDirectory "$SMPROGRAMS\${APP}"
	CreateShortcut "$SMPROGRAMS\${APP}\${APP}.lnk" "$INSTDIR\${EXE}"
	CreateShortcut "$SMPROGRAMS\${APP}\Uninstall ${APP}.lnk" "$INSTDIR\Uninstall.exe"
	WriteRegStr HKLM "Software\MeatParty" "InstallDir" "$INSTDIR"
	WriteRegStr HKLM "${UNINST_KEY}" "DisplayName" "${APP}"
	WriteRegStr HKLM "${UNINST_KEY}" "DisplayVersion" "${VERSION}"
	WriteRegStr HKLM "${UNINST_KEY}" "Publisher" "MEAT PARTY"
	WriteRegStr HKLM "${UNINST_KEY}" "DisplayIcon" "$INSTDIR\${EXE}"
	WriteRegStr HKLM "${UNINST_KEY}" "InstallLocation" "$INSTDIR"
	WriteRegStr HKLM "${UNINST_KEY}" "UninstallString" '"$INSTDIR\Uninstall.exe"'
	WriteRegDWORD HKLM "${UNINST_KEY}" "NoModify" 1
	WriteRegDWORD HKLM "${UNINST_KEY}" "NoRepair" 1
	WriteRegDWORD HKLM "${UNINST_KEY}" "EstimatedSize" 870000
SectionEnd

Section "Desktop shortcut" SecDesktop
	CreateShortcut "$DESKTOP\${APP}.lnk" "$INSTDIR\${EXE}"
SectionEnd

!insertmacro MUI_FUNCTION_DESCRIPTION_BEGIN
	!insertmacro MUI_DESCRIPTION_TEXT ${SecMain} "The game."
	!insertmacro MUI_DESCRIPTION_TEXT ${SecDesktop} "A shortcut on the desktop."
!insertmacro MUI_FUNCTION_DESCRIPTION_END

Section "Uninstall"
	Delete "$INSTDIR\${EXE}"
	Delete "$INSTDIR\Uninstall.exe"
	RMDir /r "$INSTDIR\licenses"
	RMDir "$INSTDIR"
	Delete "$SMPROGRAMS\${APP}\${APP}.lnk"
	Delete "$SMPROGRAMS\${APP}\Uninstall ${APP}.lnk"
	RMDir "$SMPROGRAMS\${APP}"
	Delete "$DESKTOP\${APP}.lnk"
	DeleteRegKey HKLM "${UNINST_KEY}"
	DeleteRegKey HKLM "Software\MeatParty"
	; saves and settings live in %APPDATA%\Godot\app_userdata\MEAT PARTY and are kept
SectionEnd
