# Reports what the animacao-cel-3d glass example needs on Windows, and what is missing.
# usage: powershell -NoProfile -ExecutionPolicy Bypass -File check_env.ps1
# Prints KEY=value lines (easy to read back) and a final READY=yes|no.
$ErrorActionPreference = 'SilentlyContinue'
$out = [ordered]@{}

# The skill itself
$skill = Join-Path $env:USERPROFILE '.claude\skills\animacao-cel-3d\SKILL.md'
$out.SKILL = if (Test-Path $skill) { Split-Path $skill } else { 'missing' }
$agents = 'revisor-animacao', 'leitor-cego', 'juiz-de-estilo' | Where-Object { Test-Path (Join-Path $env:USERPROFILE ".claude\agents\$_.md") }
$out.AGENTS = "$($agents.Count)/3"

# Blender: $env:BLENDER wins, then PATH, then the newest install under Program Files
$bl = $null
if ($env:BLENDER -and (Test-Path $env:BLENDER)) { $bl = $env:BLENDER }
if (-not $bl) { $c = Get-Command blender -ErrorAction SilentlyContinue; if ($c) { $bl = $c.Source } }
if (-not $bl) {
    $bl = Get-ChildItem 'C:\Program Files\Blender Foundation\Blender *\blender.exe' |
        Sort-Object { [version](($_.Directory.Name -replace '[^0-9.]', '') + '.0') } -Descending |
        Select-Object -First 1 -ExpandProperty FullName
}
$out.BLENDER = if ($bl) { $bl } else { 'missing' }
if ($bl) { $out.BLENDER_VERSION = (& $bl --version 2>$null | Select-Object -First 1) }

# Python: find an interpreter that already has all four packages. Brand-new Pythons often lack wheels,
# so try the py launcher's installed versions, newest last-resort.
$probe = "import importlib.util as u,sys;m=['numpy','PIL','cv2','scipy'];print(sys.version.split()[0],','.join(x for x in m if not u.find_spec(x)))"
$cands = @()
$py = Get-Command py -ErrorAction SilentlyContinue
if ($py) { $cands += (& py -0p 2>$null) | ForEach-Object { if ($_ -match '(\S+\.exe)\s*$') { $Matches[1] } } }
foreach ($n in 'python', 'python3') { $c = Get-Command $n -ErrorAction SilentlyContinue; if ($c -and $c.Source -notmatch 'WindowsApps') { $cands += $c.Source } }
$best = $null; $report = @()
foreach ($p in ($cands | Select-Object -Unique)) {
    $r = (& $p -c $probe 2>$null | Select-Object -First 1)
    if (-not $r) { continue }
    $ver, $miss = $r -split ' ', 2
    $report += "$p ($ver) missing:[$miss]"
    if (-not $miss -and -not $best) { $best = $p }
}
$out.PYTHON = if ($best) { $best } else { 'none-with-packages' }
$out.PYTHON_CANDIDATES = ($report -join ' | ')

$ff = Get-Command ffmpeg -ErrorAction SilentlyContinue
$out.FFMPEG = if ($ff) { $ff.Source } else { 'missing' }
$out.WINGET = if (Get-Command winget -ErrorAction SilentlyContinue) { 'yes' } else { 'no' }
$out.FREE_GB = [math]::Round((Get-PSDrive C).Free / 1GB, 1)

$ready = ($out.SKILL -ne 'missing') -and ($out.BLENDER -ne 'missing') -and ($out.PYTHON -ne 'none-with-packages') -and ($out.FFMPEG -ne 'missing')
$out.GetEnumerator() | ForEach-Object { "{0}={1}" -f $_.Key, $_.Value }
"READY=$(if ($ready) { 'yes' } else { 'no' })"
