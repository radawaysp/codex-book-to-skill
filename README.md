# codex-book-to-skill

Multi-profile adaptation of
[virgiliojr94/book-to-skill](https://github.com/virgiliojr94/book-to-skill).

This repository converts a local book or document into a reusable agent skill.
Scripts extract text and metadata; the agent performs the judgment-heavy work:
structure analysis, chapter synthesis, glossary extraction, patterns, and a
compact master `SKILL.md`.

## Profile Selection

| Profile | Use when | Skill file |
| --- | --- | --- |
| Codex | You want the Windows/PowerShell/Codex workflow | `profiles/codex/SKILL.md` or root `SKILL.md` |
| Claude/Amp | You want the upstream Claude Code or Amp workflow | `profiles/claude-amp/SKILL.md` |

The root `SKILL.md` is the Codex profile so it can be installed directly into
Codex.

## What the Codex profile includes

- Full Conversion, Analyze Only, and Generate from Prior Analysis modes.
- Step 0-10 workflow migrated from the upstream skill.
- PowerShell 7.6 command examples.
- Default Codex install root: `C:\Users\radaw\.codex\skills`.
- Local `.vendor` dependency installation instead of global `pip install`.
- Support for PDF, EPUB, DOCX, TXT, Markdown, HTML, RTF, MOBI/AZW/AZW3.

## Repository layout

```text
codex-book-to-skill/
  SKILL.md                         # Codex default profile
  profiles/
    codex/SKILL.md                 # Full Codex workflow
    claude-amp/SKILL.md            # Preserved upstream workflow
  scripts/
    extract.py
    run-extract.ps1
    install-deps.ps1
    install-skill.ps1
    validate-skill.ps1
  fixtures/
    sample.md
    sample.html
  tests/
    test_codex_extract.py
```

## Install for Codex

From the repository root:

```powershell
pwsh -NoLogo -File .\scripts\install-skill.ps1 -Profile codex -Backup
```

This installs to:

```text
C:\Users\radaw\.codex\skills\book-to-skill
```

To install to a temporary or custom directory:

```powershell
pwsh -NoLogo -File .\scripts\install-skill.ps1 `
  -Profile codex `
  -Destination "$env:TEMP\book-to-skill-test" `
  -Backup
```

## Install for Claude/Amp

Use the preserved upstream profile:

```powershell
pwsh -NoLogo -File .\scripts\install-skill.ps1 `
  -Profile claude-amp `
  -Destination "$env:USERPROFILE\.claude\skills\book-to-skill" `
  -Backup
```

## Extract a sample document

```powershell
pwsh -NoLogo -File .\scripts\run-extract.ps1 `
  -Path .\fixtures\sample.md `
  -Mode text `
  -WorkDir "$env:TEMP\book_skill_work" `
  -InstallMissing no
```

The extractor writes:

```text
<workdir>\full_text.txt
<workdir>\metadata.json
```

## Optional dependencies

Dependencies install into `.vendor`:

```powershell
pwsh -NoLogo -File .\scripts\install-deps.ps1 -For epub
```

Groups: `pdf-text`, `pdf-technical`, `epub`, `docx`, `html`, `rtf`, `all`.

## Validate and test

```powershell
py -3.12 -m unittest tests.test_codex_extract -v
pwsh -NoLogo -File .\scripts\validate-skill.ps1 -Path .
```

## Copyright safety

Do not commit real source books, extracted full text, generated copyrighted
skills, PDFs, EPUBs, DOCX files, or long verbatim excerpts. Fixtures in this
repository are synthetic.

## License

MIT. This adaptation is based on the upstream MIT-licensed
`virgiliojr94/book-to-skill` project.
