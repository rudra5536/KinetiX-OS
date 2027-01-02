import sys,re,subprocess,json
from pathlib import Path
sys.path.insert(0,str(Path('horizon-6087').resolve()))
from patch import read_archive,once
work=Path(sys.argv[1])
old=read_archive(work/'init.gz')
out=work/'patch/app'
out.mkdir(parents=True)
s=old['session'].decode()
q=old['Main.qml'].decode()
if 'control.py' not in s or 'kxOpen(' not in q:raise SystemExit('Expected 6088 menu ISO')
# Match the existing profile initialization function, keeping its usual per-player setup.
marker=re.search(r'(?:win\.)?kxOwnerUnlocked\s*=\s*\(?\s*p\s*===?\s*0',q)
decls=list(re.finditer(r'function\s+(\w+)\s*\(\s*p\s*\)\s*\{',q[:marker.start()])) if marker else []
profile=decls[-1].group(1) if decls and marker.start()-decls[-1].end()<600 else ''
if not profile:
    print('Using explicit console-state restoration')
    login='win.player = r.player; win.picked = r.player; win.kxOwnerUnlocked = (r.player === 0); win.modal = ""; win.loadLibrary(); storePage.refresh()'
else:
    print('Profile setup:',profile)
    login='win.picked = r.player; win.'+profile+'(r.player)'
q=once(q,'onTriggered: Qt.exit(win.kxCode)','''onTriggered: {
            if (win.modal !== "" || win.kxCode < 0) {
                win.kxCode = -1
                win.kxMessage = ""
                return
            }
            console.log("KX89_READY " + win.kxCode + " " + win.player + " " + win.page + " " + (win.kxOwnerUnlocked ? 1 : 0))
            Qt.exit(win.kxCode)
        }''')
q=once(q,'property int kxCode: -1','''property int kxCode: -1
    Timer {
        interval: 1
        repeat: false
        running: !BootState.firstBoot && !!BootState.kxReturn
        onTriggered: {
            let r = BootState.kxReturn
            if (!r || win.modal !== "login") return
            '''+login+'''
            win.navigate(r.page)
            win.tabFocus = r.page
            win.navFocus = false
            console.log("[KX89] Profile restored")
        }
    }''')
# Anchor the native splash content independently of label width.
q=once(q,'anchors.centerIn: parent\n            spacing: 20','anchors.centerIn: parent\n            width: parent.width\n            spacing: 20')
s=once(s,"printf 'var firstBoot = true;","printf 'var firstBoot = true; var kxReturn = null;")
a=s.index(' asplayer python3 -B /run/kinetix/account.py ')
b=s.index(' case "$result" in',a)
line=s[a:s.index('\n',a)]
if 'Main.qml' not in line:raise SystemExit('Console launcher changed')
s=s[:a]+''' export QML_DISABLE_DISK_CACHE=1
 mkdir -p -m 700 /run/kx89-private
 rm -f /run/kx89-private/return
'''+line+''' 2>&1 | python3 -IB /run/kinetix/resume.py capture
 result=${PIPESTATUS[0]}
 printf 'var firstBoot = false; var kxReturn = null;\\n' > /run/kinetix/BootState.js
 kx_restore_ui() {
     python3 -IB /run/kinetix/resume.py "$result" > /run/kinetix/.boot-next &&
         mv /run/kinetix/.boot-next /run/kinetix/BootState.js
 }
''' +s[b:]
a=s.index(' case "$result" in')
b=s.index('if [ -d /run/runtime/kx-stop',a)
section=s[a:b]
section,n=re.subn(r'(?m)^([ \t]*)continue[ \t]*$',r'\1kx_restore_ui\n\1continue',section)
if n!=4:raise SystemExit('Expected four app return paths, found '+str(n))
s=s[:a]+section+s[b:]
(out/'session').write_text(s)
(out/'session').chmod(0o755)
subprocess.run(['bash','-n',str(out/'session')],check=True)
(out/'Main.qml').write_text(q)
(out/'resume.py').write_bytes(Path('horizon-6089/resume.py').read_bytes())
for p in [out/'Main.qml',out/'resume.py']:p.chmod(0o644)
print('[KX89] Patched all four return paths')
