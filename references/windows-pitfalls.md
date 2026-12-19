# Windows pitfalls met running animacao-cel-3d

Each entry: what you see, why, and the fix. The bundled scripts already apply every fix; this is for when you run
commands by hand or adapt the method to a new film.

## Outputs appear in `C:\previas` instead of the project
**Seen:** `opus_previa.py -- dourada ../previas/cenario 40` reported `Saved: 'C:\previas\cenario\dourada_geral.png'`.
**Why:** Blender resolves that relative path from the drive root, not from the shell's current directory.
**Fix:** always pass absolute output paths to Blender scripts. Move stray files back with `Move-Item`. Deleting the
leftover `C:\previas` may be blocked by the session's safety rules (a top-level folder of C:); tell the user they can
delete it themselves. `opus_filme.py` itself is safe: it builds its paths from `__file__`.

## Render produced 90 of 360 frames, no error
**Seen:** `[render] opus_acidente render done: 90 frames`, and only `render_0.log` in the logs folder.
**Why:** PowerShell variable names ignore case. A literal port of `opus_render.sh` used `$A`/`$a` and `$B`/`$b`
for the range and the chunk, which are the same variables, so after the first chunk the loop's bounds were overwritten.
The same trap hides anywhere a script has, say, `$bl` (a folder) and `$BL` (blender.exe): writing one overwrites the
other, and `Set-Location` then fails on the .exe path.
**Fix:** distinct names (`$ini/$fim`, `$de/$ate`, `$blenderExe`) as in the bundled scripts. To fill the gap without redoing
work, render only the missing range: `opus_render.ps1 <group> <pct> render 90:360` (and `mascara` likewise).

## `Variable reference is not valid. ':' was not followed by a valid variable name character`
**Why:** in a double-quoted string, `"$g: done"` is read as a drive-qualified variable (`$g:`).
**Fix:** write `"${g}: done"`. Nothing ran when this fires, since it is a parse error for the whole command.

## Assembly crashes on the font
**Why:** `testes_montar.py` (imported by `opus_montar.py`) loads `/System/Library/Fonts/Supplemental/Futura.ttc`.
**Fix:** `setup_project.ps1` adds a fallback to `C:\Windows\Fonts\arialbd.ttf`. Other kit files hardcode macOS
fonts too (`lado_a_lado.py`, `folha_amplitude.py`, `levi_piloto_montar.py`, and `objetos_levi.py` via the
`DESENHO_FONTES` variable); patch the same way, or set `DESENHO_FONTES=C:\Windows\Fonts\`, if you use them.

## No `bash`, no `git`, no `claude` CLI
The example's render step is a bash script, the README installs with `git clone` or `claude plugin install`. None of
these are guaranteed on Windows. Use `opus_render.ps1` and `install_skill.ps1` (GitHub zip download).

## Python: packages missing although Python is installed
`python` may be a very new release with no wheels for opencv or scipy yet. `py -0p` lists every installed version;
`check_env.ps1` picks one that already has the four packages. Set `PYTHONIOENCODING=utf-8` before running the
kit's Python, since its output is Portuguese with accents.

## Blender install looks stuck
winget prints "The installer will request to run as administrator. Expect a prompt." and waits. The UAC prompt can
be behind other windows. The user has to click Yes; nothing else unblocks it.

## `ExitCode` is empty for processes started with `Start-Process -PassThru`
Windows PowerShell 5.1 quirk: read `$p.Handle` once right after starting, then `ExitCode` is filled in after
`Wait-Process`.

## Expected noise
- `Error: strokes set empty` in render logs: Freestyle with no outlines in a shot. Harmless; filtered out.
- `AVISO ... a mão E ficou a 10 cm de ponto local` (and 11 cm in `b_testa`) during `prepare`: known 1.0 flaws the
  example reproduces on purpose.
- Mask counts below 360 are normal: masks are only rendered for the shots that get the depth blur.

## Timings measured (Windows 11, Blender 5.3.1)
preview ~1 min; prepare both scenes in parallel 17 min; render at 40% ~30 min for frames + masks; at 100% 29 min;
assemble ~1 min at 40%, ~9 min at 100%. The author's Mac numbers in the skill (6 min per preparation) are a guide,
not a promise.
