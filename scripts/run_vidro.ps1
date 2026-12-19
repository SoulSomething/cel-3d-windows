# Runs one stage of the glass ("vidro") example in a project made by setup_project.ps1.
# usage: powershell -NoProfile -ExecutionPolicy Bypass -File run_vidro.ps1 -Project <dir> -Stage <stage> [-Pct 40] [-Python <exe>]
# stages, in order:
#   preview   set preview, 4 stills, ~1 min        -> <project>/previas/cenario/dourada_*.png
#   prepare   both scenes in parallel, ~15-20 min  -> poses, cameras, automatic check; prints AVISO/[medir] summary
#   render    frames + blur masks, both scenes     -> render_tripo/opus/<group>/q###.png and mascara/m###.png
#   assemble  subtitles, blur, sound, mp4, ~1-10 min -> <project>/video/vidro_opus_30s.mp4
#   verify    duration, resolution, frame sizes, 2 stills -> <project>/previas/stills/
# Long stages: run them in the background and wait for the notification.
param([Parameter(Mandatory)][string]$Project,
      [Parameter(Mandatory)][ValidateSet('preview', 'prepare', 'render', 'assemble', 'verify')][string]$Stage,
      [int]$Pct = 40, [string]$Python = 'python')
$ErrorActionPreference = 'Stop'
$proj = (Resolve-Path $Project).Path
$bl = Join-Path $proj 'blender'
$groups = 'opus_acidente', 'opus_teste'
$blenderExe = $env:BLENDER
if (-not $blenderExe) {
    $blenderExe = Get-ChildItem 'C:\Program Files\Blender Foundation\Blender *\blender.exe' -ErrorAction SilentlyContinue |
        Sort-Object { [version](($_.Directory.Name -replace '[^0-9.]', '') + '.0') } -Descending |
        Select-Object -First 1 -ExpandProperty FullName
}
Set-Location $bl
$t0 = Get-Date
function Elapsed { "{0:N0} min" -f ((Get-Date) - $t0).TotalMinutes }

switch ($Stage) {
    'preview' {
        # Blender resolves a relative "../previas" from the drive root (C:\previas), not from the cwd: pass an absolute path.
        $dst = Join-Path $proj 'previas\cenario'
        New-Item -ItemType Directory -Force $dst | Out-Null
        & $blenderExe --factory-startup -b -P opus_previa.py -- dourada $dst $Pct *> (Join-Path $proj 'previa.log')
        Select-String -Path (Join-Path $proj 'previa.log') -Pattern 'Traceback' | Select-Object -First 3 | ForEach-Object Line
        Get-ChildItem $dst -Filter *.png | ForEach-Object { "STILL=$($_.FullName)" }
        "[preview] $(Elapsed)"
    }
    'prepare' {
        $ps = @(foreach ($g in $groups) {
            Start-Process -FilePath $blenderExe -ArgumentList "--factory-startup -b -P opus_filme.py -- $g preparar $Pct" `
                -RedirectStandardOutput (Join-Path $proj "prep_$g.log") -RedirectStandardError (Join-Path $proj "prep_${g}_err.log") -NoNewWindow -PassThru
        })
        $ps | ForEach-Object { $null = $_.Handle }   # without touching Handle, ExitCode comes back empty in PS 5.1
        $ps | Wait-Process
        for ($i = 0; $i -lt $groups.Count; $i++) {
            $g = $groups[$i]
            $log = Join-Path $proj "prep_$g.log"
            "=== $g exit $($ps[$i].ExitCode)"
            $av = Select-String -Path $log -Pattern 'AVISO' | ForEach-Object Line
            $av | Group-Object | ForEach-Object { "  {0}x {1}" -f $_.Count, $_.Name }
            Select-String -Path $log, (Join-Path $proj "prep_${g}_err.log") -Pattern 'Traceback' | Select-Object -First 3 | ForEach-Object { "  $($_.Line)" }
            "  [medir] lines: " + (Select-String -Path $log -Pattern '\[medir\]').Count
        }
        "[prepare] $(Elapsed)"
    }
    'render' {
        # A full-size pass overwrites the preview frames; keep the preview video if there is one.
        $vid = Join-Path $proj 'video\vidro_opus_30s.mp4'
        $keep = Join-Path $proj "video\vidro_opus_30s_previa.mp4"
        if ($Pct -ge 100 -and (Test-Path $vid) -and -not (Test-Path $keep)) { Copy-Item $vid $keep; "[keep] $keep" }
        foreach ($g in $groups) {
            foreach ($m in 'render', 'mascara') {
                $s = Get-Date
                & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $bl 'opus_render.ps1') $g $Pct $m
                "  (${m} ${g}: {0:N0} min)" -f ((Get-Date) - $s).TotalMinutes
            }
        }
        "[render] $(Elapsed)"
    }
    'assemble' {
        $env:PYTHONIOENCODING = 'utf-8'
        & $Python opus_montar.py 2>&1 | Select-Object -Last 6
        if ($LASTEXITCODE) { throw "opus_montar.py failed ($LASTEXITCODE)" }
        "[assemble] $(Elapsed)"
    }
    'verify' {
        $vid = Join-Path $proj 'video\vidro_opus_30s.mp4'
        if (-not (Test-Path $vid)) { throw "No video yet: $vid" }
        ffprobe -v error -show_entries format=duration:stream=codec_name,width,height -of compact $vid
        # Read width x height from each PNG header (bytes 16-23, big-endian): catches frames left over from another pass.
        function PngSize($p) {
            $fs = [IO.File]::OpenRead($p); try { $b = New-Object byte[] 24; [void]$fs.Read($b, 0, 24) } finally { $fs.Close() }
            $w = ([int]$b[16] -shl 24) -bor ([int]$b[17] -shl 16) -bor ([int]$b[18] -shl 8) -bor [int]$b[19]
            $h = ([int]$b[20] -shl 24) -bor ([int]$b[21] -shl 16) -bor ([int]$b[22] -shl 8) -bor [int]$b[23]
            "${w}x$h"
        }
        foreach ($g in $groups) {
            $f = @(Get-ChildItem (Join-Path $bl "render_tripo\opus\$g") -Filter 'q*.png')
            $by = @($f | Group-Object { PngSize $_.FullName })   # @() so .Count is the number of sizes, not frames
            $desc = ($by | ForEach-Object { "$($_.Count) at $($_.Name)" }) -join ', '
            "${g}: $($f.Count) frames ($desc)$(if ($by.Count -gt 1) { ' WARNING: mixed sizes, re-render the stale ones' })$(if ($f.Count -ne 360) { ' WARNING: expected 360' })"
        }
        $st = Join-Path $proj 'previas\stills'
        New-Item -ItemType Directory -Force $st | Out-Null
        foreach ($s in 4, 22) { ffmpeg -v error -y -ss $s -i $vid -frames:v 1 -vf scale=-1:960 (Join-Path $st "t$s.png"); "STILL=" + (Join-Path $st "t$s.png") }
        "VIDEO=$vid"
    }
}
