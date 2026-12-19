---
name: cel-3d-windows
description: "Install the animacao-cel-3d skill (github.com/99phx/estilo-zelva) on Windows and run its glass example ('O vidro que não estilhaça') end to end: dependencies, project setup, Blender preparation, render, and the final 30 s vertical cartoon video, as a 40% preview first and at full 1080x1920 on request. Use this whenever someone on Windows wants to install or try estilo-zelva / animacao-cel-3d, run the vidro or glass example, render that cel-shaded Blender short, or fix it failing on Windows (bash scripts, macOS paths, missing Futura font, files landing in C:\\previas). Use it even if they only paste the repo URL and say 'install it' or 'run the example'."
---

# animacao-cel-3d on Windows: install and run the glass example

`animacao-cel-3d` makes cel-shaded cartoon shorts entirely with Python in Blender. It was written on a Mac, so on
Windows several steps break quietly. This skill is the path that worked: it takes a bare Windows PC to a finished
`vidro_opus_30s.mp4`, and it bundles scripts for each step so nothing has to be re-derived.

The skill's own `SKILL.md` (in Portuguese) is the authority on the method. Load it with the Skill tool once it is
installed; this skill only covers getting it to run on Windows. For a new story of the user's own (not the example),
hand over to `animacao-cel-3d` after setup.

All scripts are PowerShell 5.1 and live in `scripts/` next to this file (call it `SKILL_DIR`). Run each one as
`powershell -NoProfile -ExecutionPolicy Bypass -File SKILL_DIR\scripts\<name>.ps1 ...`.

## 1. Check the machine

Run `check_env.ps1`. It prints `KEY=value` lines: where the skill, Blender, a usable Python and ffmpeg are, free
disk space, and `READY=yes|no`. `PYTHON=` is an interpreter that already has numpy, pillow, opencv-python and
scipy. Use that exact path for every later Python step, because a brand-new Python (3.15 on the machine this was
built on) often has none of them while an older one (3.12) has all four.

## 2. Install what is missing (ask first)

Each of these downloads software, so get a clear yes from the user before running it, naming what and how big:

- **The skill** (~39 MB, mostly two example `.blend` characters): `install_skill.ps1 -Work <new empty temp dir>`.
  It fetches the GitHub zip (git is often absent on Windows, and `claude plugin install` needs the CLI), copies the
  skill to `~/.claude/skills/animacao-cel-3d` and the three reviewer subagents to `~/.claude/agents/`. It refuses to
  overwrite an existing install without `-Force`. Before telling the user what the skill is, read its README and
  SKILL.md; it has no hooks or MCP servers, and its scripts only launch Blender and ffmpeg when run.
- **Blender** (~400 MB): `winget install --id BlenderFoundation.Blender -e --silent --accept-package-agreements --accept-source-agreements --disable-interactivity`,
  in the background. It stops at a Windows administrator (UAC) prompt: tell the user to look for it and click Yes,
  because the install sits there until they do. winget may first uninstall an older Blender; mention it if it does.
- **Python packages**: `<python> -m pip install --user numpy pillow opencv-python scipy`, into the Python that
  `check_env.ps1` liked best (prefer one that already has some of them).
- **ffmpeg**: `winget install --id Gyan.FFmpeg -e` if missing.

## 3. Create the project

`setup_project.ps1 -Project <dir> -Python <PYTHON from step 1>`. It runs the skill's `novo_projeto.py` with the
glass and Sculta examples, copies `opus_render.ps1` into `<dir>\blender`, and makes subtitles fall back to Arial
Bold (the original points at the macOS Futura font and would crash at assembly). Only the project's copies change,
never the installed skill. Put the project where the user can find it (their chosen folder, or the session folder).

## 4. Run the example, stage by stage

`run_vidro.ps1 -Project <dir> -Stage <stage> [-Pct 40] [-Python <PYTHON>]`. Run the long stages with
`run_in_background` and wait for the notification instead of polling.

| stage | what it does | time measured on Windows |
|---|---|---|
| `preview` | 4 stills of the set with both characters | ~1 min |
| `prepare` | both scenes in parallel: poses, cameras, the automatic check | ~17 min |
| `render` | 720 frames + blur masks, 4 Blenders at a time | ~30 min at 40%, ~30 min at 100% |
| `assemble` | subtitles, blur, whip pans, grain, synthesized sound, mp4 | ~1 min at 40%, ~9 min at 100% |
| `verify` | duration, resolution, size of every frame, 2 stills | seconds |

After `preview`, look at one still (Read the PNG) before spending 17 minutes on `prepare`: it should show a flat
cel-shaded man in a blue room with peach window light. After `verify`, look at the two stills: yellow subtitles in
the lower third, a cracked flask, the hammer test. Then send the video with the file-sending tool.

**What to expect from `prepare`.** It prints repeated `AVISO` lines such as "a mão E ficou a 10 cm de ponto local"
(left hand ~10 cm from its target in the writing pose) and ~11 cm for the right hand in `b_testa`. The example
reproduces the 1.0 film frame for frame, known flaws included, so report these to the user as expected warnings
rather than stopping. A `Traceback` is a real failure. "strokes set empty" in any log is harmless Freestyle noise.

**Full size.** Start with 40% (fast, 432x768). When the user asks for the final version, run `render` and
`assemble` again with `-Pct 100` (no new `prepare` needed). `render` keeps the preview video as
`vidro_opus_30s_previa.mp4` before the new frames overwrite the old ones, and `verify` flags any frame left at
the old size. The final file is 1080x1920, 30 s, ~85 MB.

## When something goes wrong

Read `references/windows-pitfalls.md`. It lists every Windows-specific failure met while building this, with the
cause and fix, including files landing in `C:\previas`, a render that silently produced only a quarter of the frames,
and PowerShell parse errors in `"$var:"` strings.

## Beyond the example

The method's real value is its four review gates (automatic check, animation reviewer, blind reader, style judge).
They were not part of the example run. If the user wants them, or wants their own story, load `animacao-cel-3d`
and follow its flow; the Windows fixes above still apply (use `opus_render.ps1` instead of `opus_render.sh`,
absolute output paths for Blender, the Python from `check_env.ps1`).
