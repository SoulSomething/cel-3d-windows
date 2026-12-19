# Installs the animacao-cel-3d skill and its three reviewer subagents without git or the claude CLI.
# Downloads the GitHub zip of 99phx/estilo-zelva, then copies plugin/skills/animacao-cel-3d to
# ~/.claude/skills and plugin/agents/*.md to ~/.claude/agents. Never overwrites an existing install
# unless -Force is given.
# usage: powershell -NoProfile -ExecutionPolicy Bypass -File install_skill.ps1 -Work <empty temp dir> [-Force]
param([Parameter(Mandatory)][string]$Work, [switch]$Force)
$ErrorActionPreference = 'Stop'
$sk = Join-Path $env:USERPROFILE '.claude\skills'
$ag = Join-Path $env:USERPROFILE '.claude\agents'
$dest = Join-Path $sk 'animacao-cel-3d'
if ((Test-Path $dest) -and -not $Force) { "SKIPPED: $dest already exists (pass -Force to replace it)"; return }
New-Item -ItemType Directory -Force $Work | Out-Null
$zip = Join-Path $Work 'estilo-zelva.zip'
$src = Join-Path $Work 'src'
$got = $false
foreach ($br in 'main', 'master') {
    try { Invoke-WebRequest -UseBasicParsing "https://codeload.github.com/99phx/estilo-zelva/zip/refs/heads/$br" -OutFile $zip; $got = $true; break } catch {}
}
if (-not $got) { throw 'Could not download the estilo-zelva zip from GitHub.' }
Expand-Archive $zip -DestinationPath $src -Force
$root = Get-ChildItem $src -Directory | Select-Object -First 1 -ExpandProperty FullName
$plugin = Join-Path $root 'plugin'
if (-not (Test-Path (Join-Path $plugin 'skills\animacao-cel-3d\SKILL.md'))) { throw "Unexpected repo layout under $root" }

New-Item -ItemType Directory -Force $sk, $ag | Out-Null
if (Test-Path $dest) { Remove-Item $dest -Recurse -Force -Confirm:$false }   # only reached with -Force
Copy-Item -Recurse (Join-Path $plugin 'skills\animacao-cel-3d') $dest
Copy-Item (Join-Path $plugin 'agents\*.md') $ag
$files = (Get-ChildItem -Recurse -File $dest).Count
$mb = [math]::Round(((Get-ChildItem -Recurse -File $dest | Measure-Object Length -Sum).Sum / 1MB), 1)
"INSTALLED: $dest ($files files, $mb MB)"
"AGENTS: " + ((Get-ChildItem (Join-Path $plugin 'agents') -Filter *.md).Name -join ', ')
"REPO_ROOT=$root"
