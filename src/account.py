"""KinetiX console account bridge. Python standard library only."""
import os, sys, time, json, tempfile, secrets, subprocess, threading, re
from pathlib import Path
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib import request,error
BASE='https://kinetix-gules.vercel.app'
INFO=dict(device_name='KinetiX Console',os_version='0.3 Velocity',platform='linux-x86_64')
class NoRedirect(request.HTTPRedirectHandler):
    def redirect_request(self,*args): return None

def api(path,body=None,token=None):
    headers={'Accept':'application/json','Content-Type':'application/json'}
    if token: headers['Authorization']='Bearer '+token
    req=request.Request(BASE+'/api/device/'+path,None if body is None else json.dumps(body).encode(),headers)
    try: res=request.build_opener(NoRedirect).open(req,timeout=9)
    except error.HTTPError as e: res=e
    with res:
        try:
            data=json.loads(res.read(65536))
            if not isinstance(data,dict): raise ValueError
        except ValueError: data={'error':{'code':'unexpected_response'}}
        return res.status,data

def reason(d):
    err=d.get('error') or {}
    return err.get('code') if isinstance(err,dict) else str(err)

def valid(d):
    return (d.get('verification_uri')==BASE+'/link' and
            re.fullmatch('[A-HJ-NP-Z2-9]{8}',d.get('user_code','')) and
            isinstance(d.get('device_code'),str) and len(d['device_code'])>=32)

class Account:
    def __init__(self,folder):
        self.folder=Path(folder)
        self.file=self.folder/'session.json'
        self.lock=threading.Lock()
        self.pair=None
        self.cancelled=threading.Event()
    def save(self,s):
        self.folder.mkdir(mode=0o700,exist_ok=True)
        if self.folder.is_symlink(): raise ValueError
        os.chmod(self.folder,0o700)
        fd,tmp=tempfile.mkstemp(dir=self.folder)
        try:
            with os.fdopen(fd,'w') as f:
                json.dump(s,f)
                f.flush()
                os.fsync(f.fileno())
            os.replace(tmp,self.file)
            directory=os.open(self.folder,os.O_DIRECTORY)
            try: os.fsync(directory)
            finally: os.close(directory)
        finally:
            if os.path.exists(tmp): os.unlink(tmp)
    def clear(self):
        self.file.unlink(missing_ok=True)
        return dict(state='unlinked')
    def profile(self,u):
        name=str(u.get('display_name') or u.get('username') or 'Player')[:48]
        avatar=str(u.get('avatar_url') or '')
        if not re.match(r'^https://(lh[0-9]+\.googleusercontent\.com|firebasestorage\.googleapis\.com|kinetix-gules\.vercel\.app)/',avatar):
            avatar=''
        return dict(state='linked',name=name,avatar=avatar)
    def accept(self,d,old=None):
        uid=d['user']['id']
        if not uid or not d['device_id'] or not d['access_token'] or not d['refresh_token']: raise ValueError
        if old and (uid!=old['uid'] or d['device_id']!=old['device']): raise ValueError
        s=dict(access=d['access_token'],refresh=d['refresh_token'],device=d['device_id'],
               uid=uid,until=time.time()+min(900,int(d['expires_in']))-60)
        self.save(s)
        return s
    def run(self,op):
        if op=='cancel':
            self.cancelled.set()
            return dict(state='cancelled')
        with self.lock:
            try: return self.handle(op)
            except (OSError,TimeoutError): return dict(state='offline')
            except Exception: return dict(state='error')
    def handle(self,op):
        if op=='start':
            if self.file.exists(): return self.handle('status')
            self.cancelled.clear()
            self.pair=None
            began=time.monotonic()
            c,d=api('start',INFO)
            if self.cancelled.is_set(): return dict(state='cancelled')
            if c==429: return dict(state='limited')
            if c!=200 or not valid(d): return dict(state='setup')
            end=began+min(300,int(d['expires_in']))
            delay=max(5,int(d['interval']))
            self.pair=[d['device_code'],end,delay,time.monotonic()+delay]
            return dict(state='pending',code=d['user_code'],seconds=max(0,int(end-time.monotonic())),wait=delay)
        if op=='poll':
            p=self.pair
            now=time.monotonic()
            if not p or now>=p[1] or self.cancelled.is_set():
                self.pair=None
                return dict(state='expired')
            if now<p[3]: return dict(state='pending',wait=max(1,int(p[3]-now)+1))
            p[3]=now+p[2]
            c,d=api('poll',dict(device_code=p[0]))
            st=d.get('status')
            if st=='slow_down' or c==429:
                p[2]=max(p[2]+5,int(d.get('interval',5)))
                p[3]=time.monotonic()+p[2]
                return dict(state='pending',wait=p[2])
            if st=='pending' and c==200: return dict(state='pending',wait=p[2])
            self.pair=None
            if c==200 and st=='approved':
                if self.cancelled.is_set():
                    api('logout',{'scope':'device'},d['access_token'])
                    return dict(state='cancelled')
                self.accept(d)
                return self.profile(d['user'])
            return dict(state=st if st in ('expired','denied','invalid_device') else 'error')
        if op not in ('status','logout'): return dict(state='error')
        if not self.file.exists(): return dict(state='unlinked')
        if self.file.is_symlink() or self.folder.is_symlink(): raise ValueError
        s=json.loads(self.file.read_text())
        if s.get('rotating'):
            self.clear()
            return dict(state='relink')
        if time.time()<s['until']:
            c,d=api('me',token=s['access'])
            if c==200:
                if d['user']['id']!=s['uid'] or d['device']['id']!=s['device']: return self.clear()
                if op=='status': return self.profile(d['user'])
            elif c in (401,403) and reason(d)!='token_expired': return self.clear()
            elif c!=401: return dict(state='offline')
            else: s['until']=0
        if time.time()>=s['until']:
            self.save(dict(s,rotating=True))
            c,d=api('refresh',dict(refresh_token=s['refresh']))
            if c in (401,403): return self.clear()
            if c==429:
                self.save(s)
                return dict(state='limited')
            if c!=200:
                self.clear()
                return dict(state='relink')
            s=self.accept(d,s)
            if op=='status': return self.profile(d['user'])
        c,d=api('logout',dict(scope='device'),s['access'])
        if c==200 and d.get('status')=='logged_out': return self.clear()
        return dict(state='offline')

def launch(argv):
    # Scope the bridge to one shell process. Never send web tokens to Qt.
    key=secrets.token_hex(24)
    account=Account(Path.home()/'.kx-account')
    class Handler(BaseHTTPRequestHandler):
        def log_message(self,*args): pass
        def do_POST(self):
            if (self.headers.get('Host')!='127.0.0.1:'+str(self.server.server_port)
                or self.headers.get('Origin') not in (None,'null','file://')
                or not secrets.compare_digest(self.headers.get('X-KX-Local',''),key)):
                return self.send_error(403)
            data=json.dumps(account.run(self.path[1:])).encode()
            self.send_response(200)
            self.send_header('Content-Type','application/json')
            self.send_header('Cache-Control','no-store')
            self.send_header('Content-Length',str(len(data)))
            self.end_headers()
            self.wfile.write(data)
    try: server=ThreadingHTTPServer(('127.0.0.1',0),Handler)
    except OSError: return subprocess.call(argv)
    threading.Thread(target=server.serve_forever,daemon=True).start()
    return subprocess.call(argv+['--','kxbridge='+str(server.server_port)+'-'+key])

if __name__=='__main__':
    if sys.argv[1:]==['check']:
        try:
            c,d=api('start',INFO)
            if c==200 and valid(d):
                print('Pairing start OK. One unused code will expire automatically.')
            else:
                print('HTTP',c,reason(d) if reason(d) in ('database_not_configured','token_secret_not_configured','rate_limit_exceeded','unexpected_response') else 'check deployment')
                sys.exit(1)
        except Exception: sys.exit('Check DNS, network, clock and TLS certificates.')
    else: sys.exit(launch(sys.argv[1:]))
