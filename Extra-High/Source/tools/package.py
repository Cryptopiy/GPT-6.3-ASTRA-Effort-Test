from pathlib import Path
import zipfile,sys,shutil
out=Path(sys.argv[1]).resolve()
out.mkdir(parents=True,exist_ok=True)
win=Path('../win')
(win/'Solara-OpenGL.cmd').write_bytes(b'@echo off\r\ncd /d "%~dp0"\r\nstart "" "%~dp0Solara.exe" --rendering-method gl_compatibility --windowed --resolution 1280x720 -- --lite\r\n')
(win/'README-RU.txt').write_bytes(Path('HOW_TO_PLAY.txt').read_text(encoding='utf8').replace('\n','\r\n').encode('utf-8-sig'))
with zipfile.ZipFile(out/'Solara-Windows-x64.zip','w',zipfile.ZIP_DEFLATED,compresslevel=8) as z:
 for path in sorted(win.rglob('*')):
  if path.is_file():z.write(path,Path("Solara")/path.relative_to(win))
with zipfile.ZipFile(out/'Solara-Windows-x64.zip') as z:
 assert z.testzip() is None
 print(z.namelist())
