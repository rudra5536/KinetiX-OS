"""Local, offline-first console API. Only two demo players and a fixed catalog."""
import base64,collections,hashlib,hmac,json,os,re,secrets,shutil,time,urllib.request
from http.server import BaseHTTPRequestHandler,HTTPServer
from pathlib import Path
home=Path.home()
runtime=Path(os.getenv("XDG_RUNTIME_DIR","/tmp"))
backup=Path('/run/backup')
def write(f,data):
    p=f.with_suffix('.pending')
    with p.open('w') as dest:
        json.dump(data,dest);dest.flush();os.fsync(dest.fileno())
    p.replace(f)
def read(f,default):
    try:return json.loads(f.read_text())
    except (OSError,ValueError):return default
profile=home/'profile.json'
player=read(profile,{})
tries=collections.deque()
login=None
def derive(pin,salt):
    return hashlib.scrypt(pin.encode(),salt=bytes.fromhex(salt),n=2**14,r=8,p=1).hex()
def remote(path,body=None):
    url=('http://10.0.2.2:47822' if os.getenv('KXBRIDGE') else 'http://127.0.0.1:47822')+path
    request=urllib.request.Request(url,data=json.dumps(body).encode() if body else None,headers={'Content-Type':'application/json'})
    with urllib.request.urlopen(request,timeout=3) as r:return json.loads(r.read(32768))
def info():
    free=shutil.disk_usage(home).free//1048576
    return dict(name=player.get('name','Rudra'),locked='pin' in player,storage='Data disk' if os.getenv('KXDISK') else 'Live RAM',free=free,backup=bool(os.getenv('KXBACKUP')),linked='name' in player,platform=Path('/etc/os-release').read_text().split('PRETTY_NAME=')[-1].splitlines()[0].strip('"'))
from system_info import system_info

from store_backend import perform_store

from gallery_backend import gallery_action

def perform(op,d):
    global login,player
    if op=='info':return info()
    if op == "system-info":
        if login is None:
            return {"error": "Choose a player"}
        return system_info()

    if op=='logout':login=None;return {}
    if op=='guest':login=1;return {'ok':True}
    if op in ('enroll','unlock','pair'):
        now=time.monotonic()
        while tries and tries[0]<now-60:tries.popleft()
        if len(tries)>=5:return {'error':'Try again in a minute'}
        pin=d.get('pin','')
        if not re.fullmatch(r'[0-9]{6}',pin):return {'error':'Enter six digits'}
        tries.append(now)
        if op=='pair':
            if 'pin' in player and login!=0:return {'error':'Unlock the owner profile first'}
            res=remote('/api/redeem',{'code':pin})
            if not re.fullmatch('[A-Za-z0-9_]{3,16}',res.get('name','')):return {'error':'Expired or unknown link code'}
            player['name']=res['name'];write(profile,player);return info()
        if op=='enroll':
            if 'pin' in player:return {'error':'Profile already exists'}
            salt=secrets.token_hex(16)
            player.update(pin=derive(pin,salt),salt=salt)
            write(profile,player)
        elif 'pin' not in player or not hmac.compare_digest(player['pin'],derive(pin,player['salt'])):
            return {'error':'Incorrect PIN'}
        tries.clear();login=0;return {'ok':True,**info()}
    if login is None:return {'error':'Choose a player'}


    if op.startswith("gallery-"):

        if login is None:
            return {"error": "Choose a player"}

        if type(login) is int and login in (0, 1):
            gallery_player = login

        elif login == "guest":
            gallery_player = 1

        elif login == "owner":
            gallery_player = 0

        else:
            return {"error": "Unknown profile format"}

        return gallery_action(op, d, gallery_player)

    if op.startswith("store-"):
        return perform_store(op, d)

    if op=='catalog':
        t=time.monotonic()
        resp=remote('/api/catalog')
        return dict(published=[i for i in resp['published'] if type(i)==int and i in range(5)],ms=round((time.monotonic()-t)*1000))
    if op=='install':
        title=d.get('id')
        if title not in [3,4]:raise ValueError
        level=remote('/api/level/'+str(title))
        if level.get('id')!=title or type(level['speed']) not in (int,float) or not .003<=level['speed']<=.025:raise ValueError
        write(home/f'level{title}.json',dict(id=title,speed=level['speed']))
        return dict(speed=level['speed'])
    if op=='video':
        from video import movie
        frames=d['frames']
        if not isinstance(frames,list) or not 1<=len(frames)<=150:raise ValueError
        if any(type(i)!=int or not 0<=i<150 for i in frames):raise ValueError
        if shutil.disk_usage(home).free<64000000:return {'error':'Not enough free space'}
        name=f'clip-{login}-{int(time.time())}.avi'
        movie(home/name,[home/f'frame-{login}-{i}.jpg' for i in frames])
        return {'clip':name}
    if op=='list':
        return dict(shots=sorted([p.name for p in home.glob(f'capture-{login}-*.png') if re.fullmatch(r'capture-[01]-\d+.png',p.name)],reverse=True)[:30])
    if op in ('backup','restore'):
        if not os.getenv('KXBACKUP'):return {'error':'Attach a KXBACKUP volume'}
        file=backup/f'player-{login}.json'
        data=d.get('data') if op=='backup' else read(file,[])
        if not isinstance(data,list) or len(data)!=5 or not all(type(n)==int and 0<=n<1000000 for n in data):return {'error':'No valid backup found'}
        if op=='backup':write(file,data)
        return {'data':data}
    if op in ('stop','restart') and runtime==Path('/run/runtime'):
        (runtime/('kx-'+op)).mkdir(exist_ok=True);return {'ok':True}
    return {'error':'Unavailable'}
class Local(BaseHTTPRequestHandler):
    def log_message(self,*args):pass
    def do_POST(self):
        n=int(self.headers.get('Content-Length','0'))
        if self.headers.get('Host')!='127.0.0.1:47823' or self.headers.get('Origin') or self.headers.get_content_type()!='application/json' or not 0<n<=4096:
            return self.send_error(403)
        try:result=perform(self.path[1:],json.loads(self.rfile.read(n)))
        except (OSError,ValueError,KeyError,TypeError,AttributeError):result={'error':'Service unavailable. Check the portal or storage.'}
        data=json.dumps(result).encode()
        self.send_response(200);self.send_header('Content-Type','application/json');self.send_header('Content-Length',str(len(data)));self.end_headers();self.wfile.write(data)
if __name__=='__main__':HTTPServer(('127.0.0.1',47823),Local).serve_forever()
