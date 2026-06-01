---
name: book-to-skill
description: Use when converting a local book or document into a Codex skill for repeated reference, study, chapter lookup, or applying frameworks from a source document while working.
argument-hint: <path-to-document> [skill-name-slug]
---

# Book to Skill for Codex

Turn one local document into a Codex skill that can be loaded on demand. This is
not a RAG system and not a raw-text dump. The output should be a compact skill
with a core `SKILL.md`, chapter files, and small reference files.

## Supported Inputs

- PDF: `.pdf`
- Ebooks: `.epub`, `.mobi`, `.azw`, `.azw3`
- Office/text: `.docx`, `.txt`, `.md`, `.markdown`, `.rst`, `.adoc`, `.asciidoc`
- Web/rich text: `.html`, `.htm`, `.rtf`

If the user did not provide a path to one of these files, stop and ask for a
supported document path.

## Codex Defaults

- Use PowerShell 7.6 via `pwsh` when practical.
- Generated skills default to `C:\Users\radaw\.codex\skills\<skill-name>`.
- Helper dependencies live in this skill's `.vendor` directory.
- Do not install Python packages globally unless the user explicitly requests it.
- Writing to `C:\Users\radaw\.codex\skills` may require approval.

## Workflow

1. Validate the source file exists and has a supported extension.
2. Ask what kind of document it is:
   - `technical`: code, tables, formulas, diagrams, dense reference material
   - `text`: mostly prose
   - `not sure`: use `text`
3. Extract text with `scripts/run-extract.ps1`.
4. Read `metadata.json` and present a cost/time estimate before generation.
5. Ask what the generated skill should help with:
   - apply frameworks while working
   - think with the author's mental models
   - reference chapters and concepts
   - all of the above
6. Choose a skill name:
   - use the second argument if provided
   - otherwise propose an author-concept slug and a title-based slug
7. Generate the skill directory only after the user confirms.
8. Verify links, file sizes, and copyright limits before reporting completion.

## Extraction Commands

Find this skill root first:

```powershell
$SkillRoot = Join-Path $env:USERPROFILE ".codex\skills\book-to-skill"
if (-not (Test-Path -LiteralPath $SkillRoot)) {
  $SkillRoot = (Get-Location).Path
}
```

Run extraction:

```powershell
$Source = "C:\path\to\book.pdf"
$WorkDir = Join-Path ([System.IO.Path]::GetTempPath()) "book_skill_work"
pwsh -NoLogo -File (Join-Path $SkillRoot "scripts\run-extract.ps1") `
  -Path $Source `
  -Mode text `
  -WorkDir $WorkDir `
  -InstallMissing no
```

For technical PDFs, use `-Mode technical`. If dependencies are missing, do not
fall back to global pip. Offer local installation:

```powershell
pwsh -NoLogo -File (Join-Path $SkillRoot "scripts\install-deps.ps1") -For pdf-technical
```

Other dependency groups:

| Input | Command |
| --- | --- |
| PDF text fallback | `-For pdf-text` |
| PDF technical | `-For pdf-technical` |
| EPUB | `-For epub` |
| DOCX | `-For docx` |
| HTML | `-For html` |
| RTF | `-For rtf` |
| Everything | `-For all` |

## Estimate Before Generation

Read `metadata.json` from the work directory and report:

```text
Source: <filename> (<format>)
Pages/spine/sections: <N>
Words: <N>
Source tokens: ~<N>K
Extraction method: <method>
Workdir: <path>

Planned files:
- SKILL.md
- chapters/chNN-*.md
- glossary.md
- patterns.md
- cheatsheet.md
```

Do not quote current model pricing unless you have checked official current
prices. A token estimate is enough.

## Generated Skill Shape

Create:

```text
<codex-skill-root>\<skill-name>\
  SKILL.md
  chapters\
    ch01-<slug>.md
    ch02-<slug>.md
  glossary.md
  patterns.md
  cheatsheet.md
```

The generated `SKILL.md` must be under about 4000 tokens and front-load the
most useful frameworks. Chapter files should be concise, normally 800-1200
tokens each.

Generated skill frontmatter:

```markdown
---
name: <skill-name>
description: Use when applying or referencing concepts from "<book title>" by <author>, including <3-6 concrete topics>.
argument-hint: [topic, framework name, or chapter number]
---
```

## Chapter File Template

```markdown
# Chapter N: <Full Title>

## Core Idea
<1-2 sentences>

## Frameworks Introduced
- **<Framework Name>**: <exact formulation>
  - When to use: <specific situation>
  - How: <steps or criteria>

## Key Concepts
- **<Term>**: <definition>

## Mental Models
- Use <model> when <situation>.

## Anti-patterns
- **<What to avoid>**: <why it fails>

## Technical References
<Only for technical sources. Keep excerpts short and necessary.>

## Key Takeaways
1. <Actionable insight>
2. <Actionable insight>
3. <Actionable insight>

## Connects To
- **Ch N**: <relationship>
```

## Quality Rules

- Extract structure, not summaries.
- Preserve exact names of frameworks, principles, and methods.
- Use practitioner voice: "Use X when Y."
- Keep chapter files dense and on demand.
- Build a topic index that points to existing chapter files.
- Do not copy long passages from copyrighted books.
- Do not include real source documents in public repositories.
- Verify all generated markdown links before reporting success.

## Final Verification

Before saying the generated skill is complete:

```powershell
Get-ChildItem -LiteralPath $GeneratedSkillRoot -Recurse -File |
  Select-Object FullName, Length
```

Check:

- `SKILL.md` exists and has valid frontmatter.
- Every chapter link in `SKILL.md` points to an existing file.
- `glossary.md`, `patterns.md`, and `cheatsheet.md` exist.
- No real book/PDF/EPUB source file was copied into the generated skill.
- No long copyrighted passages were copied verbatim.
