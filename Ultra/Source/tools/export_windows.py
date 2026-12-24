"""Build an unsigned Windows x64 release with the official Godot 4.7.2 editor.

Native: python tools/export_windows.py --godot /path/to/godot
Use the matching standard export templates. On Linux --tpz also accepts the
official archive and installs just the Windows tools in a local build cache.
"""
import argparse
import hashlib
import os
from pathlib import Path
import shutil
import struct
import subprocess
import sys
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parent.parent
VERSION = "4.7.2.stable"
# https://github.com/godotengine/godot-builds/releases/download/4.7.2-stable/SHA512-SUMS.txt
# Godot_v4.7.2-stable_export_templates.tpz
EXPECTED = ("ca4d71c4d7b81dfc15d1a98baa07534aa95b03fdda78a0075b06672e1648d2e5"
            "f40980c9adc28d23e1b92e732ee7bf3461997aa804af74ec2fcd7a93ccb84079")


def prepare(archive: Path, data: Path) -> None:
    checksum = hashlib.sha512()
    with archive.open('rb') as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b''):
            checksum.update(chunk)
    if checksum.hexdigest() != EXPECTED:
        raise SystemExit("Incorrect template SHA-512. Expected the official 4.7.2 stable non-Mono release.")
    dest = data / "godot" / "export_templates" / VERSION
    dest.mkdir(parents=True, exist_ok=True)
    with ZipFile(archive) as packed:
        if packed.read('templates/version.txt').decode().strip() != VERSION:
            raise SystemExit("Wrong template version")
        for name in ['version.txt', 'icudt_godot.dat', 'windows_release_x86_64.exe',
                     'windows_debug_x86_64.exe', 'windows_debug_x86_64_console.exe',
                     'windows_release_x86_64_console.exe']:
            with packed.open('templates/' + name) as source, (dest / name).open('wb') as target:
                shutil.copyfileobj(source, target)


def validate_pe(exe: Path) -> None:
    with exe.open('rb') as f:
        if f.read(2) != b'MZ':
            raise SystemExit("Invalid EXE signature")
        f.seek(60)
        f.seek(struct.unpack('<I', f.read(4))[0])
        if f.read(6) != b'PE\0\0\x64\x86':
            raise SystemExit("Expected an x86-64 PE")


def validate(exe: Path) -> None:
    validate_pe(exe)
    module = exe.with_name("ridge_lattice.dll")
    validate_pe(module)
    if module.read_bytes() != (ROOT / "native" / module.name).read_bytes():
        raise SystemExit("Exported chassis module differs from the project DLL")
    print(f"Verified {module.name} ({module.stat().st_size:,} bytes)")
    pck = exe.with_suffix('.pck')
    with pck.open('rb') as f:
        if f.read(4) != b'GDPC':
            raise SystemExit("Expected a separate Godot resource pack")
    print(f"Verified {exe.name} ({exe.stat().st_size:,} bytes) and "
          f"{pck.name} ({pck.stat().st_size:,} bytes)")


def main() -> None:
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument('--godot', default='godot', help="Editor executable, preferably the console build on Windows")
    cli.add_argument('--out', type=Path, default=ROOT / 'build' / 'Windows', help="Output directory")
    cli.add_argument('--tpz', type=Path, help="Official template archive (Linux only)")
    args = cli.parse_args()
    out = args.out.resolve()
    out.mkdir(parents=True, exist_ok=True)
    if ROOT in out.parents:
        (out / '.gdignore').touch()
    if args.tpz:
        if not sys.platform.startswith("linux"):
            cli.error("Use Godot’s installed templates for Windows and macOS builds.")
        local = ROOT / "build" / ".godot-data"
        prepare(args.tpz, local)
        os.environ["XDG_DATA_HOME"] = str(local)
    engine = shutil.which(args.godot)
    if not engine:
        cli.error("Godot executable not found, specify --godot <full editor path>.")
    engine = str(Path(engine).absolute())
    version = subprocess.check_output([engine, '--version'], text=True).strip()
    if not version.startswith(VERSION + '.'):
        cli.error(f"Build requires {VERSION}, got {version!r}.")
    cmd = [engine, '--headless', '--path', str(ROOT)]
    subprocess.run(cmd + ['--import'], check=True)
    exe = out / 'Ridgeway.exe'
    subprocess.run(cmd + ['--export-release', 'Windows Desktop', str(exe)], check=True)
    validate(exe)
    shutil.copyfile(ROOT / 'tools' / 'Ridgeway-OpenGL.cmd', out / 'Ridgeway-OpenGL.cmd')
    (out / 'README-RU.txt').write_text((ROOT / 'README.md').read_text(encoding='utf-8'),encoding='utf-8-sig',newline='\r\n')
    for doc in (ROOT / 'tools' / 'licenses').glob('*.txt'):
        shutil.copyfile(doc, out / doc.name)


if __name__ == "__main__":
    main()
