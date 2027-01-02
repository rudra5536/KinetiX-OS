import re,sys,subprocess,json
from pathlib import Path
sys.path.insert(0,str(Path('horizon-6087').resolve()))
from patch import read_archive,once
work=Path(sys.argv[1])
old=read_archive(work/'init.gz')
out=work/'patch/app'
out.mkdir(parents=True)
def get(name):return old[name].decode()
s=get('session')
for code,game in [(110,'2048'),(111,'mrboom')]:
    s,n=re.subn(r'asplayer python3 -B +/run/kinetix/retro_runtime.py '+game,'python3 -IB /run/kinetix/control.py '+str(code),s)
    if n!=1:raise SystemExit('Unexpected retro launcher')
s=once(s,'asplayer python3 -B /run/kinetix/launch-game.py "$result"','python3 -IB /run/kinetix/control.py "$result"')
k=get('kx85.py')
k=once(k,'if p.wait(timeout=seconds):',"""if args[:2]==['/usr/bin/bash','/run/client.sh']:
            import runpy
            runpy.run_path('/run/kinetix/control.py')['watch'](p,sys.argv[1])
        elif p.wait(timeout=seconds):""")
if "sys.argv[1]" not in get('kx85.py'):raise SystemExit('Expected 6087')
for name,content in [('session',s),('kx85.py',k),('control.py',Path('horizon-6088/control.py').read_text())]:
    f=out/name
    f.write_text(content)
    f.chmod(0o755 if name=='session' else 0o644)
    if name=='session':subprocess.run(['bash','-n',str(f)],check=True)
    else:compile(content,name,'exec')
titles={str(i['launchCode']):i['title'] for i in json.loads(get('game-index.json'))}
titles.update({'110':'2048','111':'Mr. Boom','112':'Firefox','113':'Freedoom'})
(work/'titles.json').write_text(json.dumps(titles))
print('Configured',titles)
