# Creates an animacao-cel-3d project with the glass example and applies the Windows fixes:
#   1. runs the skill's novo_projeto.py with a Python that has numpy/pillow/opencv/scipy;
#   2. copies opus_render.ps1 (the PowerShell port of opus_render.sh) into <project>/blender;
#   3. patches the project's testes_montar.py so subtitles fall back to Arial Bold when the macOS Futura is absent.
# The installed skill is never edited: every change is made in the project's own copies.
# usage: powershell -NoProfile -ExecutionPolicy Bypass -File setup_project.ps1 -Project <dir> -Python <python.exe>
param([Parameter(Mandatory)][string]$Project, [Parameter(Mandatory)][string]$Python, [string]$Examples = 'vidro,objetos_sculta')
$ErrorActionPreference = 'Stop'
$skill = Join-Path $env:USERPROFILE '.claude\skills\animacao-cel-3d'
if (-not (Test-Path "$skill\scripts\novo_projeto.py")) { throw "animacao-cel-3d is not installed at $skill" }
$env:PYTHONIOENCODING = 'utf-8'
# novo_projeto.py only looks for Blender 5.2/4.2 by path; point it at the newest install so its check is accurate.
if (-not $env:BLENDER) {
    $env:BLENDER = Get-ChildItem 'C:\Program Files\Blender Foundation\Blender *\blender.exe' -ErrorAction SilentlyContinue |
        Sort-Object { [version](($_.Directory.Name -replace '[^0-9.]', '') + '.0') } -Descending |
        Select-Object -First 1 -ExpandProperty FullName
}
& $Python "$skill\scripts\novo_projeto.py" $Project --exemplo $Examples
if ($LASTEXITCODE) { throw "novo_projeto.py failed ($LASTEXITCODE)" }
$proj = (Resolve-Path $Project).Path
$bl = Join-Path $proj 'blender'

Copy-Item (Join-Path $PSScriptRoot 'opus_render.ps1') $bl -Force
"[+] $bl\opus_render.ps1"

# Font fallback, idempotent. Write UTF-8 without BOM so Python reads the file exactly as before.
$tm = Join-Path $bl 'testes_montar.py'
if (Test-Path $tm) {
    $txt = [IO.File]::ReadAllText($tm, [Text.Encoding]::UTF8)
    if ($txt -notmatch 'arialbd\.ttf') {
        $patch = "FONTE_INDICE = 2`nimport os  # noqa: E402`nif not os.path.exists(FONTE):                                # Windows: no Futura, use Arial Bold`n    FONTE, FONTE_INDICE = r`"C:\Windows\Fonts\arialbd.ttf`", 0"
        $new = [regex]::Replace($txt, '(?m)^FONTE_INDICE = 2\s*$', $patch.Replace('$', '$$'), 1)
        if ($new -eq $txt) { "[!] testes_montar.py: FONTE_INDICE line not found, font not patched" }
        else { [IO.File]::WriteAllText($tm, $new, (New-Object Text.UTF8Encoding $false)); "[+] subtitles: Arial Bold fallback in $tm" }
    } else { "[=] subtitles already patched" }
}
"PROJECT=$proj"
"BLENDER_DIR=$bl"
