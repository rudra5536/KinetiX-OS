"""Derive temporary test scripts from the existing graphics build and launcher."""
import sys
from pathlib import Path
out=Path(sys.argv[1])
def derive(name):
    data=Path('scripts',name).read_text()
    if 'builds/graphics-iso' not in data:
        raise SystemExit('Expected graphics ISO directory missing in '+name)
    return data.replace('builds/graphics-iso','builds/cube')
build=derive('build-032.sh')
run=derive('run-032.sh')
anchor='python3 scripts/game-catalog.py "$WORK/initramfs/app"'
if build.count(anchor)!=1 or 'graphics-init.sh' not in build:
    raise SystemExit('Unexpected graphics builder. No scripts changed.')
if '-snapshot' not in run or 'builds/cube/latest.iso' not in run or '6082' not in run:
    raise SystemExit('Expected snapshot launcher on 6082. No scripts changed.')
(out/'build').write_text(build.replace(anchor,anchor+'\npython3 kx-cube/stage.py "$WORK/initramfs/app" "$KX_CUBE_BIN"'))
(out/'run').write_text(run)
