# Windows version of the example's opus_render.sh: renders one group (scene) in parallel chunks.
# setup_project.ps1 copies this file into <project>/blender/. Run it from there or anywhere:
#   powershell -NoProfile -ExecutionPolicy Bypass -File opus_render.ps1 <group> <pct> [render|mascara|luz] [from:to]
# BLENDER = path to blender.exe (default: newest under Program Files); PROCESSOS = Blenders at once (default 4)
param([Parameter(Mandatory)][string]$G, [Parameter(Mandatory)][int]$Pct, [string]$Modo = 'render', [string]$Fx = '0:360')
$K = $PSScriptRoot
$BL = $env:BLENDER
if (-not $BL) {
    $BL = Get-ChildItem 'C:\Program Files\Blender Foundation\Blender *\blender.exe' -ErrorAction SilentlyContinue |
        Sort-Object { [version](($_.Directory.Name -replace '[^0-9.]', '') + '.0') } -Descending |
        Select-Object -First 1 -ExpandProperty FullName
}
if (-not $BL) { throw 'Blender not found: set $env:BLENDER to blender.exe' }
$N = if ($env:PROCESSOS) { [int]$env:PROCESSOS } else { 4 }
if (-not $env:CONTRALUZ) { $env:CONTRALUZ = '1' }
Set-Location $K
$logs = Join-Path $K "render_tripo\opus\$G\logs"
New-Item -ItemType Directory -Force $logs | Out-Null
# PowerShell variable names ignore case: $a and $A are ONE variable. The bash original used a/A and b/B,
# which silently rendered only the first chunk when ported literally. Keep these names distinct.
$ini, $fim = $Fx.Split(':') | ForEach-Object { [int]$_ }
$passo = [math]::Floor(($fim - $ini + $N - 1) / $N)
$procs = for ($i = 0; $i -lt $N; $i++) {
    $de = $ini + $i * $passo; $ate = [math]::Min($de + $passo, $fim)
    if ($de -ge $ate) { continue }
    Start-Process -FilePath $BL -ArgumentList "--factory-startup -b -P opus_filme.py -- $G $Modo ${de}:$ate $Pct" `
        -RedirectStandardOutput "$logs\${Modo}_$de.log" -RedirectStandardError "$logs\${Modo}_${de}_err.log" -NoNewWindow -PassThru
}
$procs | Wait-Process
# "strokes set empty" is Freestyle noise on shots with no outlines; the original script filters it too
Select-String -Path "$logs\${Modo}_*.log" -Pattern 'Error|Traceback' | Where-Object { $_.Line -notmatch 'strokes' } |
    Select-Object -First 5 | ForEach-Object { $_.Line }
$sub = if ($Modo -eq 'mascara') { 'mascara' } else { '' }
$n = (Get-ChildItem (Join-Path $K "render_tripo\opus\$G\$sub") -Filter '*.png' -ErrorAction SilentlyContinue).Count
"[render] $G $Modo $Fx done: $n png in folder"
