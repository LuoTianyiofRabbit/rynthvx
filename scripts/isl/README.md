# Inno Setup language files

These are the 21 non-English language files referenced by `scripts/rynthvx.iss`
(`English` uses the compiler's built-in `Default.isl`). They were taken verbatim
from the Inno Setup source tree at tag `is-6_7_3`:

- `Files/Languages/*.isl` (official translations):
  Arabic, BrazilianPortuguese, Dutch, French, German, Italian, Japanese,
  Korean, Polish, Portuguese, Russian, Spanish, Thai, Turkish
- `Files/Languages/Unofficial/*` (unofficial translations shipped by Inno Setup):
  ChineseSimplified.isl, ChineseTraditional.isl, Indonesian.isl, Urdu.isl,
  Vietnamese.isl, Hindi.islu, Bengali.islu

Source: https://github.com/jrsoftware/issrc/tree/is-6_7_3/Files/Languages

Inno Setup language files are distributed under the Inno Setup license (see the
header comments in each file for the translator credits). `Hindi.islu` and
`Bengali.islu` are old unofficial translations (5.5.3+ format); Inno Setup fills
any messages they do not cover from `Default.isl`.

All files here are normalized to **UTF-8 with BOM**, matching the repository
requirement for Inno Setup scripts. Inno Setup 6.3+ accepts UTF-8 with or without
a BOM; the BOM keeps older editors and Git checkouts from mangling the
non-ASCII strings.

To update: replace the files from a newer Inno Setup release and keep the same
filenames. `scripts/rynthvx.iss` references them by these exact names.
