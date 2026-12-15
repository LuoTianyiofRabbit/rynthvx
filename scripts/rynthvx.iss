; ===========================================================================
; RynthVX Windows installer - Inno Setup script
;
; Build with scripts\build_installer.ps1, or directly:
;   iscc /Qp /DMyAppVersion=1.1.0 /DCommitHash=abc1234 scripts\rynthvx.iss
;   (CommitHash defaults to "local" when not supplied)
;
; Output: dist\rynthvx-<version>-<commit>-x64-setup.exe
;   (OutputBaseFilename = rynthvx-{#MyAppVersion}-{#CommitHash}-x64-setup)
;
; Requires Inno Setup 6.6 or newer (WizardStyle=modern dynamic).
;
; What gets installed
;   - rynthvx.exe and rynthvx-synth.exe -> the application folder
;   - optional VST3 / ARA2 plugin bundles:
;       * VST3 bundle (RynthVX Plugin.vst3) -> the VST3 folder:
;           administrative install mode ("Install for all users"):
;               C:\Program Files\Common Files\VST3
;           non-administrative install mode (default, "Only for me"):
;               %LOCALAPPDATA%\Programs\Common\VST3
;       * ARA2 bundle (RynthVX ARA.vst3) -> BOTH the VST3 folder above and the
;         ARA folder (DAWs look for ARA Region FX plugins there):
;           administrative install mode:
;               C:\Program Files\Common Files\ARA
;           non-administrative install mode:
;               %LOCALAPPDATA%\Programs\Common\ARA
;     The default mode needs no Administrator rights (PrivilegesRequired=lowest);
;     the user opts into the all-users mode from the startup dialog.
;   - user settings and resources in %LOCALAPPDATA%\RynthVX and
;     %LOCALAPPDATA%\RynthV are never written or deleted by setup/uninstall.
;
; 22 UI languages: English (default), Simplified/Traditional Chinese, Spanish,
; Hindi, Arabic, Bengali, Portuguese, Brazilian Portuguese, Russian, Japanese,
; German, French, Urdu, Indonesian, Italian, Korean, Turkish, Vietnamese, Thai,
; Polish, Dutch. Language files live in scripts\isl (see scripts\isl\README.md).
; ===========================================================================

#ifndef MyAppVersion
  #define MyAppVersion "1.1.0"
#endif

#ifndef MyAppName
  #define MyAppName "RynthVX"
#endif

#ifndef CommitHash
  #define CommitHash "local"
#endif

[Setup]
AppId=RynthVX
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppVerName={#MyAppName} {#MyAppVersion}
AppPublisher=ItsPoofy
AppPublisherURL=https://github.com/ItsPoofy/rynthvx
AppSupportURL=https://github.com/LuoTianyiofRabbit/rynthvx/issues
AppUpdatesURL=https://github.com/LuoTianyiofRabbit/rynthvx/releases
VersionInfoCompany=ItsPoofy
VersionInfoDescription=RynthVX Setup
VersionInfoProductName={#MyAppName}
VersionInfoVersion={#MyAppVersion}
DefaultDirName={autopf}\{#MyAppName}
DefaultGroupName={#MyAppName}
DisableProgramGroupPage=auto
DisableWelcomePage=no
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
WizardStyle=modern dynamic
Compression=lzma2/ultra64
SolidCompression=yes
OutputDir=..\dist
OutputBaseFilename=rynthvx-{#MyAppVersion}-{#CommitHash}-x64-setup
SetupIconFile=..\assets\branding\app-icon.ico
UninstallDisplayIcon={app}\rynthvx.exe
UninstallDisplayName={#MyAppName}
LicenseFile=License.rtf
MinVersion=10.0
ShowLanguageDialog=yes

[Languages]
; The first entry is the fallback when the system language matches none of
; the others. Keep the internal names in sync with the [CustomMessages]
; prefixes below.
Name: "english"; MessagesFile: "compiler:Default.isl"
Name: "simpchinese"; MessagesFile: "isl\ChineseSimplified.isl"
Name: "tradchinese"; MessagesFile: "isl\ChineseTraditional.isl"
Name: "spanish"; MessagesFile: "isl\Spanish.isl"
Name: "hindi"; MessagesFile: "isl\Hindi.islu"
Name: "arabic"; MessagesFile: "isl\Arabic.isl"
Name: "bengali"; MessagesFile: "isl\Bengali.islu"
Name: "portuguese"; MessagesFile: "isl\Portuguese.isl"
Name: "portuguesebr"; MessagesFile: "isl\BrazilianPortuguese.isl"
Name: "russian"; MessagesFile: "isl\Russian.isl"
Name: "japanese"; MessagesFile: "isl\Japanese.isl"
Name: "german"; MessagesFile: "isl\German.isl"
Name: "french"; MessagesFile: "isl\French.isl"
Name: "urdu"; MessagesFile: "isl\Urdu.isl"
Name: "indonesian"; MessagesFile: "isl\Indonesian.isl"
Name: "italian"; MessagesFile: "isl\Italian.isl"
Name: "korean"; MessagesFile: "isl\Korean.isl"
Name: "turkish"; MessagesFile: "isl\Turkish.isl"
Name: "vietnamese"; MessagesFile: "isl\Vietnamese.isl"
Name: "thai"; MessagesFile: "isl\Thai.isl"
Name: "polish"; MessagesFile: "isl\Polish.isl"
Name: "dutch"; MessagesFile: "isl\Dutch.isl"

[Types]
Name: "full"; Description: "{cm:TypeFull}"
Name: "custom"; Description: "{cm:TypeCustom}"; Flags: iscustom

[Components]
; Both plugin bundles are installed by the default "full" type and can be
; unchecked individually after choosing "custom" (or directly).
Name: "vst3"; Description: "{cm:PluginVst3}"; Types: full
Name: "ara"; Description: "{cm:PluginAra2}"; Types: full

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Files]
Source: "..\target\release\rynthvx.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\target\release\rynthvx-synth.exe"; DestDir: "{app}"; Flags: ignoreversion
; VST3 / ARA2 bundles are directory trees; recursesubdirs/createallsubdirs
; preserves Contents\x86_64-win, Contents\Resources, desktop.ini and so on.
; GetVst3Dir / GetAraDir (below) pick the machine-wide or per-user folders.
Source: "..\target\vst3\RynthVX Plugin.vst3\*"; DestDir: "{code:GetVst3Dir}\RynthVX Plugin.vst3"; Components: vst3; Flags: ignoreversion recursesubdirs createallsubdirs
; The ARA2 bundle also goes into the ARA folder: DAWs discover ARA plugins
; (Region FX / Event FX) there. In the VST3 folder alone it is only seen as a
; regular VST3 plugin, which makes ARA initialization fail.
Source: "..\target\vst3\RynthVX ARA.vst3\*"; DestDir: "{code:GetVst3Dir}\RynthVX ARA.vst3"; Components: ara; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "..\target\vst3\RynthVX ARA.vst3\*"; DestDir: "{code:GetAraDir}\RynthVX ARA.vst3"; Components: ara; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\{#MyAppName}"; Filename: "{app}\rynthvx.exe"; WorkingDir: "{app}"
Name: "{group}\{cm:UninstallProgram,{#MyAppName}}"; Filename: "{uninstallexe}"
Name: "{autodesktop}\{#MyAppName}"; Filename: "{app}\rynthvx.exe"; WorkingDir: "{app}"; Tasks: desktopicon

[Run]
Filename: "{app}\rynthvx.exe"; Description: "{cm:LaunchProgram,{#MyAppName}}"; Flags: nowait postinstall skipifsilent

; No [UninstallDelete] / [UninstallRun] entries on purpose: the uninstaller
; removes the files it installed (including the plugin bundles, from both the
; VST3 and ARA folders) and must leave %LOCALAPPDATA%\RynthVX (settings) and
; %LOCALAPPDATA%\RynthV (resources) alone.

[CustomMessages]
PluginVst3=VST3 instrument (RynthVX Plugin.vst3)
simpchinese.PluginVst3=VST3 乐器插件（RynthVX Plugin.vst3）
tradchinese.PluginVst3=VST3 樂器外掛（RynthVX Plugin.vst3）
spanish.PluginVst3=Instrumento VST3 (RynthVX Plugin.vst3)
hindi.PluginVst3=VST3 वाद्य (RynthVX Plugin.vst3)
arabic.PluginVst3=آلة VST3 (RynthVX Plugin.vst3)
bengali.PluginVst3=VST3 যন্ত্র (RynthVX Plugin.vst3)
portuguese.PluginVst3=Instrumento VST3 (RynthVX Plugin.vst3)
portuguesebr.PluginVst3=Instrumento VST3 (RynthVX Plugin.vst3)
russian.PluginVst3=Инструмент VST3 (RynthVX Plugin.vst3)
japanese.PluginVst3=VST3 インストゥルメント (RynthVX Plugin.vst3)
german.PluginVst3=VST3-Instrument (RynthVX Plugin.vst3)
french.PluginVst3=Instrument VST3 (RynthVX Plugin.vst3)
urdu.PluginVst3=VST3 ساز (RynthVX Plugin.vst3)
indonesian.PluginVst3=Instrumen VST3 (RynthVX Plugin.vst3)
italian.PluginVst3=Strumento VST3 (RynthVX Plugin.vst3)
korean.PluginVst3=VST3 악기 (RynthVX Plugin.vst3)
turkish.PluginVst3=VST3 enstrümanı (RynthVX Plugin.vst3)
vietnamese.PluginVst3=Nhạc cụ VST3 (RynthVX Plugin.vst3)
thai.PluginVst3=เครื่องดนตรี VST3 (RynthVX Plugin.vst3)
polish.PluginVst3=Instrument VST3 (RynthVX Plugin.vst3)
dutch.PluginVst3=VST3-instrument (RynthVX Plugin.vst3)

PluginAra2=ARA2 audio plugin (RynthVX ARA.vst3)
simpchinese.PluginAra2=ARA2 音频插件（RynthVX ARA.vst3）
tradchinese.PluginAra2=ARA2 音訊外掛（RynthVX ARA.vst3）
spanish.PluginAra2=Plugin de audio ARA2 (RynthVX ARA.vst3)
hindi.PluginAra2=ARA2 ऑडियो प्लगइन (RynthVX ARA.vst3)
arabic.PluginAra2=مكوّن صوتي ARA2 (RynthVX ARA.vst3)
bengali.PluginAra2=ARA2 অডিও প্লাগইন (RynthVX ARA.vst3)
portuguese.PluginAra2=Plugin de áudio ARA2 (RynthVX ARA.vst3)
portuguesebr.PluginAra2=Plugin de áudio ARA2 (RynthVX ARA.vst3)
russian.PluginAra2=Аудиоплагин ARA2 (RynthVX ARA.vst3)
japanese.PluginAra2=ARA2 オーディオプラグイン (RynthVX ARA.vst3)
german.PluginAra2=ARA2-Audio-Plugin (RynthVX ARA.vst3)
french.PluginAra2=Plugin audio ARA2 (RynthVX ARA.vst3)
urdu.PluginAra2=ARA2 آڈیو پلگ اِن (RynthVX ARA.vst3)
indonesian.PluginAra2=Plugin audio ARA2 (RynthVX ARA.vst3)
italian.PluginAra2=Plugin audio ARA2 (RynthVX ARA.vst3)
korean.PluginAra2=ARA2 오디오 플러그인 (RynthVX ARA.vst3)
turkish.PluginAra2=ARA2 ses eklentisi (RynthVX ARA.vst3)
vietnamese.PluginAra2=Plugin âm thanh ARA2 (RynthVX ARA.vst3)
thai.PluginAra2=ปลั๊กอินเสียง ARA2 (RynthVX ARA.vst3)
polish.PluginAra2=Wtyczka audio ARA2 (RynthVX ARA.vst3)
dutch.PluginAra2=ARA2-audioplugin (RynthVX ARA.vst3)

TypeFull=Full installation
simpchinese.TypeFull=完整安装
tradchinese.TypeFull=完整安裝
spanish.TypeFull=Instalación completa
hindi.TypeFull=पूर्ण स्थापना
arabic.TypeFull=التثبيت الكامل
bengali.TypeFull=সম্পূর্ণ ইনস্টলেশন
portuguese.TypeFull=Instalação completa
portuguesebr.TypeFull=Instalação completa
russian.TypeFull=Полная установка
japanese.TypeFull=完全インストール
german.TypeFull=Vollständige Installation
french.TypeFull=Installation complète
urdu.TypeFull=مکمل انسٹالیشن
indonesian.TypeFull=Instalasi lengkap
italian.TypeFull=Installazione completa
korean.TypeFull=전체 설치
turkish.TypeFull=Tam kurulum
vietnamese.TypeFull=Cài đặt đầy đủ
thai.TypeFull=การติดตั้งแบบเต็ม
polish.TypeFull=Pełna instalacja
dutch.TypeFull=Volledige installatie

TypeCustom=Custom installation
simpchinese.TypeCustom=自定义安装
tradchinese.TypeCustom=自訂安裝
spanish.TypeCustom=Instalación personalizada
hindi.TypeCustom=कस्टम स्थापना
arabic.TypeCustom=تثبيت مخصص
bengali.TypeCustom=কাস্টম ইনস্টলেশন
portuguese.TypeCustom=Instalação personalizada
portuguesebr.TypeCustom=Instalação personalizada
russian.TypeCustom=Выборочная установка
japanese.TypeCustom=カスタムインストール
german.TypeCustom=Benutzerdefinierte Installation
french.TypeCustom=Installation personnalisée
urdu.TypeCustom=حسب ضرورت انسٹالیشن
indonesian.TypeCustom=Instalasi kustom
italian.TypeCustom=Installazione personalizzata
korean.TypeCustom=사용자 지정 설치
turkish.TypeCustom=Özel kurulum
vietnamese.TypeCustom=Cài đặt tùy chỉnh
thai.TypeCustom=การติดตั้งแบบกำหนดเอง
polish.TypeCustom=Instalacja niestandardowa
dutch.TypeCustom=Aangepaste installatie

[Code]
function GetVst3Dir(Param: String): String;
begin
  { Administrative install mode ("all users"): write to the machine-wide
    VST3 folder, which is writable because Setup is elevated in this mode.
    Non-administrative mode (the default, "only for me"): write to the
    per-user VST3 folder, which needs no elevation at all. }
  if IsAdminInstallMode then
    Result := ExpandConstant('{commoncf64}\VST3')
  else
    Result := ExpandConstant('{usercf}\VST3');
end;

function GetAraDir(Param: String): String;
begin
  { Administrative install mode ("all users"): write to the machine-wide
    ARA folder, which is writable because Setup is elevated in this mode.
    Non-administrative mode (the default, "only for me"): write to the
    per-user ARA folder, which needs no elevation at all. }
  if IsAdminInstallMode then
    Result := ExpandConstant('{commoncf64}\ARA')
  else
    Result := ExpandConstant('{usercf}\ARA');
end;
