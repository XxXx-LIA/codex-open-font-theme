# Codex Open Font Theme

NTR: How to give your Codex the Claude aesthetic? A portable Codex skill for Windows that installs an official open-source bilingual font stack and generates matching light and dark Codex theme import codes.

## Give this repository to an Agent

Send the repository URL together with this request:

```text
Read the README.md and SKILL.md in this repository. Install the skill as
codex-open-font-theme, run its Windows dry run, then install the verified fonts
and generate the matching light and dark Codex theme import codes.
```

The Agent should treat `SKILL.md` as the workflow entry point. The repository contains scripts and documentation only; it downloads and verifies font files from their official upstream projects at run time.

## Fonts

- UI Latin: Lora
- UI Chinese: Source Han Serif SC VF
- Code Latin: JetBrains Mono
- Code Chinese: Source Han Sans SC VF

The skill downloads fonts from the official Adobe, Google Fonts, and JetBrains repositories. Font binaries are not bundled in this package.

## One-minute setup

1. Download this repository as a ZIP and extract it to:

   ```text
   %USERPROFILE%\.codex\skills\codex-open-font-theme
   ```

   Or clone it directly:

   ```powershell
   git clone https://github.com/XxXx-LIA/codex-open-font-theme.git "$env:USERPROFILE\.codex\skills\codex-open-font-theme"
   ```

2. Restart Codex.
3. Ask Codex:

   ```text
   Use codex-open-font-theme to install the open fonts and generate both themes.
   ```

You can also run the script directly:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "$env:USERPROFILE\.codex\skills\codex-open-font-theme\scripts\setup-windows.ps1"
```

The default output folder is `codex-theme-output` in the current directory. Copy either generated `codex-theme-v1:` line and paste it into Codex Settings > Theme > Import.

## Check before installing

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File ".\scripts\setup-windows.ps1" -DryRun
```

The dry run may download verified files into `%TEMP%\codex-open-font-theme\cache`, but it does not modify the Windows font library or write theme output files.

## Existing font conflicts

An identical installed file is reused. A different file at a managed filename is preserved and causes the script to stop. Replace it only after reviewing the conflict:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File ".\scripts\setup-windows.ps1" -Force
```

## Theme palette

The light theme uses ink `#1d1b16` on surface `#f5f3ee`. The dark theme swaps those two colors exactly. Both use accent `#da7756`, contrast `60`, and code theme `absolutely`.

See `references/sources-and-licenses.md` for pinned versions, official sources, and licenses.

## Repository contents

- `SKILL.md`: instructions an Agent follows
- `scripts/setup-windows.ps1`: verified download, current-user font installation, and theme generation
- `references/sources-and-licenses.md`: pinned upstream sources and font licenses

The workflow code and documentation in this repository are released under the MIT License. Downloaded fonts retain their upstream licenses.
