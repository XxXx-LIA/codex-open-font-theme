---
name: "codex-open-font-theme"
description: "Use when a Windows user wants to install the official open-source Lora, JetBrains Mono, Source Han Serif SC, and Source Han Sans SC fonts for Codex, then generate matching light and dark codex-theme-v1 import codes."
---

# Codex Open Font Theme

Install a bilingual open-source font stack for the current Windows user and generate paired Codex theme import codes.

## Supported environment

- Windows 10 or Windows 11
- PowerShell 5.1 or newer
- Network access to GitHub official repositories and release assets
- No administrator privileges required

Do not use this skill to download Anthropic fonts, SF Mono, or fonts from unofficial mirrors. The source list and licenses are documented in `references/sources-and-licenses.md`.

## Workflow

1. Tell the user that the script downloads about 100 MB and installs fonts for the current Windows user.
2. Run a dry run first:

   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File "<skill-path>\scripts\setup-windows.ps1" -DryRun
   ```

3. Review the reported families, hashes, existing-font conflicts, and download errors.
4. If the dry run succeeds, run the full setup after obtaining any required filesystem or registry approval:

   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File "<skill-path>\scripts\setup-windows.ps1"
   ```

5. Use `-Force` only when the script reports that a managed target filename already exists with different content and the user explicitly wants it replaced.
6. Give the user the generated `codex-theme-light.txt` and `codex-theme-dark.txt` paths. Ask them to paste one code into Codex Settings > Theme > Import.
7. If Codex does not immediately display the fonts, close and reopen Codex.

## Script interface

```powershell
setup-windows.ps1 [-OutputDirectory <path>] [-Force] [-DryRun]
```

- `-OutputDirectory` defaults to `codex-theme-output` under the current directory.
- `-Force` permits replacement of different files at names managed by this skill.
- `-DryRun` downloads and validates source files in a temporary cache, inspects installation state, and validates both themes without modifying the font library or writing theme files.

## Expected typography

```text
UI:   'Lora', 'Source Han Serif SC VF', serif
Code: 'JetBrains Mono', 'Source Han Sans SC VF', monospace
```

The Latin font is selected first. Chinese glyphs fall back to the matching Source Han family.

## Guardrails

- Install only into `%LOCALAPPDATA%\Microsoft\Windows\Fonts` and HKCU.
- Verify SHA-256 before opening an archive or parsing a font.
- Validate every TTF with Windows `GlyphTypeface` before installation.
- Download to a temporary file and rename only after validation.
- Do not overwrite an existing different font unless `-Force` is present.
- Do not edit undocumented Codex configuration files; generate import codes instead.
- If a download, hash, archive, or font validation fails, stop before changing the font library.

