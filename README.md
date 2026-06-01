# codex-book-to-skill

Codex adaptation of
[virgiliojr94/book-to-skill](https://github.com/virgiliojr94/book-to-skill).

This repository turns a local book or document into a reusable Codex skill. The
extractor reads the source document into plain text and metadata; Codex then
uses that grounded material to generate a compact skill with chapter files and
reference notes.

## What this version changes

- Uses PowerShell 7.6 commands for Windows/Codex workflows.
- Defaults generated skills to `C:\Users\radaw\.codex\skills`.
- Installs optional Python dependencies into local `.vendor`, not global Python.
- Keeps the workflow semi-automatic: scripts extract text; Codex performs the
  judgment-heavy analysis and skill writing.
- Includes small synthetic fixtures for tests. Do not commit real books or
  generated copyrighted content.

## Repository layout

```text
codex-book-to-skill/
  SKILL.md
  README.md
  LICENSE.md
  scripts/
    extract.py
    install-deps.ps1
    run-extract.ps1
  fixtures/
    sample.md
    sample.html
  tests/
    test_codex_extract.py
```

## Quick start

Run extraction on a Markdown file:

```powershell
pwsh -NoLogo -File .\scripts\run-extract.ps1 `
  -Path .\fixtures\sample.md `
  -Mode text `
  -WorkDir "$env:TEMP\book_skill_work" `
  -InstallMissing no
```

Read the generated metadata:

```powershell
Get-Content "$env:TEMP\book_skill_work\metadata.json"
```

Install optional dependencies into `.vendor`:

```powershell
pwsh -NoLogo -File .\scripts\install-deps.ps1 -For epub
```

Supported dependency groups: `pdf-text`, `pdf-technical`, `epub`, `docx`,
`html`, `rtf`, and `all`.

## Install as a Codex skill

Copy this repository's skill files to:

```text
C:\Users\radaw\.codex\skills\book-to-skill
```

The installed directory should contain `SKILL.md` and `scripts/`.

## Test

```powershell
py -3.12 -m unittest tests.test_codex_extract -v
```

Expected result:

```text
Ran 3 tests

OK
```

## Copyright note

Use this for personal study, private reference, and internal documents you have
rights to process. Do not publish source books, full extracted text, or generated
skills that copy substantial copyrighted passages.

## License

MIT. This adaptation is based on the upstream MIT-licensed
`virgiliojr94/book-to-skill` project.
