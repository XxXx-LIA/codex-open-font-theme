[CmdletBinding()]
param(
    [Parameter()]
    [string]$OutputDirectory = (Join-Path (Get-Location) 'codex-theme-output'),

    [Parameter()]
    [switch]$Force,

    [Parameter()]
    [switch]$DryRun
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if ($env:OS -ne 'Windows_NT') {
    throw 'This version of codex-open-font-theme supports Windows 10 and Windows 11 only.'
}

Add-Type -AssemblyName PresentationCore
Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName System.IO.Compression.FileSystem

$cacheRoot = Join-Path $env:TEMP 'codex-open-font-theme\cache'
$fontDirectory = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows\Fonts'
$fontRegistry = 'HKCU:\Software\Microsoft\Windows NT\CurrentVersion\Fonts'

$artifacts = @(
    [pscustomobject]@{
        Id = 'source-han-serif-sc'
        Version = '2.003R'
        Kind = 'font'
        Url = 'https://raw.githubusercontent.com/adobe-fonts/source-han-serif/2.003R/Variable/TTF/SourceHanSerifSC-VF.ttf'
        DownloadName = 'SourceHanSerifSC-VF.ttf'
        Sha256 = '04F163FB935ACD9C0CAA79E535A43D510A724D25E584D36212E494A9F9DB64F4'
    },
    [pscustomobject]@{
        Id = 'source-han-sans-sc'
        Version = '2.005R'
        Kind = 'font'
        Url = 'https://raw.githubusercontent.com/adobe-fonts/source-han-sans/2.005R/Variable/TTF/SourceHanSansSC-VF.ttf'
        DownloadName = 'SourceHanSansSC-VF.ttf'
        Sha256 = '68F866374D8FF04D2103C5B2907F1CAB2DBEC91AC0FB6AD0B801C6DB0C1FAA80'
    },
    [pscustomobject]@{
        Id = 'lora-roman'
        Version = 'google-fonts-01848217'
        Kind = 'font'
        Url = 'https://raw.githubusercontent.com/google/fonts/01848217e069afd63f72175b9b075ad9e07b8df8/ofl/lora/Lora%5Bwght%5D.ttf'
        DownloadName = 'Lora-VF.ttf'
        Sha256 = '822A6621CCBE8D97D20AC88C1C41F5615C9C2C202EAA75F272CD452AAC6475A7'
    },
    [pscustomobject]@{
        Id = 'lora-italic'
        Version = 'google-fonts-01848217'
        Kind = 'font'
        Url = 'https://raw.githubusercontent.com/google/fonts/01848217e069afd63f72175b9b075ad9e07b8df8/ofl/lora/Lora-Italic%5Bwght%5D.ttf'
        DownloadName = 'Lora-Italic-VF.ttf'
        Sha256 = '22D8D8854B53807AA664CA34F2031A9ED57A1D0DEA296B8B96CDD3AAD937A2B3'
    },
    [pscustomobject]@{
        Id = 'jetbrains-mono'
        Version = '2.304'
        Kind = 'archive'
        Url = 'https://github.com/JetBrains/JetBrainsMono/releases/download/v2.304/JetBrainsMono-2.304.zip'
        DownloadName = 'JetBrainsMono-2.304.zip'
        Sha256 = '6F6376C6ED2960EA8A963CD7387EC9D76E3F629125BC33D1FDCD7EB7012F7BBF'
    }
)

$fontSpecifications = @(
    [pscustomobject]@{
        ArtifactId = 'source-han-serif-sc'
        ArchiveEntry = $null
        TargetName = 'SourceHanSerifSC-VF.ttf'
        ExpectedFamily = 'Source Han Serif SC VF'
        RegistryName = 'Source Han Serif SC VF (TrueType)'
    },
    [pscustomobject]@{
        ArtifactId = 'source-han-sans-sc'
        ArchiveEntry = $null
        TargetName = 'SourceHanSansSC-VF.ttf'
        ExpectedFamily = 'Source Han Sans SC VF'
        RegistryName = 'Source Han Sans SC VF (TrueType)'
    },
    [pscustomobject]@{
        ArtifactId = 'lora-roman'
        ArchiveEntry = $null
        TargetName = 'Lora-VF.ttf'
        ExpectedFamily = 'Lora'
        RegistryName = 'Lora Variable (TrueType)'
    },
    [pscustomobject]@{
        ArtifactId = 'lora-italic'
        ArchiveEntry = $null
        TargetName = 'Lora-Italic-VF.ttf'
        ExpectedFamily = 'Lora'
        RegistryName = 'Lora Variable Italic (TrueType)'
    },
    [pscustomobject]@{
        ArtifactId = 'jetbrains-mono'
        ArchiveEntry = 'fonts/ttf/JetBrainsMono-Regular.ttf'
        TargetName = 'JetBrainsMono-Regular.ttf'
        ExpectedFamily = 'JetBrains Mono'
        RegistryName = 'JetBrains Mono Regular (TrueType)'
    },
    [pscustomobject]@{
        ArtifactId = 'jetbrains-mono'
        ArchiveEntry = 'fonts/ttf/JetBrainsMono-Italic.ttf'
        TargetName = 'JetBrainsMono-Italic.ttf'
        ExpectedFamily = 'JetBrains Mono'
        RegistryName = 'JetBrains Mono Italic (TrueType)'
    },
    [pscustomobject]@{
        ArtifactId = 'jetbrains-mono'
        ArchiveEntry = 'fonts/ttf/JetBrainsMono-Bold.ttf'
        TargetName = 'JetBrainsMono-Bold.ttf'
        ExpectedFamily = 'JetBrains Mono'
        RegistryName = 'JetBrains Mono Bold (TrueType)'
    },
    [pscustomobject]@{
        ArtifactId = 'jetbrains-mono'
        ArchiveEntry = 'fonts/ttf/JetBrainsMono-BoldItalic.ttf'
        TargetName = 'JetBrainsMono-BoldItalic.ttf'
        ExpectedFamily = 'JetBrains Mono'
        RegistryName = 'JetBrains Mono Bold Italic (TrueType)'
    }
)

function Get-Sha256 {
    param([Parameter(Mandatory)][string]$Path)
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToUpperInvariant()
}

function Invoke-Download {
    param(
        [Parameter(Mandatory)]$Artifact,
        [Parameter(Mandatory)][string]$Destination
    )

    $temporaryPath = "$Destination.download-$([guid]::NewGuid().ToString('N'))"
    try {
        Write-Host "Downloading $($Artifact.Id) $($Artifact.Version)..."
        $curl = Get-Command curl.exe -ErrorAction SilentlyContinue
        if ($null -ne $curl) {
            & $curl.Source --fail --location --retry 3 --retry-delay 2 --output $temporaryPath $Artifact.Url
            if ($LASTEXITCODE -ne 0) {
                throw "curl failed with exit code $LASTEXITCODE."
            }
        }
        else {
            Invoke-WebRequest -UseBasicParsing -Uri $Artifact.Url -OutFile $temporaryPath
        }

        $actualHash = Get-Sha256 -Path $temporaryPath
        if ($actualHash -ne $Artifact.Sha256) {
            throw "SHA-256 mismatch for $($Artifact.Id). Expected $($Artifact.Sha256), received $actualHash."
        }

        Move-Item -LiteralPath $temporaryPath -Destination $Destination -Force
    }
    finally {
        if (Test-Path -LiteralPath $temporaryPath) {
            Remove-Item -LiteralPath $temporaryPath -Force
        }
    }
}

function Get-VerifiedArtifact {
    param([Parameter(Mandatory)]$Artifact)

    $destination = Join-Path $cacheRoot $Artifact.DownloadName
    if (Test-Path -LiteralPath $destination) {
        $cachedHash = Get-Sha256 -Path $destination
        if ($cachedHash -eq $Artifact.Sha256) {
            Write-Host "Using verified cache: $($Artifact.DownloadName)"
            return $destination
        }
        Write-Warning "Discarding an invalid cached copy of $($Artifact.DownloadName)."
    }

    Invoke-Download -Artifact $Artifact -Destination $destination
    return $destination
}

function Expand-ArchiveEntry {
    param(
        [Parameter(Mandatory)][string]$ArchivePath,
        [Parameter(Mandatory)][string]$EntryName,
        [Parameter(Mandatory)][string]$Destination
    )

    $archive = [System.IO.Compression.ZipFile]::OpenRead($ArchivePath)
    try {
        $entry = $archive.Entries | Where-Object { $_.FullName -eq $EntryName } | Select-Object -First 1
        if ($null -eq $entry) {
            throw "Archive entry not found: $EntryName"
        }

        $temporaryPath = "$Destination.extract-$([guid]::NewGuid().ToString('N'))"
        try {
            $inputStream = $entry.Open()
            try {
                $outputStream = [System.IO.File]::Create($temporaryPath)
                try {
                    $inputStream.CopyTo($outputStream)
                }
                finally {
                    $outputStream.Dispose()
                }
            }
            finally {
                $inputStream.Dispose()
            }
            Move-Item -LiteralPath $temporaryPath -Destination $Destination -Force
        }
        finally {
            if (Test-Path -LiteralPath $temporaryPath) {
                Remove-Item -LiteralPath $temporaryPath -Force
            }
        }
    }
    finally {
        $archive.Dispose()
    }
}

function Get-FontFamily {
    param([Parameter(Mandatory)][string]$Path)

    $wpfError = $null
    try {
        $fontUri = New-Object System.Uri((Resolve-Path -LiteralPath $Path).Path)
        $glyph = New-Object System.Windows.Media.GlyphTypeface($fontUri)
        $family = $glyph.FamilyNames['en-us']
        if ([string]::IsNullOrWhiteSpace($family)) {
            $family = $glyph.FamilyNames.Values | Select-Object -First 1
        }
        if ([string]::IsNullOrWhiteSpace($family)) {
            throw 'The font contains no readable family name.'
        }
        return $family
    }
    catch {
        $wpfError = $_.Exception.Message
    }

    $collection = New-Object System.Drawing.Text.PrivateFontCollection
    try {
        $collection.AddFontFile((Resolve-Path -LiteralPath $Path).Path)
        $family = ($collection.Families | Select-Object -First 1).Name
        if ([string]::IsNullOrWhiteSpace($family)) {
            throw 'The font contains no readable family name.'
        }
        return $family
    }
    catch {
        throw "Invalid or unsupported font file '$Path'. WPF: $wpfError GDI+: $($_.Exception.Message)"
    }
    finally {
        $collection.Dispose()
    }
}

function New-ThemeCode {
    param(
        [Parameter(Mandatory)][ValidateSet('light', 'dark')][string]$Variant,
        [Parameter(Mandatory)][string]$Ink,
        [Parameter(Mandatory)][string]$Surface
    )

    $document = [ordered]@{
        codeThemeId = 'absolutely'
        theme = [ordered]@{
            accent = '#da7756'
            contrast = 60
            fonts = [ordered]@{
                code = "'JetBrains Mono', 'Source Han Sans SC VF', monospace"
                ui = "'Lora', 'Source Han Serif SC VF', serif"
            }
            ink = $Ink
            opaqueWindows = $false
            semanticColors = [ordered]@{
                diffAdded = '#00c853'
                diffRemoved = '#ff5f38'
                skill = '#cc7d5e'
            }
            surface = $Surface
        }
        variant = $Variant
    }

    return 'codex-theme-v1:' + ($document | ConvertTo-Json -Depth 8 -Compress)
}

function Assert-ThemeCode {
    param([Parameter(Mandatory)][string]$Code)

    $prefix = 'codex-theme-v1:'
    if (-not $Code.StartsWith($prefix, [System.StringComparison]::Ordinal)) {
        throw 'Theme code has an invalid prefix.'
    }

    $document = $Code.Substring($prefix.Length) | ConvertFrom-Json
    $fontText = "$($document.theme.fonts.ui) $($document.theme.fonts.code)"
    if ($fontText -match 'Anthropic|SF Mono') {
        throw 'Theme code references an excluded font.'
    }
    return $document
}

function Write-Utf8File {
    param(
        [Parameter(Mandatory)][string]$Path,
        [Parameter(Mandatory)][string]$Content
    )
    $encoding = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($Path, $Content, $encoding)
}

New-Item -ItemType Directory -Path $cacheRoot -Force | Out-Null

$artifactPaths = @{}
foreach ($artifact in $artifacts) {
    $artifactPaths[$artifact.Id] = Get-VerifiedArtifact -Artifact $artifact
}

$preparedFonts = foreach ($specification in $fontSpecifications) {
    $artifact = $artifacts | Where-Object { $_.Id -eq $specification.ArtifactId } | Select-Object -First 1
    $sourcePath = $artifactPaths[$specification.ArtifactId]
    if ($artifact.Kind -eq 'archive') {
        $extractedDirectory = Join-Path $cacheRoot 'extracted'
        New-Item -ItemType Directory -Path $extractedDirectory -Force | Out-Null
        $sourcePath = Join-Path $extractedDirectory $specification.TargetName
        Expand-ArchiveEntry -ArchivePath $artifactPaths[$specification.ArtifactId] -EntryName $specification.ArchiveEntry -Destination $sourcePath
    }

    $family = Get-FontFamily -Path $sourcePath
    if ($family -ne $specification.ExpectedFamily) {
        throw "Unexpected font family in '$sourcePath'. Expected '$($specification.ExpectedFamily)', received '$family'."
    }

    $targetPath = Join-Path $fontDirectory $specification.TargetName
    $sourceHash = Get-Sha256 -Path $sourcePath
    $state = 'Missing'
    if (Test-Path -LiteralPath $targetPath) {
        $targetHash = Get-Sha256 -Path $targetPath
        if ($targetHash -eq $sourceHash) {
            $state = 'Installed'
        }
        else {
            $state = 'Conflict'
        }
    }

    [pscustomobject]@{
        SourcePath = $sourcePath
        SourceHash = $sourceHash
        TargetPath = $targetPath
        TargetName = $specification.TargetName
        Family = $family
        RegistryName = $specification.RegistryName
        State = $state
    }
}

$lightCode = New-ThemeCode -Variant light -Ink '#1d1b16' -Surface '#f5f3ee'
$darkCode = New-ThemeCode -Variant dark -Ink '#f5f3ee' -Surface '#1d1b16'
$lightTheme = Assert-ThemeCode -Code $lightCode
$darkTheme = Assert-ThemeCode -Code $darkCode

if ($lightTheme.theme.ink -ne $darkTheme.theme.surface -or $lightTheme.theme.surface -ne $darkTheme.theme.ink) {
    throw 'The dark theme is not an exact ink/surface swap of the light theme.'
}

Write-Host ''
Write-Host 'Font validation summary:'
$preparedFonts | Select-Object Family, TargetName, State | Format-Table -AutoSize

$conflicts = @($preparedFonts | Where-Object { $_.State -eq 'Conflict' })
if ($conflicts.Count -gt 0 -and -not $Force) {
    $names = ($conflicts.TargetName -join ', ')
    throw "Existing different font files were preserved: $names. Review them and rerun with -Force to replace only these managed filenames."
}

if ($DryRun) {
    Write-Host 'Dry run complete. Font sources and theme codes are valid; the Windows font library and theme output were not modified.'
    return
}

if (-not ('CodexOpenFontTheme.NativeMethods' -as [type])) {
    Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
namespace CodexOpenFontTheme {
    public static class NativeMethods {
        [DllImport("gdi32.dll", SetLastError = true)]
        public static extern int AddFontResource(string fileName);

        [DllImport("user32.dll", SetLastError = true)]
        public static extern IntPtr SendMessageTimeout(
            IntPtr windowHandle,
            uint message,
            UIntPtr wordParameter,
            IntPtr longParameter,
            uint flags,
            uint timeout,
            out UIntPtr result);
    }
}
'@
}

New-Item -ItemType Directory -Path $fontDirectory -Force | Out-Null
New-Item -Path $fontRegistry -Force | Out-Null

foreach ($font in $preparedFonts) {
    if ($font.State -ne 'Installed') {
        $stagedPath = "$($font.TargetPath).codex-open-font-theme-new"
        try {
            Copy-Item -LiteralPath $font.SourcePath -Destination $stagedPath -Force
            if ((Get-Sha256 -Path $stagedPath) -ne $font.SourceHash) {
                throw "Staged font verification failed for $($font.TargetName)."
            }
            Move-Item -LiteralPath $stagedPath -Destination $font.TargetPath -Force
        }
        finally {
            if (Test-Path -LiteralPath $stagedPath) {
                Remove-Item -LiteralPath $stagedPath -Force
            }
        }
    }

    Set-ItemProperty -Path $fontRegistry -Name $font.RegistryName -Value $font.TargetPath
    [void][CodexOpenFontTheme.NativeMethods]::AddFontResource($font.TargetPath)
}

$notificationResult = [UIntPtr]::Zero
$notificationCall = [CodexOpenFontTheme.NativeMethods]::SendMessageTimeout(
    [IntPtr]0xffff,
    0x001D,
    [UIntPtr]::Zero,
    [IntPtr]::Zero,
    0x0002,
    3000,
    [ref]$notificationResult)
if ($notificationCall -eq [IntPtr]::Zero) {
    Write-Warning 'Windows did not acknowledge the font-change notification. Restart Codex before importing the theme.'
}

foreach ($font in $preparedFonts) {
    if (-not (Test-Path -LiteralPath $font.TargetPath)) {
        throw "Installed font file is missing: $($font.TargetPath)"
    }
    if ((Get-Sha256 -Path $font.TargetPath) -ne $font.SourceHash) {
        throw "Installed font hash mismatch: $($font.TargetPath)"
    }
    $registryValue = (Get-ItemProperty -Path $fontRegistry).($font.RegistryName)
    if ($registryValue -ne $font.TargetPath) {
        throw "Font registry verification failed: $($font.RegistryName)"
    }
    [void](Get-FontFamily -Path $font.TargetPath)
}

New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
$resolvedOutput = (Resolve-Path -LiteralPath $OutputDirectory).Path
$lightPath = Join-Path $resolvedOutput 'codex-theme-light.txt'
$darkPath = Join-Path $resolvedOutput 'codex-theme-dark.txt'
$markdownPath = Join-Path $resolvedOutput 'theme-codes.md'

Write-Utf8File -Path $lightPath -Content ($lightCode + [Environment]::NewLine)
Write-Utf8File -Path $darkPath -Content ($darkCode + [Environment]::NewLine)

$markdown = @(
    '# Codex theme import codes'
    ''
    'Paste one complete `codex-theme-v1:` line into Codex Settings > Theme > Import.'
    ''
    '## Light'
    ''
    '```text'
    $lightCode
    '```'
    ''
    '## Dark'
    ''
    '```text'
    $darkCode
    '```'
    ''
    'Restart Codex first if the newly installed fonts are not yet visible.'
) -join [Environment]::NewLine
Write-Utf8File -Path $markdownPath -Content $markdown

Write-Host ''
Write-Host 'Setup complete.'
Write-Host "Light theme: $lightPath"
Write-Host "Dark theme:  $darkPath"
Write-Host "Both themes: $markdownPath"
Write-Host 'Paste one generated code into Codex Settings > Theme > Import.'
