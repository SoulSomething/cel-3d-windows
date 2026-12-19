# cel-3d-windows

A Claude skill that installs [animacao-cel-3d](https://github.com/99phx/estilo-zelva) on Windows and runs its glass
example ("O vidro que não estilhaça") end to end: dependencies, project setup, Blender preparation, render and the
final 30 s vertical cartoon video, as a 40% preview first and at full 1080x1920 on request.

## Install

Copy this folder to `%USERPROFILE%\.claude\skills\cel-3d-windows\`, or upload the packaged `.skill` file where you
manage your Claude skills. Then ask Claude something like "install estilo-zelva and run the glass example".

## Contents

| file | what it does |
|---|---|
| `SKILL.md` | the workflow Claude follows |
| `references/windows-pitfalls.md` | every Windows-specific failure met, with cause and fix, plus measured timings |
| `scripts/check_env.ps1` | finds the skill, Blender, a Python with numpy/pillow/opencv/scipy, ffmpeg |
| `scripts/install_skill.ps1` | installs animacao-cel-3d and its reviewer subagents from the GitHub zip (no git needed) |
| `scripts/setup_project.ps1` | creates the project with the Windows fixes (render script, Arial subtitles) |
| `scripts/opus_render.ps1` | PowerShell port of the example's bash render script, 4 Blenders in parallel |
| `scripts/run_vidro.ps1` | runs each stage: preview, prepare, render, assemble, verify |

Requires Windows PowerShell 5.1, Blender 4.2+ (tested with 5.3.1), Python 3.9+ and ffmpeg.
