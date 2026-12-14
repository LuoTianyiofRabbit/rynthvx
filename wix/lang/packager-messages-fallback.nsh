; ---------------------------------------------------------------------------
; cargo-packager NSIS messages for languages it does not translate
;
; The template refers to ~21 messages that cargo-packager owns (the upgrade /
; maintenance page, "app is running" dialogs, the finish-page checkbox, ...).
; cargo-packager 0.11.8 only ships translations for: Arabic, Bulgarian, Dutch,
; English, French, Japanese, Korean, PortugueseBR, SimpChinese, Spanish,
; SpanishInternational, Swedish, TradChinese, Turkish
; (crates/packager/src/package/nsis/languages/*.nsh).
;
; For every other language in this installer those messages would be *unset*,
; and NSIS does not fall back to the default language for user LangStrings
; (it emits warning 6040 at compile time and renders them empty at run time) -
; which would leave, for example, the finish-page "Create desktop shortcut"
; checkbox without a label.
;
; So define them with the upstream English text here. To localise one of these
; languages properly, replace the English strings with a translation (same
; message names, same `${PRODUCTNAME}` / `$R4` placeholders and `$\n` escapes),
; or drop the language from this list once cargo-packager ships a translation.
;
; Keep the message list identical to cargo-packager's
; languages/English.nsh - a message that cargo-packager adds later has to be
; added here too, otherwise it is blank again for these languages.
; ---------------------------------------------------------------------------
!macro RynthVXPackagerMessagesFallback LANGID
  LangString addOrReinstall ${LANGID} "Add/Reinstall components"
  LangString alreadyInstalled ${LANGID} "Already Installed"
  LangString alreadyInstalledLong ${LANGID} "${PRODUCTNAME} ${VERSION} is already installed. Select the operation you want to perform and click Next to continue."
  LangString appRunning ${LANGID} "${PRODUCTNAME} is running! Please close it first then try again."
  LangString appRunningOkKill ${LANGID} "${PRODUCTNAME} is running!$\nClick OK to kill it"
  LangString chooseMaintenanceOption ${LANGID} "Choose the maintenance option to perform."
  LangString choowHowToInstall ${LANGID} "Choose how you want to install ${PRODUCTNAME}."
  LangString createDesktop ${LANGID} "Create desktop shortcut"
  LangString deleteAppData ${LANGID} "Delete the application data"
  LangString dontUninstall ${LANGID} "Do not uninstall"
  LangString dontUninstallDowngrade ${LANGID} "Do not uninstall (Downgrading without uninstall is disabled for this installer)"
  LangString failedToKillApp ${LANGID} "Failed to kill ${PRODUCTNAME}. Please close it first then try again"
  LangString installingWebview2 ${LANGID} "Installing WebView2..."
  LangString newerVersionInstalled ${LANGID} "A newer version of ${PRODUCTNAME} is already installed! It is not recommended that you install an older version. If you really want to install this older version, it's better to uninstall the current version first. Select the operation you want to perform and click Next to continue."
  LangString older ${LANGID} "older"
  LangString olderOrUnknownVersionInstalled ${LANGID} "An $R4 version of ${PRODUCTNAME} is installed on your system. It's recommended that you uninstall the current version before installing. Select the operation you want to perform and click Next to continue."
  LangString silentDowngrades ${LANGID} "Downgrades are disabled for this installer, can't proceed with the silent installer, please use the graphical interface installer instead.$\n"
  LangString unableToUninstall ${LANGID} "Unable to uninstall!"
  LangString uninstallApp ${LANGID} "Uninstall ${PRODUCTNAME}"
  LangString uninstallBeforeInstalling ${LANGID} "Uninstall before installing"
  LangString unknown ${LANGID} "unknown"
!macroend

!insertmacro RynthVXPackagerMessagesFallback ${LANG_HINDI}
!insertmacro RynthVXPackagerMessagesFallback ${LANG_PORTUGUESE}
!insertmacro RynthVXPackagerMessagesFallback ${LANG_RUSSIAN}
!insertmacro RynthVXPackagerMessagesFallback ${LANG_GERMAN}
!insertmacro RynthVXPackagerMessagesFallback ${LANG_INDONESIAN}
!insertmacro RynthVXPackagerMessagesFallback ${LANG_ITALIAN}
!insertmacro RynthVXPackagerMessagesFallback ${LANG_VIETNAMESE}
!insertmacro RynthVXPackagerMessagesFallback ${LANG_THAI}
!insertmacro RynthVXPackagerMessagesFallback ${LANG_POLISH}
!insertmacro RynthVXPackagerMessagesFallback ${LANG_BENGALI}
!insertmacro RynthVXPackagerMessagesFallback ${LANG_URDU}
