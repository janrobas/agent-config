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

function Set-AgentLink($path, $target, $linkType) {
    New-Item -ItemType Directory -Force (Split-Path $path) | Out-Null
    Clear-Target $path

    try {
        New-Item -ItemType $linkType -Path $path -Target $target | Out-Null
    }
    catch {
        throw "Povezave $path ni bilo mogoče ustvariti. Za simbolne povezave vklopi Developer Mode ali zaženi kot administrator. $_"
    }

    Write-Host "$path -> $target"
}

# Claude Code: CLAUDE.md samo uvozi AGENTS.md, zato ne potrebuje simbolne povezave.
$claudeFile = Join-Path $HOME '.claude\CLAUDE.md'
New-Item -ItemType Directory -Force (Split-Path $claudeFile) | Out-Null
Clear-Target $claudeFile
$importLine = '@' + ($agentsFile -replace '\\', '/')
# WriteAllText piše UTF-8 brez BOM, sicer Claude ne prepozna uvoza.
[System.IO.File]::WriteAllText($claudeFile, $importLine + "`n")
Write-Host "$claudeFile uvozi $agentsFile"

Set-AgentLink (Join-Path $HOME '.codex\AGENTS.md') $agentsFile 'SymbolicLink'
Set-AgentLink (Join-Path $HOME '.config\opencode\AGENTS.md') $agentsFile 'SymbolicLink'

$skills = Get-ChildItem (Join-Path $repo 'skills') -Directory
foreach ($skill in $skills) {
    Set-AgentLink (Join-Path $HOME ".claude\skills\$($skill.Name)") $skill.FullName 'Junction'
    Set-AgentLink (Join-Path $HOME ".agents\skills\$($skill.Name)") $skill.FullName 'Junction'
}
