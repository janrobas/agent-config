param(
    [switch]$SkillsOnly
)

$ErrorActionPreference = 'Stop'

$repo = $PSScriptRoot
$agentsFile = Join-Path $repo 'AGENTS.md'
$backupSuffix = '.bak-' + (Get-Date -Format 'yyyyMMdd-HHmmss')

# Obstoječo povezavo zamenjamo, pravo datoteko ali mapo pa le preimenujemo, da se nič ne izgubi.
function Clear-Target($path) {
    $existing = Get-Item $path -Force -ErrorAction SilentlyContinue
    if ($null -eq $existing) {
        return
    }

    if ($existing.LinkType) {
        # Delete() odstrani samo povezavo, Remove-Item v PowerShell 5.1 lahko pobriše tudi vsebino cilja.
        $existing.Delete()
        return
    }

    $backup = $path + $backupSuffix
    Rename-Item $path $backup
    Write-Host "Obstoječe shranjeno kot $backup"
}

function Set-AgentLink($path, $target) {
    New-Item -ItemType Directory -Force (Split-Path $path) | Out-Null
    Clear-Target $path

    $linkFlag = ''
    if (Test-Path $target -PathType Container) {
        $linkFlag = '/J'
    }

    # mklink, ker New-Item v PowerShell 5.1 zahteva administratorja tudi z vklopljenim Developer Mode.
    cmd /c "mklink $linkFlag `"$path`" `"$target`"" | Out-Null
    if ($LASTEXITCODE -ne 0) {
        throw "Povezave $path ni bilo mogoče ustvariti. Za simbolne povezave vklopi Developer Mode ali zaženi kot administrator."
    }

    Write-Host "$path -> $target"
}

# Ponovni zagon ne sme vsakič shraniti že pravilnega uvoza v novo .bak datoteko.
function Write-ClaudeImport($path, $importLine) {
    $expected = $importLine + "`n"
    $existing = Get-Item $path -Force -ErrorAction SilentlyContinue

    if ($null -ne $existing -and -not $existing.LinkType) {
        $current = [System.IO.File]::ReadAllText($path) -replace "`r`n", "`n"

        if ($current -eq $expected) {
            Write-Host "$path že uvaža $agentsFile"
            return
        }
    }

    New-Item -ItemType Directory -Force (Split-Path $path) | Out-Null
    Clear-Target $path
    # WriteAllText piše UTF-8 brez BOM, sicer Claude ne prepozna uvoza.
    [System.IO.File]::WriteAllText($path, $expected)
    Write-Host "$path uvozi $agentsFile"
}

if ($SkillsOnly) {
    Write-Host 'Nameščam samo povezave do veščin, globalne nastavitve puščam pri miru.'
} else {
    # Claude Code: CLAUDE.md samo uvozi AGENTS.md, zato ne potrebuje simbolne povezave.
    $claudeFile = Join-Path $HOME '.claude\CLAUDE.md'
    $importLine = '@' + ($agentsFile -replace '\\', '/')
    Write-ClaudeImport $claudeFile $importLine

    Set-AgentLink (Join-Path $HOME '.codex\AGENTS.md') $agentsFile
    Set-AgentLink (Join-Path $HOME '.config\opencode\AGENTS.md') $agentsFile
}

$skills = Get-ChildItem (Join-Path $repo 'skills') -Directory
foreach ($skill in $skills) {
    Set-AgentLink (Join-Path $HOME ".claude\skills\$($skill.Name)") $skill.FullName
    Set-AgentLink (Join-Path $HOME ".agents\skills\$($skill.Name)") $skill.FullName
    Set-AgentLink (Join-Path $HOME ".config\opencode\skills\$($skill.Name)") $skill.FullName
}
