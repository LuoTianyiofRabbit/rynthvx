; ===========================================================================
; RynthVX NSIS installer template for cargo-packager.
;
; This is a *copy* of cargo-packager's default template
; (crates/packager/src/package/nsis/installer.nsi) with three additions:
;
;   1. an extra "optional components" page that lets the user pick VST3 / ARA2,
;   2. two sections that copy the selected .vst3 bundles into
;      <Common Files>\VST3 (machine wide),
;   3. uninstaller cleanup for the bundles installed above,
;   4. a 22-language setup (English default, plus Bengali/Urdu loaded from the
;      in-repo packs in wix/lang/ because NSIS 3.09 does not ship them).
;
; Why a full template instead of `preinstall-section`:
; `preinstall-section` is spliced into the script *between* the
; `Section EarlyChecks` and the install macro, and it can only inject
; Section logic. nsDialogs pages must be declared with `Page custom` and
; registered between `MUI_PAGE_DIRECTORY` and `MUI_PAGE_INSTFILES`, which is
; unreachable from `preinstall-section`. A custom template is therefore the
; only way to get a real component-selection page.
;
; Maintenance: this file is tied to the cargo-packager release pinned in
; .github/workflows/Release.yml (see CARGO_PACKAGER_VERSION). Every upgrade
; needs a diff against the upstream template above and a CI run.
;
; The double-brace placeholders below are rendered by cargo-packager. Do not
; replace them with literal values.
; ===========================================================================

; Set the compression algorithm.
!if "{{compression}}" == ""
  SetCompressor /SOLID lzma
!else
  SetCompressor /SOLID "{{compression}}"
!endif

Unicode true

!include MUI2.nsh
!include FileFunc.nsh
!include x64.nsh
!include WordFunc.nsh
!include "FileAssociation.nsh"
!include "StrFunc.nsh"
!include "StrFunc.nsh"
${StrCase}
${StrLoc}

; Needed by the optional-components page below (nsDialogs also pulls in
; LogicLib.nsh and WinMessages.nsh, but including them explicitly documents
; the dependency and keeps the page working if nsDialogs ever stops doing so).
!include "nsDialogs.nsh"
!include "LogicLib.nsh"
!include "WinMessages.nsh"

!define MANUFACTURER "{{manufacturer}}"
!define PRODUCTNAME "{{product_name}}"
!define VERSION "{{version}}"
!define VERSIONWITHBUILD "{{version_with_build}}"
!define SHORTDESCRIPTION "{{short_description}}"
!define INSTALLMODE "{{install_mode}}"
!define LICENSE "{{license}}"
!define INSTALLERICON "{{installer_icon}}"
!define SIDEBARIMAGE "{{sidebar_image}}"
!define HEADERIMAGE "{{header_image}}"
!define MAINBINARYNAME "{{main_binary_name}}"
!define MAINBINARYSRCPATH "{{main_binary_path}}"
!define IDENTIFIER "{{identifier}}"
!define COPYRIGHT "{{copyright}}"
!define OUTFILE "{{out_file}}"
!define ARCH "{{arch}}"
!define PLUGINSPATH "{{additional_plugins_path}}"
!define ALLOWDOWNGRADES "{{allow_downgrades}}"
!define DISPLAYLANGUAGESELECTOR "{{display_language_selector}}"
!define UNINSTKEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\${PRODUCTNAME}"
!define MANUPRODUCTKEY "Software\${MANUFACTURER}\${PRODUCTNAME}"
!define UNINSTALLERSIGNCOMMAND "{{uninstaller_sign_cmd}}"
!define ESTIMATEDSIZE "{{estimated_size}}"

; ---------------------------------------------------------------------------
; Optional VST3 / ARA2 plugin bundles
;
; `scripts/package_vst3.ps1 -Profile release` writes the two bundles into
; <repo>/target/vst3/. ${MAINBINARYSRCPATH} is the *absolute* path of the
; packaged executable, i.e. <repo>/target/<profile>/<binary>.exe, so two
; levels up lands on <repo>/target where the `vst3` folder lives.
;
; These bundles are deliberately NOT listed under `resources`: resources are
; embedded file by file with `File /a "/oname=..."` into $INSTDIR and a .vst3
; bundle is a directory tree that has to keep its exact layout. They are
; embedded by the `File /r` calls in SecVST3 / SecARA2 instead.
;
; If the layout ever changes (e.g. `cargo packager --target <triple>`, which
; moves the executable to target/<triple>/<profile>/), update VST3SOURCE or
; predefine it with `makensis -DVST3SOURCE=<abs path>`.
; A wrong path is a hard compile-time `File` error, never a silent no-op.
!ifndef VST3SOURCE
  !define VST3SOURCE "${MAINBINARYSRCPATH}\..\..\vst3"
!endif
!define VST3BUNDLE "RynthVX Plugin.vst3"
!define ARABUNDLE "RynthVX ARA.vst3"

; ---------------------------------------------------------------------------
; In-repo NSIS language packs (Bengali, Urdu)
;
; cargo-packager's NSIS 3.09 toolchain has no Bengali.nlf / Urdu.nlf, so those
; two languages cannot go through MUI_LANGUAGE (which only looks in
; ${NSISDIR}\Contrib\Language files) and use MUI_LANGUAGEEX with this folder
; instead. It lives next to wix/installer-custom.nsi, i.e. three levels up
; from the packaged executable: <repo>\target\<profile>\<binary>.exe.
;
; Override with `makensis -DRYNTHVX_LANGPACKDIR=<abs path>` if the layout moves.
; ---------------------------------------------------------------------------
!ifndef RYNTHVX_LANGPACKDIR
  !define RYNTHVX_LANGPACKDIR "${MAINBINARYSRCPATH}\..\..\..\wix\lang"
!endif

; Machine-wide VST3 folder, resolved at runtime. NSIS itself is a 32-bit
; process, so $COMMONFILES resolves to "Program Files (x86)\Common Files" on
; 64-bit Windows, while a 64-bit VST3 host scans
; "Program Files\Common Files\VST3". $COMMONFILES64 is the one we want, with
; $COMMONFILES as the 32-bit fallback.
Var VST3InstallDir
Var InstallVST3
Var InstallARA2
Var VST3Checkbox
Var ARA2Checkbox

Name "${PRODUCTNAME}"
BrandingText "${COPYRIGHT}"
OutFile "${OUTFILE}"

VIProductVersion "${VERSIONWITHBUILD}"
VIAddVersionKey "ProductName" "${PRODUCTNAME}"
VIAddVersionKey "FileDescription" "${SHORTDESCRIPTION}"
VIAddVersionKey "LegalCopyright" "${COPYRIGHT}"
VIAddVersionKey "FileVersion" "${VERSION}"
VIAddVersionKey "ProductVersion" "${VERSION}"

; Plugins path, currently exists for linux only
!if "${PLUGINSPATH}" != ""
    !addplugindir "${PLUGINSPATH}"
!endif

!if "${UNINSTALLERSIGNCOMMAND}" != ""
  !uninstfinalize '${UNINSTALLERSIGNCOMMAND}'
!endif

; Handle install mode, `perUser`, `perMachine` or `both`
!if "${INSTALLMODE}" == "perMachine"
  RequestExecutionLevel highest
!endif

!if "${INSTALLMODE}" == "currentUser"
  RequestExecutionLevel user
!endif

!if "${INSTALLMODE}" == "both"
  !define MULTIUSER_MUI
  !define MULTIUSER_INSTALLMODE_INSTDIR "${PRODUCTNAME}"
  !define MULTIUSER_INSTALLMODE_COMMANDLINE
  !if "${ARCH}" == "x64"
    !define MULTIUSER_USE_PROGRAMFILES64
  !else if "${ARCH}" == "arm64"
    !define MULTIUSER_USE_PROGRAMFILES64
  !endif
  !define MULTIUSER_INSTALLMODE_DEFAULT_REGISTRY_KEY "${UNINSTKEY}"
  !define MULTIUSER_INSTALLMODE_DEFAULT_REGISTRY_VALUENAME "CurrentUser"
  !define MULTIUSER_INSTALLMODEPAGE_SHOWUSERNAME
  !define MULTIUSER_INSTALLMODE_FUNCTION RestorePreviousInstallLocation
  !define MULTIUSER_EXECUTIONLEVEL Highest
  !include MultiUser.nsh
!endif

; installer icon
!if "${INSTALLERICON}" != ""
  !define MUI_ICON "${INSTALLERICON}"
!endif

; installer sidebar image
!if "${SIDEBARIMAGE}" != ""
  !define MUI_WELCOMEFINISHPAGE_BITMAP "${SIDEBARIMAGE}"
!endif

; installer header image
!if "${HEADERIMAGE}" != ""
  !define MUI_HEADERIMAGE
  !define MUI_HEADERIMAGE_BITMAP  "${HEADERIMAGE}"
!endif

; Define registry key to store installer language
!define MUI_LANGDLL_REGISTRY_ROOT "HKCU"
!define MUI_LANGDLL_REGISTRY_KEY "${MANUPRODUCTKEY}"
!define MUI_LANGDLL_REGISTRY_VALUENAME "Installer Language"

; Installer pages, must be ordered as they appear
; 1. Welcome Page
!define MUI_PAGE_CUSTOMFUNCTION_PRE SkipIfPassive
!insertmacro MUI_PAGE_WELCOME

; 2. License Page (if defined)
!if "${LICENSE}" != ""
  !define MUI_PAGE_CUSTOMFUNCTION_PRE SkipIfPassive
  !insertmacro MUI_PAGE_LICENSE "${LICENSE}"
!endif

; 3. Install mode (if it is set to `both`)
!if "${INSTALLMODE}" == "both"
  !define MUI_PAGE_CUSTOMFUNCTION_PRE SkipIfPassive
  !insertmacro MULTIUSER_PAGE_INSTALLMODE
!endif


; 4. Custom page to ask user if he wants to reinstall/uninstall
;    only if a previous installtion was detected
Var ReinstallPageCheck
Page custom PageReinstall PageLeaveReinstall
Function PageReinstall
  ; Uninstall previous WiX installation if exists.
  ;
  ; A WiX installer stores the isntallation info in registry
  ; using a UUID and so we have to loop through all keys under
  ; `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall`
  ; and check if `DisplayName` and `Publisher` keys match ${PRODUCTNAME} and ${MANUFACTURER}
  ;
  ; This has a potentional issue that there maybe another installation that matches
  ; our ${PRODUCTNAME} and ${MANUFACTURER} but wasn't installed by our WiX installer,
  ; however, this should be fine since the user will have to confirm the uninstallation
  ; and they can chose to abort it if doesn't make sense.
  StrCpy $0 0
  wix_loop:
    EnumRegKey $1 HKLM "SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall" $0
    StrCmp $1 "" wix_done ; Exit loop if there is no more keys to loop on
    IntOp $0 $0 + 1
    ReadRegStr $R0 HKLM "SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\$1" "DisplayName"
    ReadRegStr $R1 HKLM "SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\$1" "Publisher"
    StrCmp "$R0$R1" "${PRODUCTNAME}${MANUFACTURER}" 0 wix_loop
    ReadRegStr $R0 HKLM "SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\$1" "UninstallString"
    ${StrCase} $R1 $R0 "L"
    ${StrLoc} $R0 $R1 "msiexec" ">"
    StrCmp $R0 0 0 wix_done
    StrCpy $R7 "wix"
    StrCpy $R6 "SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\$1"
    Goto compare_version
  wix_done:

  ; Check if there is an existing installation, if not, abort the reinstall page
  ReadRegStr $R0 SHCTX "${UNINSTKEY}" ""
  ReadRegStr $R1 SHCTX "${UNINSTKEY}" "UninstallString"
  ${IfThen} "$R0$R1" == "" ${|} Abort ${|}

  ; Compare this installar version with the existing installation
  ; and modify the messages presented to the user accordingly
  compare_version:
  StrCpy $R4 "$(older)"
  ${If} $R7 == "wix"
    ReadRegStr $R0 HKLM "$R6" "DisplayVersion"
  ${Else}
    ReadRegStr $R0 SHCTX "${UNINSTKEY}" "DisplayVersion"
  ${EndIf}
  ${IfThen} $R0 == "" ${|} StrCpy $R4 "$(unknown)" ${|}

  nsis_tauri_utils::SemverCompare "${VERSION}" $R0
  Pop $R0
  ; Reinstalling the same version
  ${If} $R0 == 0
    StrCpy $R1 "$(alreadyInstalledLong)"
    StrCpy $R2 "$(addOrReinstall)"
    StrCpy $R3 "$(uninstallApp)"
    !insertmacro MUI_HEADER_TEXT "$(alreadyInstalled)" "$(chooseMaintenanceOption)"
    StrCpy $R5 "2"
  ; Upgrading
  ${ElseIf} $R0 == 1
    StrCpy $R1 "$(olderOrUnknownVersionInstalled)"
    StrCpy $R2 "$(uninstallBeforeInstalling)"
    StrCpy $R3 "$(dontUninstall)"
    !insertmacro MUI_HEADER_TEXT "$(alreadyInstalled)" "$(choowHowToInstall)"
    StrCpy $R5 "1"
  ; Downgrading
  ${ElseIf} $R0 == -1
    StrCpy $R1 "$(newerVersionInstalled)"
    StrCpy $R2 "$(uninstallBeforeInstalling)"
    !if "${ALLOWDOWNGRADES}" == "true"
      StrCpy $R3 "$(dontUninstall)"
    !else
      StrCpy $R3 "$(dontUninstallDowngrade)"
    !endif
    !insertmacro MUI_HEADER_TEXT "$(alreadyInstalled)" "$(choowHowToInstall)"
    StrCpy $R5 "1"
  ${Else}
    Abort
  ${EndIf}

  Call SkipIfPassive

  nsDialogs::Create 1018
  Pop $R4
  ${IfThen} $(^RTL) == 1 ${|} nsDialogs::SetRTL $(^RTL) ${|}

  ${NSD_CreateLabel} 0 0 100% 24u $R1
  Pop $R1

  ${NSD_CreateRadioButton} 30u 50u -30u 8u $R2
  Pop $R2
  ${NSD_OnClick} $R2 PageReinstallUpdateSelection

  ${NSD_CreateRadioButton} 30u 70u -30u 8u $R3
  Pop $R3
  ; disable this radio button if downgrading and downgrades are disabled
  !if "${ALLOWDOWNGRADES}" == "false"
    ${IfThen} $R0 == -1 ${|} EnableWindow $R3 0 ${|}
  !endif
  ${NSD_OnClick} $R3 PageReinstallUpdateSelection

  ; Check the first radio button if this the first time
  ; we enter this page or if the second button wasn't
  ; selected the last time we were on this page
  ${If} $ReinstallPageCheck != 2
    SendMessage $R2 ${BM_SETCHECK} ${BST_CHECKED} 0
  ${Else}
    SendMessage $R3 ${BM_SETCHECK} ${BST_CHECKED} 0
  ${EndIf}

  ${NSD_SetFocus} $R2
  nsDialogs::Show
FunctionEnd
Function PageReinstallUpdateSelection
  ${NSD_GetState} $R2 $R1
  ${If} $R1 == ${BST_CHECKED}
    StrCpy $ReinstallPageCheck 1
  ${Else}
    StrCpy $ReinstallPageCheck 2
  ${EndIf}
FunctionEnd
Function PageLeaveReinstall
  ${NSD_GetState} $R2 $R1

  ; $R5 holds whether we are reinstalling the same version or not
  ; $R5 == "1" -> different versions
  ; $R5 == "2" -> same version
  ;
  ; $R1 holds the radio buttons state. its meaning is dependant on the context
  StrCmp $R5 "1" 0 +2 ; Existing install is not the same version?
    StrCmp $R1 "1" reinst_uninstall reinst_done ; $R1 == "1", then user chose to uninstall existing version, otherwise skip uninstalling
  StrCmp $R1 "1" reinst_done ; Same version? skip uninstalling

  reinst_uninstall:
    HideWindow
    ClearErrors

    ${If} $R7 == "wix"
      ReadRegStr $R1 HKLM "$R6" "UninstallString"
      ExecWait '$R1' $0
    ${Else}
      ReadRegStr $4 SHCTX "${MANUPRODUCTKEY}" ""
      ReadRegStr $R1 SHCTX "${UNINSTKEY}" "UninstallString"
      ExecWait '$R1 /P _?=$4' $0
    ${EndIf}

    BringToFront

    ${IfThen} ${Errors} ${|} StrCpy $0 2 ${|} ; ExecWait failed, set fake exit code

    ${If} $0 <> 0
    ${OrIf} ${FileExists} "$INSTDIR\${MAINBINARYNAME}.exe"
      ${If} $0 = 1 ; User aborted uninstaller?
        StrCmp $R5 "2" 0 +2 ; Is the existing install the same version?
          Quit ; ...yes, already installed, we are done
        Abort
      ${EndIf}
      MessageBox MB_ICONEXCLAMATION "$(unableToUninstall)"
      Abort
    ${Else}
      StrCpy $0 $R1 1
      ${IfThen} $0 == '"' ${|} StrCpy $R1 $R1 -1 1 ${|} ; Strip quotes from UninstallString
      Delete $R1
      RMDir $INSTDIR
    ${EndIf}
  reinst_done:
FunctionEnd

; ---------------------------------------------------------------------------
; Optional components page (VST3 / ARA2)
;
; The checkbox state is kept in $InstallVST3 / $InstallARA2 (initialised to
; "checked" in .onInit) so that going Back and forward again, or a
; silent/passive install that never shows this page, still has a defined
; value when the sections run.
; ---------------------------------------------------------------------------

; Resolves the machine-wide VST3 folder into $VST3InstallDir.
;
; A macro rather than a Function because both the installer (.onInit) and the
; uninstaller (un.onInit) need it, and NSIS does not allow installer Function
; names ("Call Foo") from uninstall code - the uninstaller equivalent would
; have to be a second, duplicated "un.Foo". The macro expands in both places.
!macro ResolveVST3Dir
  ${If} ${RunningX64}
    StrCpy $VST3InstallDir "$COMMONFILES64\VST3"
  ${Else}
    StrCpy $VST3InstallDir "$COMMONFILES\VST3"
  ${EndIf}
!macroend

Function PluginSelectionPage
  ; Passive mode (`/P`) only shows the progress page, silent mode shows no
  ; page at all; in both cases the .onInit defaults apply.
  Call SkipIfPassive

  !insertmacro MUI_HEADER_TEXT "$(pluginsPageTitle)" "$(pluginsPageSubtitle)"

  nsDialogs::Create 1018
  Pop $0
  ${If} $0 == error
    Abort
  ${EndIf}
  ${IfThen} $(^RTL) == 1 ${|} nsDialogs::SetRTL $(^RTL) ${|}

  ${NSD_CreateLabel} 0 0 100% 28u "$(pluginsPageIntro)"
  Pop $0

  ${NSD_CreateCheckbox} 0 34u 100% 12u "$(pluginsVst3)"
  Pop $VST3Checkbox
  ${NSD_CreateCheckbox} 0 54u 100% 12u "$(pluginsAra2)"
  Pop $ARA2Checkbox

  ; Restore the selection made the last time this page was shown.
  ${If} $InstallVST3 == ${BST_CHECKED}
    ${NSD_Check} $VST3Checkbox
  ${EndIf}
  ${If} $InstallARA2 == ${BST_CHECKED}
    ${NSD_Check} $ARA2Checkbox
  ${EndIf}

  nsDialogs::Show
FunctionEnd

Function PluginSelectionPageLeave
  ${NSD_GetState} $VST3Checkbox $InstallVST3
  ${NSD_GetState} $ARA2Checkbox $InstallARA2
FunctionEnd

; 5. Choose install directoy page
!define MUI_PAGE_CUSTOMFUNCTION_PRE SkipIfPassive
!insertmacro MUI_PAGE_DIRECTORY

; 6. Optional components page (VST3 / ARA2)
;
; A nsDialogs page has to be declared with `Page custom` here, between the
; directory page and the install-files page. `preinstall-section` is spliced
; into the Section area further down and cannot declare pages, which is why
; this installer uses a full custom template instead.
Page custom PluginSelectionPage PluginSelectionPageLeave

; 7. Start menu shortcut page
!define MUI_PAGE_CUSTOMFUNCTION_PRE SkipIfPassive
Var AppStartMenuFolder
!insertmacro MUI_PAGE_STARTMENU Application $AppStartMenuFolder

; 8. Installation page
!insertmacro MUI_PAGE_INSTFILES

; 9. Finish page
;
; Don't auto jump to finish page after installation page,
; because the installation page has useful info that can be used debug any issues with the installer.
!define MUI_FINISHPAGE_NOAUTOCLOSE
; Use show readme button in the finish page as a button create a desktop shortcut
!define MUI_FINISHPAGE_SHOWREADME
!define MUI_FINISHPAGE_SHOWREADME_TEXT "$(createDesktop)"
!define MUI_FINISHPAGE_SHOWREADME_FUNCTION CreateDesktopShortcut
; Show run app after installation.
!define MUI_FINISHPAGE_RUN "$INSTDIR\${MAINBINARYNAME}.exe"
!define MUI_PAGE_CUSTOMFUNCTION_PRE SkipIfPassive
!insertmacro MUI_PAGE_FINISH

; Uninstaller Pages
; 1. Confirm uninstall page
{{#if appdata_paths}}
Var DeleteAppDataCheckbox
Var DeleteAppDataCheckboxState
!define /ifndef WS_EX_LAYOUTRTL         0x00400000
!define MUI_PAGE_CUSTOMFUNCTION_SHOW un.ConfirmShow
Function un.ConfirmShow
    FindWindow $1 "#32770" "" $HWNDPARENT ; Find inner dialog
    ${If} $(^RTL) == 1
      System::Call 'USER32::CreateWindowEx(i${__NSD_CheckBox_EXSTYLE}|${WS_EX_LAYOUTRTL},t"${__NSD_CheckBox_CLASS}",t "$(deleteAppData)",i${__NSD_CheckBox_STYLE},i 50,i 100,i 400, i 25,i$1,i0,i0,i0)i.s'
    ${Else}
      System::Call 'USER32::CreateWindowEx(i${__NSD_CheckBox_EXSTYLE},t"${__NSD_CheckBox_CLASS}",t "$(deleteAppData)",i${__NSD_CheckBox_STYLE},i 0,i 100,i 400, i 25,i$1,i0,i0,i0)i.s'
    ${EndIf}
    Pop $DeleteAppDataCheckbox
    SendMessage $HWNDPARENT ${WM_GETFONT} 0 0 $1
    SendMessage $DeleteAppDataCheckbox ${WM_SETFONT} $1 1
FunctionEnd
!define MUI_PAGE_CUSTOMFUNCTION_LEAVE un.ConfirmLeave
Function un.ConfirmLeave
    SendMessage $DeleteAppDataCheckbox ${BM_GETCHECK} 0 0 $DeleteAppDataCheckboxState
FunctionEnd
{{/if}}
!insertmacro MUI_UNPAGE_CONFIRM

; 2. Uninstalling Page
!insertmacro MUI_UNPAGE_INSTFILES

; ---------------------------------------------------------------------------
; Languages
;
; Keep this list in sync with `[package.metadata.packager.nsis].languages` in
; Cargo.toml. That array decides which per-language message files
; cargo-packager emits for the `language_files` includes below, and whether the
; language selector is enabled; *this* list decides the order the selector
; shows (LangDLL renders in insertion order) and the default language.
;
; English must stay first: MUI treats the first language as the default, so it
; is what anything a later language leaves untranslated falls back to.
;
; Bengali and Urdu are the exception: the NSIS 3.09 toolchain cargo-packager
; ships (and upstream NSIS) has no Bengali.nlf / Urdu.nlf, so MUI_LANGUAGE
; would fail on them. They are loaded from the in-repo packs in wix/lang/
; through MUI_LANGUAGEEX. See wix/lang/README.md.
; ---------------------------------------------------------------------------
!insertmacro MUI_LANGUAGE "English"
!insertmacro MUI_LANGUAGE "SimpChinese"
!insertmacro MUI_LANGUAGE "TradChinese"
!insertmacro MUI_LANGUAGE "Spanish"
!insertmacro MUI_LANGUAGE "Hindi"
!insertmacro MUI_LANGUAGE "Arabic"
!insertmacro MUI_LANGUAGEEX "${RYNTHVX_LANGPACKDIR}" "Bengali"
!insertmacro MUI_LANGUAGE "Portuguese"
!insertmacro MUI_LANGUAGE "PortugueseBR"
!insertmacro MUI_LANGUAGE "Russian"
!insertmacro MUI_LANGUAGE "Japanese"
!insertmacro MUI_LANGUAGE "German"
!insertmacro MUI_LANGUAGE "French"
!insertmacro MUI_LANGUAGEEX "${RYNTHVX_LANGPACKDIR}" "Urdu"
!insertmacro MUI_LANGUAGE "Indonesian"
!insertmacro MUI_LANGUAGE "Italian"
!insertmacro MUI_LANGUAGE "Korean"
!insertmacro MUI_LANGUAGE "Turkish"
!insertmacro MUI_LANGUAGE "Vietnamese"
!insertmacro MUI_LANGUAGE "Thai"
!insertmacro MUI_LANGUAGE "Polish"
!insertmacro MUI_LANGUAGE "Dutch"
!insertmacro MUI_RESERVEFILE_LANGDLL
{{#each language_files}}
  !include "{{this}}"
{{/each}}

; cargo-packager's own messages (upgrade page, "app is running", ...) only exist
; for a subset of the languages above; this fills the gap with English text so
; nothing renders blank. Details and how to localise them: the file header.
!include "${RYNTHVX_LANGPACKDIR}\packager-messages-fallback.nsh"

; ---------------------------------------------------------------------------
; Strings for the optional-components page.
;
; One LangString per message per language in the list above. A language without
; an entry renders that control blank, so keep the two sets in sync.
;
; These lines must come *after* the language insertions above, because
; ${LANG_*} only exists once the language is loaded. Page/section code can
; reference them earlier - NSIS resolves $(...) at the end of the compilation.
; ---------------------------------------------------------------------------

; pluginsPageTitle - page header line 1
LangString pluginsPageTitle ${LANG_ENGLISH} "Optional components"
LangString pluginsPageTitle ${LANG_SIMPCHINESE} "可选组件"
LangString pluginsPageTitle ${LANG_TRADCHINESE} "可選元件"
LangString pluginsPageTitle ${LANG_SPANISH} "Componentes opcionales"
LangString pluginsPageTitle ${LANG_HINDI} "वैकल्पिक घटक"
LangString pluginsPageTitle ${LANG_ARABIC} "مكوّنات اختيارية"
LangString pluginsPageTitle ${LANG_BENGALI} "ঐচ্ছিক উপাদান"
LangString pluginsPageTitle ${LANG_PORTUGUESE} "Componentes opcionais"
LangString pluginsPageTitle ${LANG_PORTUGUESEBR} "Componentes opcionais"
LangString pluginsPageTitle ${LANG_RUSSIAN} "Дополнительные компоненты"
LangString pluginsPageTitle ${LANG_JAPANESE} "オプションコンポーネント"
LangString pluginsPageTitle ${LANG_GERMAN} "Optionale Komponenten"
LangString pluginsPageTitle ${LANG_FRENCH} "Composants facultatifs"
LangString pluginsPageTitle ${LANG_URDU} "اختیاری اجزاء"
LangString pluginsPageTitle ${LANG_INDONESIAN} "Komponen opsional"
LangString pluginsPageTitle ${LANG_ITALIAN} "Componenti opzionali"
LangString pluginsPageTitle ${LANG_KOREAN} "선택적 구성 요소"
LangString pluginsPageTitle ${LANG_TURKISH} "İsteğe bağlı bileşenler"
LangString pluginsPageTitle ${LANG_VIETNAMESE} "Thành phần tùy chọn"
LangString pluginsPageTitle ${LANG_THAI} "องค์ประกอบเสริม"
LangString pluginsPageTitle ${LANG_POLISH} "Komponenty opcjonalne"
LangString pluginsPageTitle ${LANG_DUTCH} "Optionele onderdelen"

; pluginsPageSubtitle - page header line 2
LangString pluginsPageSubtitle ${LANG_ENGLISH} "Choose the plugin formats to install"
LangString pluginsPageSubtitle ${LANG_SIMPCHINESE} "选择需要安装的插件格式"
LangString pluginsPageSubtitle ${LANG_TRADCHINESE} "選擇要安裝的外掛格式"
LangString pluginsPageSubtitle ${LANG_SPANISH} "Elija los formatos de plugin que desea instalar"
LangString pluginsPageSubtitle ${LANG_HINDI} "स्थापित करने के लिए प्लगइन प्रारूप चुनें"
LangString pluginsPageSubtitle ${LANG_ARABIC} "اختر صيغ المكوّنات الإضافية المراد تثبيتها"
LangString pluginsPageSubtitle ${LANG_BENGALI} "ইনস্টল করার জন্য প্লাগইন ফরম্যাট বেছে নিন"
LangString pluginsPageSubtitle ${LANG_PORTUGUESE} "Escolha os formatos de plugin a instalar"
LangString pluginsPageSubtitle ${LANG_PORTUGUESEBR} "Escolha os formatos de plugin a instalar"
LangString pluginsPageSubtitle ${LANG_RUSSIAN} "Выберите форматы плагинов для установки"
LangString pluginsPageSubtitle ${LANG_JAPANESE} "インストールするプラグインの形式を選択してください"
LangString pluginsPageSubtitle ${LANG_GERMAN} "Wählen Sie die zu installierenden Plugin-Formate"
LangString pluginsPageSubtitle ${LANG_FRENCH} "Choisissez les formats de plugin à installer"
LangString pluginsPageSubtitle ${LANG_URDU} "انسٹال کرنے کے لیے پلگ اِن فارمیٹ منتخب کریں"
LangString pluginsPageSubtitle ${LANG_INDONESIAN} "Pilih format plugin yang akan dipasang"
LangString pluginsPageSubtitle ${LANG_ITALIAN} "Scegli i formati di plugin da installare"
LangString pluginsPageSubtitle ${LANG_KOREAN} "설치할 플러그인 형식을 선택하세요"
LangString pluginsPageSubtitle ${LANG_TURKISH} "Yüklenecek eklenti biçimlerini seçin"
LangString pluginsPageSubtitle ${LANG_VIETNAMESE} "Chọn định dạng plugin cần cài đặt"
LangString pluginsPageSubtitle ${LANG_THAI} "เลือกรูปแบบปลั๊กอินที่ต้องการติดตั้ง"
LangString pluginsPageSubtitle ${LANG_POLISH} "Wybierz formaty wtyczek do zainstalowania"
LangString pluginsPageSubtitle ${LANG_DUTCH} "Kies de pluginindelingen die u wilt installeren"

; pluginsPageIntro - explanation above the checkboxes
LangString pluginsPageIntro ${LANG_ENGLISH} "The plugin bundles are installed for all users into the system VST3 folder. Clear a checkbox to skip that bundle:"
LangString pluginsPageIntro ${LANG_SIMPCHINESE} "插件将安装到系统 VST3 目录（对所有用户可用）。取消勾选可跳过对应插件："
LangString pluginsPageIntro ${LANG_TRADCHINESE} "外掛會安裝到系統 VST3 目錄（所有使用者皆可使用）。取消勾選即可略過該外掛："
LangString pluginsPageIntro ${LANG_SPANISH} "Los complementos se instalan para todos los usuarios en la carpeta VST3 del sistema. Desmarque una casilla para omitir ese complemento:"
LangString pluginsPageIntro ${LANG_HINDI} "प्लगइन सभी उपयोगकर्ताओं के लिए सिस्टम VST3 फ़ोल्डर में स्थापित किए जाते हैं। किसी प्लगइन को छोड़ने के लिए उसका चेकबॉक्स हटाएँ:"
LangString pluginsPageIntro ${LANG_ARABIC} "تُثبَّت المكوّنات الإضافية لجميع المستخدمين في مجلد VST3 بالنظام. أزل علامة الاختيار لتخطي هذا المكوّن:"
LangString pluginsPageIntro ${LANG_BENGALI} "প্লাগইনগুলো সব ব্যবহারকারীর জন্য সিস্টেমের VST3 ফোল্ডারে ইনস্টল হয়। কোনো প্লাগইন বাদ দিতে চাইলে টিকচিহ্ন সরিয়ে দিন:"
LangString pluginsPageIntro ${LANG_PORTUGUESE} "Os plugins são instalados para todos os utilizadores na pasta VST3 do sistema. Desmarque a caixa para ignorar esse plugin:"
LangString pluginsPageIntro ${LANG_PORTUGUESEBR} "Os plugins são instalados para todos os usuários na pasta VST3 do sistema. Desmarque a caixa para ignorar esse plugin:"
LangString pluginsPageIntro ${LANG_RUSSIAN} "Плагины устанавливаются для всех пользователей в системную папку VST3. Снимите флажок, чтобы пропустить соответствующий плагин:"
LangString pluginsPageIntro ${LANG_JAPANESE} "プラグインはすべてのユーザー向けにシステムの VST3 フォルダーへインストールされます。インストールしないプラグインはチェックを外してください:"
LangString pluginsPageIntro ${LANG_GERMAN} "Die Plugins werden für alle Benutzer im systemweiten VST3-Ordner installiert. Deaktivieren Sie ein Kontrollkästchen, um das Plugin zu überspringen:"
LangString pluginsPageIntro ${LANG_FRENCH} "Les plugins sont installés pour tous les utilisateurs dans le dossier VST3 du système. Décochez une case pour ignorer le plugin correspondant :"
LangString pluginsPageIntro ${LANG_URDU} "پلگ اِن تمام صارفین کے لیے سسٹم کے VST3 فولڈر میں انسٹال کیے جاتے ہیں۔ کسی پلگ اِن کو چھوڑنے کے لیے اس کا چیک باکس ہٹا دیں:"
LangString pluginsPageIntro ${LANG_INDONESIAN} "Plugin dipasang untuk semua pengguna ke folder VST3 sistem. Hapus centang untuk melewati plugin tersebut:"
LangString pluginsPageIntro ${LANG_ITALIAN} "I plugin vengono installati per tutti gli utenti nella cartella VST3 di sistema. Deseleziona una casella per saltare quel plugin:"
LangString pluginsPageIntro ${LANG_KOREAN} "플러그인은 모든 사용자를 위해 시스템 VST3 폴더에 설치됩니다. 설치하지 않을 플러그인은 선택을 해제하세요:"
LangString pluginsPageIntro ${LANG_TURKISH} "Eklentiler tüm kullanıcılar için sistem VST3 klasörüne kurulur. Kurmak istemediğiniz eklentinin işaretini kaldırın:"
LangString pluginsPageIntro ${LANG_VIETNAMESE} "Plugin được cài đặt cho tất cả người dùng vào thư mục VST3 của hệ thống. Bỏ chọn để bỏ qua plugin tương ứng:"
LangString pluginsPageIntro ${LANG_THAI} "ปลั๊กอินจะถูกติดตั้งสำหรับผู้ใช้ทุกคนในโฟลเดอร์ VST3 ของระบบ ยกเลิกการเลือกเพื่อข้ามปลั๊กอินนั้น:"
LangString pluginsPageIntro ${LANG_POLISH} "Wtyczki są instalowane dla wszystkich użytkowników w systemowym folderze VST3. Odznacz pole, aby pominąć daną wtyczkę:"
LangString pluginsPageIntro ${LANG_DUTCH} "De plugins worden voor alle gebruikers in de systeemmap VST3 geïnstalleerd. Schakel een selectievakje uit om die plugin over te slaan:"

; pluginsVst3 - first checkbox
LangString pluginsVst3 ${LANG_ENGLISH} "VST3 instrument (RynthVX Plugin.vst3)"
LangString pluginsVst3 ${LANG_SIMPCHINESE} "VST3 乐器插件（RynthVX Plugin.vst3）"
LangString pluginsVst3 ${LANG_TRADCHINESE} "VST3 樂器外掛（RynthVX Plugin.vst3）"
LangString pluginsVst3 ${LANG_SPANISH} "Instrumento VST3 (RynthVX Plugin.vst3)"
LangString pluginsVst3 ${LANG_HINDI} "VST3 वाद्य (RynthVX Plugin.vst3)"
LangString pluginsVst3 ${LANG_ARABIC} "آلة VST3 (RynthVX Plugin.vst3)"
LangString pluginsVst3 ${LANG_BENGALI} "VST3 যন্ত্র (RynthVX Plugin.vst3)"
LangString pluginsVst3 ${LANG_PORTUGUESE} "Instrumento VST3 (RynthVX Plugin.vst3)"
LangString pluginsVst3 ${LANG_PORTUGUESEBR} "Instrumento VST3 (RynthVX Plugin.vst3)"
LangString pluginsVst3 ${LANG_RUSSIAN} "Инструмент VST3 (RynthVX Plugin.vst3)"
LangString pluginsVst3 ${LANG_JAPANESE} "VST3 インストゥルメント (RynthVX Plugin.vst3)"
LangString pluginsVst3 ${LANG_GERMAN} "VST3-Instrument (RynthVX Plugin.vst3)"
LangString pluginsVst3 ${LANG_FRENCH} "Instrument VST3 (RynthVX Plugin.vst3)"
LangString pluginsVst3 ${LANG_URDU} "VST3 ساز (RynthVX Plugin.vst3)"
LangString pluginsVst3 ${LANG_INDONESIAN} "Instrumen VST3 (RynthVX Plugin.vst3)"
LangString pluginsVst3 ${LANG_ITALIAN} "Strumento VST3 (RynthVX Plugin.vst3)"
LangString pluginsVst3 ${LANG_KOREAN} "VST3 악기 (RynthVX Plugin.vst3)"
LangString pluginsVst3 ${LANG_TURKISH} "VST3 enstrümanı (RynthVX Plugin.vst3)"
LangString pluginsVst3 ${LANG_VIETNAMESE} "Nhạc cụ VST3 (RynthVX Plugin.vst3)"
LangString pluginsVst3 ${LANG_THAI} "เครื่องดนตรี VST3 (RynthVX Plugin.vst3)"
LangString pluginsVst3 ${LANG_POLISH} "Instrument VST3 (RynthVX Plugin.vst3)"
LangString pluginsVst3 ${LANG_DUTCH} "VST3-instrument (RynthVX Plugin.vst3)"

; pluginsAra2 - second checkbox
LangString pluginsAra2 ${LANG_ENGLISH} "ARA2 audio plugin (RynthVX ARA.vst3)"
LangString pluginsAra2 ${LANG_SIMPCHINESE} "ARA2 音频插件（RynthVX ARA.vst3）"
LangString pluginsAra2 ${LANG_TRADCHINESE} "ARA2 音訊外掛（RynthVX ARA.vst3）"
LangString pluginsAra2 ${LANG_SPANISH} "Plugin de audio ARA2 (RynthVX ARA.vst3)"
LangString pluginsAra2 ${LANG_HINDI} "ARA2 ऑडियो प्लगइन (RynthVX ARA.vst3)"
LangString pluginsAra2 ${LANG_ARABIC} "مكوّن صوتي ARA2 (RynthVX ARA.vst3)"
LangString pluginsAra2 ${LANG_BENGALI} "ARA2 অডিও প্লাগইন (RynthVX ARA.vst3)"
LangString pluginsAra2 ${LANG_PORTUGUESE} "Plugin de áudio ARA2 (RynthVX ARA.vst3)"
LangString pluginsAra2 ${LANG_PORTUGUESEBR} "Plugin de áudio ARA2 (RynthVX ARA.vst3)"
LangString pluginsAra2 ${LANG_RUSSIAN} "Аудиоплагин ARA2 (RynthVX ARA.vst3)"
LangString pluginsAra2 ${LANG_JAPANESE} "ARA2 オーディオプラグイン (RynthVX ARA.vst3)"
LangString pluginsAra2 ${LANG_GERMAN} "ARA2-Audio-Plugin (RynthVX ARA.vst3)"
LangString pluginsAra2 ${LANG_FRENCH} "Plugin audio ARA2 (RynthVX ARA.vst3)"
LangString pluginsAra2 ${LANG_URDU} "ARA2 آڈیو پلگ اِن (RynthVX ARA.vst3)"
LangString pluginsAra2 ${LANG_INDONESIAN} "Plugin audio ARA2 (RynthVX ARA.vst3)"
LangString pluginsAra2 ${LANG_ITALIAN} "Plugin audio ARA2 (RynthVX ARA.vst3)"
LangString pluginsAra2 ${LANG_KOREAN} "ARA2 오디오 플러그인 (RynthVX ARA.vst3)"
LangString pluginsAra2 ${LANG_TURKISH} "ARA2 ses eklentisi (RynthVX ARA.vst3)"
LangString pluginsAra2 ${LANG_VIETNAMESE} "Plugin âm thanh ARA2 (RynthVX ARA.vst3)"
LangString pluginsAra2 ${LANG_THAI} "ปลั๊กอินเสียง ARA2 (RynthVX ARA.vst3)"
LangString pluginsAra2 ${LANG_POLISH} "Wtyczka audio ARA2 (RynthVX ARA.vst3)"
LangString pluginsAra2 ${LANG_DUTCH} "ARA2-audioplugin (RynthVX ARA.vst3)"

!macro SetContext
  !if "${INSTALLMODE}" == "currentUser"
    SetShellVarContext current
  !else if "${INSTALLMODE}" == "perMachine"
    SetShellVarContext all
  !endif

  ${If} ${RunningX64}
    !if "${ARCH}" == "x64"
      SetRegView 64
    !else if "${ARCH}" == "arm64"
      SetRegView 64
    !else
      SetRegView 32
    !endif
  ${EndIf}
!macroend

Var PassiveMode
Function .onInit
  ${GetOptions} $CMDLINE "/P" $PassiveMode
  IfErrors +2 0
    StrCpy $PassiveMode 1

  !if "${DISPLAYLANGUAGESELECTOR}" == "true"
    !insertmacro MUI_LANGDLL_DISPLAY
  !endif

  !insertmacro SetContext

  ; Optional components default to "install everything". The custom page
  ; lets the user turn them off; a silent (`/S`) or passive (`/P`) install
  ; never shows that page, so it relies on these defaults.
  !insertmacro ResolveVST3Dir
  StrCpy $InstallVST3 ${BST_CHECKED}
  StrCpy $InstallARA2 ${BST_CHECKED}

  ${If} $INSTDIR == ""
    ; Set default install location
    !if "${INSTALLMODE}" == "perMachine"
      ${If} ${RunningX64}
        !if "${ARCH}" == "x64"
          StrCpy $INSTDIR "$PROGRAMFILES64\${PRODUCTNAME}"
        !else if "${ARCH}" == "arm64"
          StrCpy $INSTDIR "$PROGRAMFILES64\${PRODUCTNAME}"
        !else
          StrCpy $INSTDIR "$PROGRAMFILES\${PRODUCTNAME}"
        !endif
      ${Else}
        StrCpy $INSTDIR "$PROGRAMFILES\${PRODUCTNAME}"
      ${EndIf}
    !else if "${INSTALLMODE}" == "currentUser"
      StrCpy $INSTDIR "$LOCALAPPDATA\${PRODUCTNAME}"
    !endif

    Call RestorePreviousInstallLocation
  ${EndIf}


  !if "${INSTALLMODE}" == "both"
    !insertmacro MULTIUSER_INIT
  !endif
FunctionEnd


Section EarlyChecks
  ; Abort silent installer if downgrades is disabled
  !if "${ALLOWDOWNGRADES}" == "false"
  IfSilent 0 silent_downgrades_done
    ; If downgrading
    ${If} $R0 == -1
      System::Call 'kernel32::AttachConsole(i -1)i.r0'
      ${If} $0 != 0
        System::Call 'kernel32::GetStdHandle(i -11)i.r0'
        System::call 'kernel32::SetConsoleTextAttribute(i r0, i 0x0004)' ; set red color
        FileWrite $0 "$(silentDowngrades)"
      ${EndIf}
      Abort
    ${EndIf}
  silent_downgrades_done:
  !endif

SectionEnd

{{#if preinstall_section}}
{{unescape_newlines preinstall_section}}
{{/if}}

!macro CheckIfAppIsRunning
  nsis_tauri_utils::FindProcess "${MAINBINARYNAME}.exe"
  Pop $R0
  ${If} $R0 = 0
      IfSilent kill 0
      ${IfThen} $PassiveMode != 1 ${|} MessageBox MB_OKCANCEL "$(appRunningOkKill)" IDOK kill IDCANCEL cancel ${|}
      kill:
        nsis_tauri_utils::KillProcess "${MAINBINARYNAME}.exe"
        Pop $R0
        Sleep 500
        ${If} $R0 = 0
          Goto app_check_done
        ${Else}
          IfSilent silent ui
          silent:
            System::Call 'kernel32::AttachConsole(i -1)i.r0'
            ${If} $0 != 0
              System::Call 'kernel32::GetStdHandle(i -11)i.r0'
              System::call 'kernel32::SetConsoleTextAttribute(i r0, i 0x0004)' ; set red color
              FileWrite $0 "$(appRunning)$\n"
            ${EndIf}
            Abort
          ui:
            Abort "$(failedToKillApp)"
        ${EndIf}
      cancel:
        Abort "$(appRunning)"
  ${EndIf}
  app_check_done:
!macroend

Section Install
  SetOutPath $INSTDIR

  !insertmacro CheckIfAppIsRunning

  ; Copy main executable
  File "${MAINBINARYSRCPATH}"

  ; Create resources directory structure
  {{#each resources_dirs}}
    CreateDirectory "$INSTDIR\\{{this}}"
  {{/each}}

  ; Copy resources
  {{#each resources}}
    File /a "/oname={{this}}" "{{@key}}"
  {{/each}}

  ; Copy external binaries
  {{#each binaries}}
    File /a "/oname={{this}}" "{{@key}}"
  {{/each}}

  ; Create file associations
  {{#each file_associations as |association| ~}}
    {{#each association.extensions as |ext| ~}}
       !insertmacro APP_ASSOCIATE "{{ext}}" "{{or association.name ext}}" "{{association-description association.description ext}}" "$INSTDIR\${MAINBINARYNAME}.exe,0" "Open with ${PRODUCTNAME}" "$INSTDIR\${MAINBINARYNAME}.exe $\"%1$\""
    {{/each}}
  {{/each}}

  ; Register deep links
  {{#each deep_link_protocols as |protocol| ~}}
    WriteRegStr SHCTX "Software\Classes\\{{protocol}}" "URL Protocol" ""
    WriteRegStr SHCTX "Software\Classes\\{{protocol}}" "" "URL:${BUNDLEID} protocol"
    WriteRegStr SHCTX "Software\Classes\\{{protocol}}\DefaultIcon" "" "$\"$INSTDIR\${MAINBINARYNAME}.exe$\",0"
    WriteRegStr SHCTX "Software\Classes\\{{protocol}}\shell\open\command" "" "$\"$INSTDIR\${MAINBINARYNAME}.exe$\" $\"%1$\""
  {{/each}}

  ; Create uninstaller
  WriteUninstaller "$INSTDIR\uninstall.exe"

  ; Save $INSTDIR in registry for future installations
  WriteRegStr SHCTX "${MANUPRODUCTKEY}" "" $INSTDIR

  !if "${INSTALLMODE}" == "both"
    ; Save install mode to be selected by default for the next installation such as updating
    ; or when uninstalling
    WriteRegStr SHCTX "${UNINSTKEY}" $MultiUser.InstallMode 1
  !endif

  ; Registry information for add/remove programs
  WriteRegStr SHCTX "${UNINSTKEY}" "DisplayName" "${PRODUCTNAME}"
  WriteRegStr SHCTX "${UNINSTKEY}" "DisplayIcon" "$\"$INSTDIR\${MAINBINARYNAME}.exe$\""
  WriteRegStr SHCTX "${UNINSTKEY}" "DisplayVersion" "${VERSION}"
  WriteRegStr SHCTX "${UNINSTKEY}" "Publisher" "${MANUFACTURER}"
  WriteRegStr SHCTX "${UNINSTKEY}" "InstallLocation" "$\"$INSTDIR$\""
  WriteRegStr SHCTX "${UNINSTKEY}" "UninstallString" "$\"$INSTDIR\uninstall.exe$\""
  WriteRegDWORD SHCTX "${UNINSTKEY}" "NoModify" "1"
  WriteRegDWORD SHCTX "${UNINSTKEY}" "NoRepair" "1"
  WriteRegDWORD SHCTX "${UNINSTKEY}" "EstimatedSize" "${ESTIMATEDSIZE}"

  ; Create start menu shortcut (GUI)
  !insertmacro MUI_STARTMENU_WRITE_BEGIN Application
    Call CreateStartMenuShortcut
  !insertmacro MUI_STARTMENU_WRITE_END

  ; Create shortcuts for silent and passive installers, which
  ; can be disabled by passing `/NS` flag
  ; GUI installer has buttons for users to control creating them
  IfSilent check_ns_flag 0
  ${IfThen} $PassiveMode == 1 ${|} Goto check_ns_flag ${|}
  Goto shortcuts_done
  check_ns_flag:
    ${GetOptions} $CMDLINE "/NS" $R0
    IfErrors 0 shortcuts_done
      Call CreateDesktopShortcut
      Call CreateStartMenuShortcut
  shortcuts_done:

  ; Auto close this page for passive mode
  ${IfThen} $PassiveMode == 1 ${|} SetAutoClose true ${|}
SectionEnd

; ---------------------------------------------------------------------------
; Optional plugin bundles
;
; Both sections are conditional on the page above. A silent install (`/S`)
; never shows that page, so it uses the .onInit defaults; a passive one (`/P`)
; skips it as well, and both install exactly like the checked-by-default UI.
;
; `File /r` is required because a .vst3 bundle is a directory
; (Contents/x86_64-win/*.vst3, Contents/Resources/moduleinfo.json,
; desktop.ini). A plain `File` would copy a directory entry and fail.
; ---------------------------------------------------------------------------
Section "$(pluginsVst3)" SecVST3
  ${If} $InstallVST3 == ${BST_CHECKED}
    ; Drop a previous copy first so files removed upstream do not linger
    ; after an upgrade.
    RMDir /r "$VST3InstallDir\${VST3BUNDLE}"
    SetOutPath "$VST3InstallDir"
    File /r "${VST3SOURCE}\${VST3BUNDLE}"
    ; Remembered so the uninstaller removes only what this installer added.
    WriteRegStr SHCTX "${MANUPRODUCTKEY}" "VST3BundlePath" "$VST3InstallDir\${VST3BUNDLE}"
  ${EndIf}
SectionEnd

Section "$(pluginsAra2)" SecARA2
  ${If} $InstallARA2 == ${BST_CHECKED}
    RMDir /r "$VST3InstallDir\${ARABUNDLE}"
    SetOutPath "$VST3InstallDir"
    File /r "${VST3SOURCE}\${ARABUNDLE}"
    WriteRegStr SHCTX "${MANUPRODUCTKEY}" "ARABundlePath" "$VST3InstallDir\${ARABUNDLE}"
  ${EndIf}
SectionEnd

Function .onInstSuccess
  ; Check for `/R` flag only in silent and passive installers because
  ; GUI installer has a toggle for the user to (re)start the app
  IfSilent check_r_flag 0
  ${IfThen} $PassiveMode == 1 ${|} Goto check_r_flag ${|}
  Goto run_done
  check_r_flag:
    ${GetOptions} $CMDLINE "/R" $R0
    IfErrors run_done 0
      Exec '"$INSTDIR\${MAINBINARYNAME}.exe"'
  run_done:
FunctionEnd

Function un.onInit
  !insertmacro SetContext

  ; Needed for the "remove the VST3 folder when it is empty" cleanup below;
  ; the uninstaller runs in its own process, so the installer's value of
  ; $VST3InstallDir is not available here.
  !insertmacro ResolveVST3Dir

  !if "${INSTALLMODE}" == "both"
    !insertmacro MULTIUSER_UNINIT
  !endif

  !insertmacro MUI_UNGETLANGUAGE
FunctionEnd

Section Uninstall
  !insertmacro CheckIfAppIsRunning

  ; Delete the app directory and its content from disk
  ; Copy main executable
  Delete "$INSTDIR\${MAINBINARYNAME}.exe"

  ; Delete resources
  {{#each resources}}
    Delete "$INSTDIR\\{{this}}"
  {{/each}}

  ; Delete external binaries
  {{#each binaries}}
    Delete "$INSTDIR\\{{this}}"
  {{/each}}

  ; Delete app associations
  {{#each file_associations as |association| ~}}
    {{#each association.ext as |ext| ~}}
      !insertmacro APP_UNASSOCIATE "{{ext}}" "{{or association.name ext}}"
    {{/each}}
  {{/each}}

  ; Delete deep links
  {{#each deep_link_protocols as |protocol| ~}}
    ReadRegStr $R7 SHCTX "Software\Classes\\{{protocol}}\shell\open\command" ""
    !if $R7 == "$\"$INSTDIR\${MAINBINARYNAME}.exe$\" $\"%1$\""
      DeleteRegKey SHCTX "Software\Classes\\{{protocol}}"
    !endif
  {{/each}}

  ; Delete uninstaller
  Delete "$INSTDIR\uninstall.exe"

  {{#each resources_dirs}}
  RMDir /REBOOTOK "$INSTDIR\\{{this}}"
  {{/each}}
  RMDir "$INSTDIR"

  ; Remove start menu shortcut
  !insertmacro MUI_STARTMENU_GETFOLDER Application $AppStartMenuFolder
  Delete "$SMPROGRAMS\$AppStartMenuFolder\${PRODUCTNAME}.lnk"
  RMDir "$SMPROGRAMS\$AppStartMenuFolder"

  ; Remove desktop shortcuts
  Delete "$DESKTOP\${PRODUCTNAME}.lnk"

  ; Remove the optional VST3 / ARA2 bundles. Only the paths recorded by the
  ; installer are touched, so a manually placed copy is left alone.
  ReadRegStr $R0 SHCTX "${MANUPRODUCTKEY}" "VST3BundlePath"
  ${If} $R0 != ""
    RMDir /r "$R0"
    DeleteRegValue SHCTX "${MANUPRODUCTKEY}" "VST3BundlePath"
  ${EndIf}
  ReadRegStr $R0 SHCTX "${MANUPRODUCTKEY}" "ARABundlePath"
  ${If} $R0 != ""
    RMDir /r "$R0"
    DeleteRegValue SHCTX "${MANUPRODUCTKEY}" "ARABundlePath"
  ${EndIf}
  ; Non-recursive: only drops the folder when no other vendor's bundle is
  ; left in it.
  RMDir "$VST3InstallDir"

  ; Remove registry information for add/remove programs
  !if "${INSTALLMODE}" == "both"
    DeleteRegKey SHCTX "${UNINSTKEY}"
  !else if "${INSTALLMODE}" == "perMachine"
    DeleteRegKey HKLM "${UNINSTKEY}"
  !else
    DeleteRegKey HKCU "${UNINSTKEY}"
  !endif

  DeleteRegValue HKCU "${MANUPRODUCTKEY}" "Installer Language"

  ; Delete app data
  {{#if appdata_paths}}
  ${If} $DeleteAppDataCheckboxState == 1
      SetShellVarContext current
      {{#each appdata_paths}}
      RmDir /r "{{unescape_dollar_sign this}}"
      {{/each}}
  ${EndIf}
  {{/if}}

  ${GetOptions} $CMDLINE "/P" $R0
  IfErrors +2 0
    SetAutoClose true
SectionEnd

Function RestorePreviousInstallLocation
  ReadRegStr $4 SHCTX "${MANUPRODUCTKEY}" ""
  StrCmp $4 "" +2 0
    StrCpy $INSTDIR $4
FunctionEnd

Function SkipIfPassive
  ${IfThen} $PassiveMode == 1  ${|} Abort ${|}
FunctionEnd

Function CreateDesktopShortcut
  CreateShortcut "$DESKTOP\${PRODUCTNAME}.lnk" "$INSTDIR\${MAINBINARYNAME}.exe"
  ApplicationID::Set "$DESKTOP\${PRODUCTNAME}.lnk" "${IDENTIFIER}"
FunctionEnd

Function CreateStartMenuShortcut
  CreateDirectory "$SMPROGRAMS\$AppStartMenuFolder"
  CreateShortcut "$SMPROGRAMS\$AppStartMenuFolder\${PRODUCTNAME}.lnk" "$INSTDIR\${MAINBINARYNAME}.exe"
  ApplicationID::Set "$SMPROGRAMS\$AppStartMenuFolder\${PRODUCTNAME}.lnk" "${IDENTIFIER}"
FunctionEnd
