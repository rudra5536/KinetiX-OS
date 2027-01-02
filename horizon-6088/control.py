"""Guest side. One child session per launch. No command strings or PIDs from the viewer."""
import os, signal, sys, json, subprocess, time, tty, select, secrets
from pathlib import Path

def sample():
    fields=list(map(int,Path('/proc/stat').read_text().splitlines()[0].split()[1:9]))
    mem={k:int(v.split()[0]) for k,v in (line.split(':',1) for line in Path('/proc/meminfo').read_text().splitlines())}
    return sum(fields),sum(fields[3:5]),(mem['MemTotal']-mem['MemAvailable'])//1024

def watch(p,code,port='/dev/ttyS1'):
    if p.poll() is not None:return p.returncode
    if os.getpgid(p.pid)!=p.pid or p.pid==os.getpgrp():raise RuntimeError('Expected isolated child')
    def send(sig):
        if p.poll() is None:
            try:os.killpg(p.pid,sig)
            except ProcessLookupError:pass
    try:
        fd=os.open(port,os.O_RDWR|os.O_NOCTTY|os.O_NONBLOCK)
        tty.setraw(fd)
    except OSError as e:
        print('[KX88] Control port unavailable',e,flush=True)
        return p.wait()
    key=secrets.token_hex(8)
    state='running'
    print('[KX88] Watching',code,p.pid,flush=True)
    last=sample()
    cpu=0
    def report():
        msg=json.dumps(dict(id=key,code=int(code),state=state,cpu=cpu,ram=last[2]),separators=(',',':'))
        try:os.write(fd,('KX88 '+msg+'\n').encode())
        except OSError:pass
    buf=b''
    due=0
    try:
        while p.poll() is None:
            if time.monotonic()>=due:
                now=sample()
                cpu=max(0,min(100,round(100*(1-(now[1]-last[1])/max(1,now[0]-last[0])))))
                last=now
                report()
                due=time.monotonic()+1
            if not select.select([fd],[],[],0.15)[0]:continue
            try:data=os.read(fd,512)
            except BlockingIOError:continue
            if not data:
                time.sleep(.2)
                continue
            buf=(buf+data)[-1024:]
            while b'\n' in buf:
                line,buf=buf.split(b'\n',1)
                token,_,op=line.partition(b' ')
                if token!=key.encode():continue
                if op==b'pause' and state=='running':
                    send(signal.SIGSTOP)
                    state='paused'
                elif op==b'resume' and state=='paused':
                    send(signal.SIGCONT)
                    state='running'
                elif op==b'exit' and state in ('running','paused'):
                    send(signal.SIGCONT)
                    send(signal.SIGTERM)
                    state='exiting'
                elif op==b'force':
                    send(signal.SIGKILL)
                    state='exiting'
                else:continue
                print('[KX88]',code,op.decode(),flush=True)
                report()
        return p.returncode
    finally:
        if state=='paused':send(signal.SIGCONT)
        state='ended'
        report()
        os.close(fd)
        print('[KX88] Session ended',code,flush=True)

def console():
    code=int(sys.argv[1])
    if code in (110,111):
        args=['retro_runtime.py',{110:'2048',111:'mrboom'}[code]]
    elif 40<=code<100:
        args=['launch-game.py',str(code)]
    else:raise SystemExit('Invalid game code')
    p=subprocess.Popen(['setpriv','--reuid=1000','--regid=1000','--clear-groups','--no-new-privs','python3','-B','/run/kinetix/'+args[0],args[1]],start_new_session=True)
    try:return watch(p,code)
    finally:
        try:os.killpg(p.pid,signal.SIGKILL)
        except ProcessLookupError:pass
        p.wait()
if __name__=='__main__':sys.exit(console())
