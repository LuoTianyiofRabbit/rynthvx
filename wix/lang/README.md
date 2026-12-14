# NSIS language packs not shipped with the cargo-packager toolchain

`cargo-packager` downloads NSIS **3.09** into its own tool cache at package time
and uses that toolchain's `Contrib/Language files/`. That set has **no Bengali
and no Urdu** (neither does upstream `nsis-dev/nsis`; see the notes below), so
`!insertmacro MUI_LANGUAGE "Bengali"` / `"Urdu"` cannot work — `LoadLanguageFile`
would fail and the installer would not compile.

This folder provides those two languages out of band, wired up in
`wix/installer-custom.nsi` with `MUI_LANGUAGEEX` (the NSIS-supported way to load
a language from a directory other than `${NSISDIR}\Contrib\Language files`).

| file | language id | notes |
| --- | --- | --- |
| `Bengali.nlf` / `Bengali.nsh` | 1093 (bn-IN) | Unicode, codepage 1200 |
| `Urdu.nlf` / `Urdu.nsh` | 1056 (ur-PK) | RTL, codepage 1256 (file itself is UTF-8+BOM) |

## Provenance

Both pairs come from the **NSIS Portable** distribution maintained by
PortableApps.com (which ships additional translations that were never merged
into NSIS itself), mirrored at
`pydeployment/pydeployment` → `src/pydeployment/windows/NSISPortable/App/NSIS/Contrib/Language files/`
(<https://github.com/pydeployment/pydeployment>).

Their headers credit *John T. Haller* and are marked **machine translated**.
They are the only public Bengali/Urdu NSIS language files; treat the wording as
a starting point, not as reviewed copy.

Upstream status for reference:

- `nsis-dev/nsis@master/Contrib/Language files` (~75 languages) has no
  `Bengali.*` and no `Urdu.*`.
- Bengali exists as an **unmerged** patch: <https://sourceforge.net/p/nsis/patches/305/>
  ("these were included in NSIS Portable 3.08.0.2 but never submitted to the
  subversion repository").
- Urdu only ships in the PortableApps fork (NSIS Portable 3.08.0.4 release notes:
  "adds our own translations for Myanmar (Burmese), Punjabi, and Urdu").

NSIS language files are distributed under the NSIS license (zlib/libpng); the
translation text is contributed by the authors named in each file header.

## Removing them

Delete the four files above, then in `wix/installer-custom.nsi` remove the two
`!insertmacro MUI_LANGUAGEEX ...` lines. Nothing else references this folder.
