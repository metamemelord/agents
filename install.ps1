#!/usr/bin/env pwsh
#Requires -Version 5.1
# Run from a checkout of git@github.com:metamemelord/agents.git.
[CmdletBinding(SupportsShouldProcess)]
param()

$ErrorActionPreference = 'Stop'

function Get-ConfigHome($Override, $Default) {
    if ($Override) { return $Override }
    return $Default
}

function Remove-ExistingPath($Path) {
    $item = Get-Item -LiteralPath $Path -Force -ErrorAction SilentlyContinue
    if (-not $item) { return }
    if ($item.PSIsContainer -and ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        [IO.Directory]::Delete($Path)
    } elseif ($item.PSIsContainer) {
        Remove-Item -LiteralPath $Path -Recurse -Force -Confirm:$false
    } else {
        Remove-Item -LiteralPath $Path -Force -Confirm:$false
    }
}

function Move-Path($SourcePath, $DestinationPath, $IsContainer) {
    if ($IsContainer) {
        [IO.Directory]::Move($SourcePath, $DestinationPath)
    } else {
        [IO.File]::Move($SourcePath, $DestinationPath)
    }
}

$pathComparer = if ([IO.Path]::DirectorySeparatorChar -eq '\') {
    [StringComparer]::OrdinalIgnoreCase
} else {
    [StringComparer]::Ordinal
}
$installedPaths = [Collections.Generic.HashSet[string]]::new($pathComparer)

function Install-Item($Destination, $File, $Directories) {
    $destinationPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Destination)
    if (-not $installedPaths.Add($destinationPath)) {
        return
    }
    $backupPath = "$destinationPath.bak"
    $existing = Get-Item -LiteralPath $destinationPath -Force -ErrorAction SilentlyContinue
    $action = if ($existing) { "Back up to $Destination.bak and replace" } else { 'Install' }

    if (-not $PSCmdlet.ShouldProcess($Destination, $action)) {
        return
    }

    $parent = [IO.Path]::GetDirectoryName($destinationPath)
    $staging = Join-Path $parent ('.agent-install-' + [guid]::NewGuid().ToString('N'))
    $stagedItem = Join-Path $staging 'item'
    $previousBackup = $null
    [void][IO.Directory]::CreateDirectory($staging)

    try {
        $isContainer = $null -ne $Directories
        if ($isContainer) {
            [void][IO.Directory]::CreateDirectory($stagedItem)
            foreach ($dir in $Directories) {
                $skillDest = Join-Path $stagedItem $dir.Name
                [void][IO.Directory]::CreateDirectory($skillDest)
                Get-ChildItem -LiteralPath $dir.FullName -Force | ForEach-Object {
                    Copy-Item -LiteralPath $_.FullName -Destination $skillDest -Recurse -Force -Confirm:$false
                }
            }
        } else {
            [IO.File]::Copy($File.FullName, $stagedItem)
        }

        $backedUp = $false
        $existingWasContainer = $false
        $previousBackupWasContainer = $false

        try {
            $existing = Get-Item -LiteralPath $destinationPath -Force -ErrorAction SilentlyContinue
            if ($existing) {
                $existingWasContainer = $existing.PSIsContainer
                $oldBackup = Get-Item -LiteralPath $backupPath -Force -ErrorAction SilentlyContinue
                if ($oldBackup) {
                    $previousBackupWasContainer = $oldBackup.PSIsContainer
                    $previousBackup = Join-Path $staging 'prev-backup'
                    Move-Path $backupPath $previousBackup $previousBackupWasContainer
                }
                Move-Path $destinationPath $backupPath $existingWasContainer
                $backedUp = $true
            }

            Move-Path $stagedItem $destinationPath $isContainer
        } catch {
            if ($backedUp) {
                Move-Path $backupPath $destinationPath $existingWasContainer
            }
            if ($previousBackup -and (Get-Item -LiteralPath $previousBackup -Force -ErrorAction SilentlyContinue) -and -not (Get-Item -LiteralPath $backupPath -Force -ErrorAction SilentlyContinue)) {
                Move-Path $previousBackup $backupPath $previousBackupWasContainer
            }
            throw
        }

        if ($backedUp) {
            Write-Host "Backed up $Destination to $Destination.bak"
            Write-Host "Replaced $Destination"
        } else {
            Write-Host "Installed $Destination"
        }
    } finally {
        if ($previousBackup) {
            Remove-ExistingPath $previousBackup
        }
        if (Get-Item -LiteralPath $staging -Force -ErrorAction SilentlyContinue) {
            Remove-Item -LiteralPath $staging -Recurse -Force -Confirm:$false
        }
    }
}

$instructions = Get-Item -LiteralPath (Join-Path $PSScriptRoot 'instructions.md')
if ($instructions.PSIsContainer) { throw 'Expected instructions.md to be a file.' }

$skillsRoot = Join-Path $PSScriptRoot 'skills'
$skills = @()
if (Test-Path -LiteralPath $skillsRoot -PathType Container) {
    $skills = @(Get-ChildItem -LiteralPath $skillsRoot -Directory | Where-Object {
        $_.Name -notlike '.*' -and (Test-Path -LiteralPath (Join-Path $_.FullName 'SKILL.md') -PathType Leaf)
    })
}

$xdgConfigHome = Get-ConfigHome $env:XDG_CONFIG_HOME (Join-Path $HOME '.config')
$codexHome = Get-ConfigHome $env:CODEX_HOME (Join-Path $HOME '.codex')
$copilotHome = Get-ConfigHome $env:COPILOT_HOME (Join-Path $HOME '.copilot')
$claudeHome = Get-ConfigHome $env:CLAUDE_CONFIG_DIR (Join-Path $HOME '.claude')
$geminiHome = Join-Path (Get-ConfigHome $env:GEMINI_CLI_HOME $HOME) '.gemini'
$openCodeHome = Get-ConfigHome $env:OPENCODE_CONFIG_DIR (Join-Path $xdgConfigHome 'opencode')

$cursorHome = Join-Path $HOME '.cursor'
$grokHome = Get-ConfigHome $env:GROK_HOME (Join-Path $HOME '.grok')
$kiroHome = Get-ConfigHome $env:KIRO_HOME (Join-Path $HOME '.kiro')
$ampHome = Join-Path $xdgConfigHome 'amp'
$piHome = Get-ConfigHome $env:PI_CODING_AGENT_DIR (Join-Path (Join-Path $HOME '.pi') 'agent')

$agents = @(
    @{ Command = 'codex'; Instructions = (Join-Path $codexHome 'AGENTS.md'); Skills = (Join-Path (Join-Path $HOME '.agents') 'skills') }
    @{ Command = 'copilot'; Instructions = (Join-Path $copilotHome 'copilot-instructions.md'); Skills = (Join-Path $copilotHome 'skills') }
    @{ Command = 'claude'; Instructions = (Join-Path $claudeHome 'CLAUDE.md'); Skills = (Join-Path $claudeHome 'skills') }
    @{ Command = 'gemini'; Instructions = (Join-Path $geminiHome 'GEMINI.md'); Skills = (Join-Path $geminiHome 'skills') }
    @{ Command = 'agy'; Instructions = (Join-Path (Join-Path $HOME '.gemini') 'GEMINI.md'); Skills = (Join-Path (Join-Path (Join-Path $HOME '.gemini') 'config') 'skills') }
    @{ Command = 'opencode'; Instructions = (Join-Path $openCodeHome 'AGENTS.md'); Skills = (Join-Path $openCodeHome 'skills') }
    @{ Command = 'grok'; Instructions = (Join-Path $grokHome 'AGENTS.md'); Skills = (Join-Path $grokHome 'skills') }
    @{ Command = 'kiro-cli'; Instructions = (Join-Path (Join-Path $kiroHome 'steering') 'agents.md'); Skills = (Join-Path $kiroHome 'skills') }
    @{ Command = 'amp'; Instructions = (Join-Path $ampHome 'AGENTS.md'); Skills = (Join-Path $ampHome 'skills') }
    @{ Command = 'pi'; Instructions = (Join-Path $piHome 'AGENTS.md'); Skills = (Join-Path $piHome 'skills') }
    @{ Command = 'cursor-agent'; Skills = (Join-Path $cursorHome 'skills') }
)

$found = $false
foreach ($agent in $agents) {
    $command = Get-Command -Name $agent.Command -CommandType Application, ExternalScript -ErrorAction SilentlyContinue |
        Select-Object -First 1
    if (-not $command) {
        continue
    }
    $found = $true
    Write-Host $command.Name
    if ($agent.Command -eq 'codex') {
        $override = Get-Item -LiteralPath (Join-Path $codexHome 'AGENTS.override.md') -ErrorAction SilentlyContinue
        if ($override -and -not $override.PSIsContainer -and $override.Length -gt 0) {
            Write-Warning 'Codex gives the existing AGENTS.override.md precedence.'
        }
    }
    if ($agent.Instructions) {
        Install-Item -Destination $agent.Instructions -File $instructions
    } else {
        Write-Host "For global Cursor instructions, paste $($instructions.FullName) into Cursor User Rules."
    }
    if ($skills.Count -gt 0) {
        Install-Item -Destination $agent.Skills -Directories $skills
    }
}

if (-not $found) {
    Write-Host 'No supported agents found on PATH (codex, copilot, claude, gemini, agy, opencode, grok, kiro-cli, amp, pi, cursor-agent).'
}
