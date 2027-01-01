from pathlib import Path
import sys, shutil, subprocess
app = Path(sys.argv[1])
def insert(name, key, extra):
    p=app/name
    data=p.read_text()
    if data.count(key)!=1:
        raise SystemExit('Unexpected layout in '+name+': '+key)
    p.write_text(data.replace(key,key+'\n'+extra,1))
if '112)' in (app/'session').read_text() or 'F8"' in (app/'Main.qml').read_text():
    raise SystemExit('Possible F8 or launch code conflict. Check before continuing.')
insert('Main.qml','id: win','''    Shortcut {
        sequence: "F8"
        enabled: win.modal === "" && !win.bootAnimating && !win.galleryOpen && !win.busy
        onActivated: { console.log("[KX-CUBE] F8"); Qt.exit(112) }
    }''')
insert('session','case "$result" in','''    112)
        echo "[KX-CUBE] Launch request"
        python3 -B /run/kinetix/cube-start.py
        continue
        ;;''')
subprocess.run(['bash','-n',str(app/'session')],check=True)
shutil.copy2('kx-cube/Cube.qml',app/'Cube.qml')
shutil.copy2('kx-cube/start.py',app/'cube-start.py')
shutil.copy2(sys.argv[2],app/'cube')
