import asyncio,json,sys,secrets,time,re
from pathlib import Path
from aiohttp import web,WSMsgType

async def make_app(root,socket,titles,vnc_port=5909):
    token=secrets.token_urlsafe(24)
    js=(root/'kx-menu.js').read_text().replace('KX88_TOKEN',token)
    (root/'kx-menu.js').write_text(js)
    active={}
    viewers=set()
    reader,writer=await asyncio.open_unix_connection(socket)
    async def status():
        try:
            while True:
                line=await reader.readline()
                if not line:break
                if not line.startswith(b'KX88 '):continue
                try:
                    d=json.loads(line[5:])
                    if not re.fullmatch('[0-9a-f]{16}',d['id']) or d['state'] not in ('running','paused','ended','exiting'):continue
                    d['title']=titles.get(str(d['code']),'Game')
                    d['cpu']=int(d['cpu']); d['ram']=int(d['ram'])
                except (KeyError,ValueError,TypeError):continue
                active.clear()
                if d['state']!='ended':active.update(d)
                if not viewers and active.get('state')=='paused':
                    writer.write((active['id']+' resume\n').encode())
                for ws in tuple(viewers):
                    try:await ws.send_json(active)
                    except (ConnectionError,RuntimeError):viewers.discard(ws)
        finally:
            active.clear()
            for ws in tuple(viewers):await ws.close()
    async def control(req):
        if not secrets.compare_digest(req.query.get('key','').encode(),token.encode()):raise web.HTTPForbidden()
        ws=web.WebSocketResponse(max_msg_size=512,heartbeat=12)
        await ws.prepare(req)
        viewers.add(ws)
        try:
            await ws.send_json(active)
            async for message in ws:
                if message.type!=WSMsgType.TEXT:continue
                key,_,cmd=message.data.partition(' ')
                if key!=active.get('id') or cmd not in ('pause','resume','exit','force'):continue
                writer.write((key+' '+cmd+'\n').encode())
                await writer.drain()
        finally:
            viewers.discard(ws)
            if not viewers and active.get('state')=='paused':
                writer.write((active['id']+' resume\n').encode())
        return ws
    async def vnc(req):
        if req.headers.get('Sec-Fetch-Site')=='cross-site':raise web.HTTPForbidden()
        ws=web.WebSocketResponse(protocols=['binary'],compress=False,max_msg_size=8388608)
        await ws.prepare(req)
        rd,wr=await asyncio.open_connection('127.0.0.1',vnc_port)
        async def upstream():
            async for msg in ws:
                if msg.type==WSMsgType.BINARY:
                    wr.write(msg.data)
                    await wr.drain()
        async def downstream():
            while True:
                chunk=await rd.read(131072)
                if not chunk:return
                await ws.send_bytes(chunk)
        tasks=[asyncio.create_task(f()) for f in (upstream,downstream)]
        try:await asyncio.wait(tasks,return_when=asyncio.FIRST_COMPLETED)
        finally:
            for t in tasks:t.cancel()
            await asyncio.gather(*tasks,return_exceptions=True)
            wr.close()
            await ws.close()
        return ws
    async def headers(req,resp):
        resp.headers['Cache-Control']='no-store'
        resp.headers['Cross-Origin-Resource-Policy']='same-origin'
    app=web.Application()
    app.on_response_prepare.append(headers)
    app.router.add_get('/kx-control',control)
    app.router.add_get('/websockify',vnc)
    async def index(req):raise web.HTTPFound('/vnc.html?autoconnect=true&path=websockify')
    app.router.add_get('/',index)
    app.router.add_static('/',root,show_index=False)
    task=asyncio.create_task(status())
    async def done(app):
        task.cancel()
        await asyncio.gather(task,return_exceptions=True)
        writer.close()
    app.on_cleanup.append(done)
    return app
if __name__=='__main__':
    web.run_app(make_app(Path(sys.argv[1]),sys.argv[2],json.loads(Path(sys.argv[3]).read_text())),host='127.0.0.1',port=6089,access_log=None)
