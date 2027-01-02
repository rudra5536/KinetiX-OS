from pathlib import Path
import sys,gzip,json,subprocess,re,shutil
here=Path(__file__).resolve().parent

def once(s,a,b):
    if s.count(a)!=1: raise ValueError('Unexpected source layout near '+repr(a))
    return s.replace(a,b,1)

def read_archive(path):
    buf=gzip.decompress(path.read_bytes())
    i=0
    out={}
    while i<len(buf):
        while i<len(buf) and not buf[i]: i+=1
        if i==len(buf):break
        if buf[i:i+6] not in (b'070701',b'070702'): raise ValueError('Expected newc initramfs')
        n=int(buf[i+94:i+102],16)
        size=int(buf[i+54:i+62],16)
        key=buf[i+110:i+109+n].decode(errors='replace').lstrip('./')
        i=(i+110+n+3)&~3
        if key.startswith('app/') and size: out[key[4:]]=buf[i:i+size]
        i=(i+size+3)&~3
    return out

def patch_main(s):
    s=once(s,'id: win\n','id: win\n'+(here/'ui.inc').read_text())
    s=once(s,'Qt.exit(game.launchCode)','win.kxOpen(game.launchCode, "Opening " + game.title)')
    for code,title in [(110,'2048'),(111,'Mr. Boom')]:
        s=once(s,f'Qt.exit({code})',f'win.kxOpen({code}, "Opening {title}")')
    s=once(s,'function launchTitle(game) {','''function launchTitle(game) {
        if (game && game.id === "freedoom") {
            libraryPreferences.sync()
            win.kxOpen(113,"Opening Freedoom")
            return
        }''')
    match=re.search(r'Keys\.onPressed\s*:\s*event\s*=>\s*\{',s)
    if not match:raise ValueError('Keyboard handler missing')
    s=s[:match.end()]+'''
        if (win.kxCode !== -1) { event.accepted=true; return }
        if (win.modal === "" && !win.galleryOpen && !win.showMenu && event.key === Qt.Key_F6) {
            win.kxOpen(112,"Opening Firefox"); event.accepted=true; return
        }
        '''+s[match.end():]
    s=once(s,'if (navFocus) {','''if (navFocus) {
            if (kxGlobe) {
                kxGlobe=false
                if (k==="ok") { win.kxOpen(112,"Opening Firefox"); return }
                if (k==="left" || k==="right") { tabFocus=k==="left"?3:0; return }
            } else if ((tabFocus===3 && k==="right") || (tabFocus===0 && k==="left")) {
                kxGlobe=true
                return
            }''')
    s=once(s,'navigationFocused: win.navFocus','navigationFocused: win.navFocus && !win.kxGlobe') if s.count('navigationFocused: win.navFocus')==1 else s.replace('navigationFocused: win.navFocus','navigationFocused: win.navFocus && !win.kxGlobe',1)
    s=once(s,'function navigate(index) {','function navigate(index) {\n        win.kxGlobe=false')
    s=once(s,'currentTab: win.page === 4 ? 1 : win.page',(here/'globe.inc').read_text()+'                currentTab: win.page === 4 ? 1 : win.page')
    return s

def session(s):
    start=s.index('echo "[KX85] Native test before LinuxFB"')
    end=s.index('echo "[KX85] Starting original LinuxFB session"',start)
    s=s[:start]+'''echo "[KX87] Console first"
modprobe virtio_gpu || true
''' +s[end:].split('\n',1)[1]
    s=once(s,'case "$result" in','''case "$result" in
    112|113)
        echo "[KX87] Request $result"
        python3 -IB /run/kinetix/kx85.py "$result" || echo "[KX87] Native launch failed"
        chown 1000:1000 /dev/dri/card* /dev/input/event* 2>/dev/null || true
        echo "[KX87] Returning to console"
        continue
        ;;''')
    # Preserve the original fallback, including the input and DRM alias setup.
    return s.replace('*ouse*) export QT_QPA_EVDEV_MOUSE_PARAMETERS=', '*ablet*) kxtablet=/dev/input/${i##*/};;\n *ouse*) export QT_QPA_EVDEV_MOUSE_PARAMETERS=').replace('cd /run/kinetix\n','[ -z "${kxtablet:-}" ] || export QT_QPA_EVDEV_MOUSE_PARAMETERS="$kxtablet"\ncd /run/kinetix\n',1)

def stage(tmp):
    from PIL import Image,ImageDraw,ImageFont
    files=read_archive(tmp/'init.gz')
    def get(n):return files[n].decode()
    app=tmp/'patch/app'
    app.mkdir(parents=True)
    def put(n,s,mode=0o644):
        p=app/n
        p.write_text(s)
        p.chmod(mode)
        if n.endswith('.sh') or n=='session':subprocess.run(['bash','-n',str(p)],check=True)
        if n.endswith('.py'):compile(s,n,'exec')
    put('session',session(get('session')),0o755)
    put('Main.qml',patch_main(get('Main.qml')))
    games=json.loads(get('game-index.json'))
    if any(g['id']=='freedoom' or g['launchCode'] in [112,113] for g in games):raise ValueError('Catalog collision')
    art=Path('system/native-apps/freedoom')
    dest=app/'games/freedoom'
    dest.mkdir(parents=True)
    entry=dict(id='freedoom',title='Freedoom: Phase 1',developer='Freedoom contributors',genre='First-person shooter',mode='Single player',version='0.13.0',description='Fight through four episodes of monster-filled bases and forgotten ruins.',installed=True,favorite=False,launchCode=113)
    for name in ['cover.jpg','hero.jpg','logo.png']:
        Image.open(art/name).verify()
        shutil.copyfile(art/name,dest/name)
        entry[name.split('.')[0]]='file:///run/kinetix/games/freedoom/'+name
    shutil.copytree(art/'licenses',dest/'licenses')
    games.append(entry)
    put('game-index.json',json.dumps(games,indent=2))
    put('GameCatalog.js','.pragma library\nvar games = '+json.dumps(games)+';\n')
    k=get('kx85.py')
    k=once(k,'import os,signal','import sys\nimport os,signal')
    k=once(k,"'/run/client.sh',card]", "'/run/client.sh',card,sys.argv[1]]")
    k,n=re.subn(r'\],\s*1800,\s*preexec_fn=jailed','],None,preexec_fn=jailed',k)
    if not n:raise ValueError('Expected 6086 supervisor')
    put('kx85.py',k)
    m=get('mount-test.sh')
    if 'apps.sfs' not in m:raise ValueError('Use the working apps ISO')
    put('mount-test.sh',m+'''
cp /run/kinetix/kx-splash /run/kx85/run/kx-splash
chmod 755 /run/kx85/run/kx-splash
cp /run/kinetix/kx-*.bmp /run/kx85/run/
''',0o755)
    client=get('client.sh').split('echo "[KX86] WAYLAND ONLINE"')[0]
    if 'wayland-info' not in client or 'Starting Firefox' in client:raise ValueError('Unexpected client')
    client=once(client,'weston '+chr(92),'''cfg=--no-config
if [ "$2" = 113 ]; then
    printf '[output]\\nname=Virtual-1\\nmode=800x600\\n' > /tmp/kx-game.ini
    cfg=--config=/tmp/kx-game.ini
fi
weston '''+chr(92))
    client=once(client,'--socket=kx86 '+chr(92)+'\n    --no-config','--socket=kx86 "$cfg"')
    put('client.sh',client+(here/'client-tail.sh').read_text(),0o755)
    subprocess.run(['gcc','-Os',str(here/'splash.c'),'-ldl','-o',str(app/'kx-splash')],check=True)
    globe=Image.new('RGBA',(100,100))
    draw=ImageDraw.Draw(globe)
    for rect in [(7,7,93,93),(31,7,69,93)]:draw.ellipse(rect,outline='white',width=7)
    draw.line((8,50,92,50),fill='white',width=7)
    globe.save(app/'kx87-globe.png')
    import io
    font=ImageFont.truetype(io.BytesIO(files['fonts/KinetiXSans-SemiBold.ttf']),22)
    mark=Image.open(io.BytesIO(files['mark.png'])).convert('RGBA')
    mark.thumbnail((72,72))
    for code,label in [('112','Opening Firefox'),('113','Opening Freedoom'),('return','Returning to KinetiX')]:
        pic=Image.new('RGB',(640,320),'#0b1018')
        pic.paste(mark,((640-mark.width)//2,80),mark)
        d=ImageDraw.Draw(pic)
        d.text((320,185),label,fill='#f4f7fc',font=font,anchor='mm')
        d.rounded_rectangle((298,221,342,224),radius=2,fill='#30c5f4')
        pic.save(app/f'kx-{code}.bmp')
    for p in app.rglob('*'):
        if p.is_dir():p.chmod(0o755)
        elif p.name!='kx-splash':p.chmod(0o644 if p.suffix not in ['.sh'] and p.name!='session' else 0o755)
    print('Staged',len(games),'Library games and Firefox')
if __name__=='__main__':stage(Path(sys.argv[1]))
