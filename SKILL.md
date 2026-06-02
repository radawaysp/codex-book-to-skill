---
name: book-to-skill
description: Use when converting a local book or document into a reusable Codex skill for study, chapter lookup, source-grounded reference, or applying frameworks from a document while working.
argument-hint: <path-to-document> [skill-name-slug]
---

# Book-to-Skill Converter for Codex

Transform written knowledge into actionable Codex skills by extracting structure,
not by dumping raw source text.

## Philosophy

Books and long documents contain frameworks, principles, techniques, and
anti-patterns. This skill turns those into a reusable local skill with a compact
master `SKILL.md` and on-demand reference files.

Preserve the author's exact framework names. Write in practitioner voice:
"Use X when Y", not "the book explains X." Keep generated files dense and
copyright-safe.

## Modes of Operation

### 1. Full Conversion

Trigger: the user provides a supported document path without special
instructions.

Action: run Steps 0-10. Output a complete Codex skill with `SKILL.md`,
`chapters/`, `glossary.md`, `patterns.md`, and `cheatsheet.md`.

### 2. Analyze Only

Trigger: the user says "analyze", "just extract", "review before generating",
or similar.

Action: run Steps 0-3, then stop with an extraction report. Do not create skill
files.

### 3. Generate from Prior Analysis

Trigger: the user provides analysis notes or a previous extraction report.

Action: skip extraction and structure analysis when the notes are sufficient,
then run Steps 4-10 using the provided analysis.

## Codex Locations

Default generated skill root:

```powershell
$SkillsHome = Join-Path $env:USERPROFILE ".codex\skills"
```

Generated skills should go to:

```text
C:\Users\radaw\.codex\skills\<skill-name>
```

This converter's installed helper scripts are expected at:

```text
C:\Users\radaw\.codex\skills\book-to-skill\scripts
```

When running from a repository checkout, the helper scripts are under
`.\scripts`.

## Step 0 - Out-of-scope Check

If the first argument is not a path to a supported document file, stop and say:

```text
book-to-skill requires a supported document path.
Usage: book-to-skill C:\path\to\book.pdf [skill-name]
Supported formats: .pdf, .epub, .docx, .txt, .md, .markdown, .rst, .adoc,
.asciidoc, .html, .htm, .rtf, .mobi, .azw, .azw3.
```

Treat the first argument as `BOOK_PATH` and the optional second argument as
`SKILL_NAME`.

## Step 1 - Validate Input

Use PowerShell:

```powershell
$BookPath = "C:\path\to\document.pdf"
$Supported = @(
  ".pdf", ".epub", ".docx", ".txt", ".md", ".markdown", ".rst",
  ".adoc", ".asciidoc", ".html", ".htm", ".rtf", ".mobi", ".azw", ".azw3"
)

if (-not (Test-Path -LiteralPath $BookPath)) {
  throw "File not found: $BookPath"
}

$Extension = [System.IO.Path]::GetExtension($BookPath).ToLowerInvariant()
if ($Supported -notcontains $Extension) {
  throw "Unsupported format: $Extension"
}
```

If extension detection is ambiguous, rely on `scripts/extract.py`, which also
sniffs PDF and ZIP-based EPUB/DOCX magic bytes.

## Step 1.5 - Identify Book Type

Ask the user what kind of source it is:

- `technical`: code blocks, tables, formulas, diagrams, architecture, academic
  or reference content
- `text`: mostly prose
- `not sure`: use `text`

Set `BOOK_TYPE`:

```text
technical -> technical
text -> text
not sure -> text
```

If `technical`, tell the user Docling may be used for structure-aware PDF
extraction and can take several minutes. If `text`, tell them the fast extractor
chain will be used.

## Step 2 - Extract Text

Find the skill root:

```powershell
$SkillRoot = Join-Path $env:USERPROFILE ".codex\skills\book-to-skill"
if (-not (Test-Path -LiteralPath (Join-Path $SkillRoot "scripts\run-extract.ps1"))) {
  $SkillRoot = (Get-Location).Path
}
```

Run extraction:

```powershell
$WorkDir = Join-Path ([System.IO.Path]::GetTempPath()) "book_skill_work"
pwsh -NoLogo -File (Join-Path $SkillRoot "scripts\run-extract.ps1") `
  -Path $BookPath `
  -Mode $BookType `
  -WorkDir $WorkDir `
  -InstallMissing no
```

If optional dependencies are missing, offer local vendor installation only:

```powershell
pwsh -NoLogo -File (Join-Path $SkillRoot "scripts\install-deps.ps1") -For epub
```

Use these dependency groups:

| Source need | Install group |
| --- | --- |
| PDF text fallback | `pdf-text` |
| Technical PDF / Docling | `pdf-technical` |
| EPUB | `epub` |
| DOCX | `docx` |
| HTML | `html` |
| RTF | `rtf` |
| Everything | `all` |

Never install dependencies globally unless the user explicitly asks.

The extractor writes:

```text
<workdir>\full_text.txt
<workdir>\metadata.json
```

## Step 2.5 - Pre-flight Estimate

Read `<workdir>\metadata.json` and report before generation:

```text
Source: <filename> (<format>)
Pages/spine items/sections: <N>
Words: <N>
Source tokens: ~<N>K
Extraction method: <method>
Workdir: <path>

Estimated generation:
- Input: source tokens plus chapter prompts
- Output: SKILL.md + chapter files + glossary + patterns + cheatsheet
- Time: depends on source size and selected model

Files to generate:
- SKILL.md
- chapters/chNN-*.md
- glossary.md
- patterns.md
- cheatsheet.md
```

Do not quote model prices unless current official prices have been checked.
Wait for the user to confirm before generating files. If they say "analyze
only", switch to Mode 2.

## Step 2.6 - REPL-style Access for Large Books

For sources over about 50k estimated tokens, do not load the whole
`full_text.txt` into context. Use targeted probes:

```powershell
$FullText = Join-Path $WorkDir "full_text.txt"
(Get-Content -LiteralPath $FullText -Raw).Split(" ").Count
Select-String -LiteralPath $FullText -Pattern "^\s*(Chapter|CHAPTER)\s+\d+" |
  Select-Object -First 40
Get-Content -LiteralPath $FullText | Select-Object -Skip 100 -First 200
Select-String -LiteralPath $FullText -Pattern "westrum|dora" -CaseSensitive:$false
```

Use targeted slices for structure analysis, chapter summaries, glossary, and
pattern extraction.

## Step 3 - Analyze Book Structure

Read the first section of `full_text.txt` and the table of contents when
present. Identify:

- title and author candidates
- chapter or major section structure
- core themes and domain
- named frameworks, principles, techniques, and anti-patterns
- likely skill name options

If Mode 2 is active, stop with:

```markdown
## Extraction Report - <Title>

### Author's Core Frameworks
- **<Framework Name>**: <what it is and when to apply>

### Key Principles
- <Principle>: <actionable rule>

### Techniques & Methods
- <Technique>: <step-by-step or how-to>

### Anti-patterns
- <What to avoid>: <why>

### Suggested Skill Name
`<author-or-title-concept>`

### Chapters Detected
| # | Title | Main Frameworks |
|---|-------|-----------------|
```

## Step 4 - Ask Purpose

For Full Conversion, ask what the skill should help with:

- apply the author's frameworks while working
- think with the author's mental models
- reference chapters and concepts
- all of the above

Use the answer to weight the generated master `SKILL.md`.

## Step 5 - Determine Skill Name

If `SKILL_NAME` was supplied, use it after validating it contains only
lowercase letters, numbers, and hyphens.

Otherwise propose two slugs:

- author-concept: `cialdini-influence`
- title-based: `designing-data-intensive-apps`

Default to author-concept when the source has a strong methodology identity.

Choose the destination:

```powershell
$SkillsHome = Join-Path $env:USERPROFILE ".codex\skills"
$GeneratedSkillRoot = Join-Path $SkillsHome $SkillName
```

If the destination exists, ask before overwriting or choose a `-2` suffix.

## Step 6 - Create Skill Structure

Create:

```powershell
New-Item -ItemType Directory -Force -Path $GeneratedSkillRoot | Out-Null
New-Item -ItemType Directory -Force -Path (Join-Path $GeneratedSkillRoot "chapters") | Out-Null
```

Do not copy the original book, extracted full text, PDF, EPUB, DOCX, or other
copyrighted source material into the generated skill.

## Step 7 - Generate Chapter Summaries

For each chapter or major section, create:

```text
chapters\chNN-<slug>.md
```

Keep each file dense, normally 800-1200 tokens.

Template:

```markdown
# Chapter N: <Full Title>

## Core Idea
<1-2 sentences: the most important thing this chapter teaches>

## Frameworks Introduced
- **<Framework Name>**: <exact formulation>
  - When to use: <specific situation>
  - How: <steps or criteria>

## Key Concepts
- **<Term>**: <precise definition>

## Mental Models
- Use <model> when <situation>.

## Anti-patterns
- **<What to avoid>**: <why it fails>

## Code Examples
<Technical sources only. Keep excerpts short and necessary.>

## Reference Tables
<Technical sources only. Recreate compact decision tables when useful.>

## Key Takeaways
1. <Actionable insight>
2. <Actionable insight>
3. <Actionable insight>

## Connects To
- **Ch N**: <why this chapter relates>
```

## Step 8 - Generate Supporting Files

Create:

- `glossary.md`: alphabetized significant terms, max about 1500 tokens
- `patterns.md`: concrete techniques, algorithms, methods, max about 2000 tokens
- `cheatsheet.md`: decision tables and quick-reference rules, max about 1000 tokens

Use concise markdown. Do not reproduce long source passages.

## Step 9 - Generate Master SKILL.md

Keep the generated master `SKILL.md` under about 4000 tokens and front-load the
most important frameworks.

Template:

```markdown
---
name: <skill-name>
description: Use when applying or referencing concepts from "<Full Title>" by <Author>, including <3-6 concrete topics>.
argument-hint: [topic, framework name, or chapter number]
---

# <Full Title>

Author: <Author> | Pages/Sections: ~<N> | Chapters: <N> | Generated: <YYYY-MM-DD>

## How to Use This Skill

- Without arguments: load core frameworks.
- With a topic: read the relevant chapter before answering.
- With `ch05`: load that chapter.
- Ask "what chapters do you have?" to browse the index.

## Core Frameworks & Mental Models
<Most useful named frameworks and principles.>

## Chapter Index

| # | Title | Key Frameworks |
|---|-------|----------------|
| [ch01](chapters/ch01-<slug>.md) | <Title> | <frameworks> |

## Topic Index

- **<Term>** -> ch<N>

## Supporting Files

- [glossary.md](glossary.md)
- [patterns.md](patterns.md)
- [cheatsheet.md](cheatsheet.md)

## Scope & Limits

This skill covers the source document only. For implementation work, combine it
with project-specific context.
```

## Step 10 - Cleanup and Report

Remove only the temporary work directory when it is no longer needed:

```powershell
Remove-Item -LiteralPath $WorkDir -Recurse -Force -ErrorAction SilentlyContinue
```

Report:

```text
Skill created: <path>
Book: <title> - <author>
Files:
- SKILL.md
- chapters/<N> files
- glossary.md
- patterns.md
- cheatsheet.md
```

## Quality Rules

- Extract structure, not chapter recaps.
- Preserve exact framework names.
- Use practitioner voice.
- Keep files dense and on demand.
- Topic index must point to existing chapter files.
- Do not copy long copyrighted passages.
- Do not publish real source documents or full extracted text.
- Verify generated markdown links before completion.

## Final Verification

Before reporting completion:

```powershell
Get-ChildItem -LiteralPath $GeneratedSkillRoot -Recurse -File |
  Select-Object FullName, Length
```

Check:

- `SKILL.md` has valid frontmatter.
- Chapter links point to existing files.
- `glossary.md`, `patterns.md`, and `cheatsheet.md` exist.
- No source book file was copied.
- No long copyrighted passages were copied verbatim.
