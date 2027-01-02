(() => {
'use strict';
const host=document.createElement('div');
document.body.appendChild(host);
const root=host.attachShadow({mode:'open'});
root.innerHTML=`
<style>
:host{font:600 16px "KinetiX",system-ui,sans-serif;color:#f5f8fc;line-height:1.4}
*{box-sizing:border-box}
[hidden]{display:none!important}
#veil,#toast,#meter,#hold{position:fixed;z-index:100000;user-select:none}
#veil{inset:0;background:linear-gradient(90deg,#02091394,#02091335);display:flex;align-items:center;justify-content:flex-end}
aside{width:min(390px,94vw);margin:0 clamp(12px,3vw,56px);padding:22px;background:#101822f7;border:1px solid #ffffff21;border-radius:21px;box-shadow:0 18px 70px #0008;max-height:96vh;overflow:auto}
header{display:flex;align-items:center;gap:14px;padding:6px 8px 21px;border-bottom:1px solid #ffffff1c;margin-bottom:14px}
img{height:40px;width:40px;object-fit:contain}
small{display:block;color:#a2b2c3;font:500 13px system-ui;letter-spacing:.2px}
b{font-size:22px}
button{font:inherit;display:flex;align-items:center;gap:15px;background:none;border:0;border-radius:11px;color:inherit;padding:15px 14px;text-align:left;width:100%;cursor:pointer}
button.sel{background:#f2f5f8;color:#101923}
button.danger:not(.sel){color:#ff908d}
button.danger.sel{background:#ffb0a8}
button span{flex:1}
button i{font-style:normal;font-size:13px;opacity:.75}
svg{width:22px;height:22px;fill:none;stroke:currentColor;stroke-width:1.8;stroke-linecap:round;stroke-linejoin:round}
footer{margin:14px 6px 2px;padding-top:16px;border-top:1px solid #ffffff1c;color:#a2b2c3;font:13px/1.55 system-ui}
#toast,#meter,#hold{background:#0b111bf2;border:1px solid #ffffff26;pointer-events:none;padding:10px 16px;border-radius:12px}
#toast,#hold{left:50%;transform:translateX(-50%);top:6%}
#meter{left:20px;top:16px;font:600 14px monospace;color:#d7f4ff}
#hold{top:auto;bottom:7%;text-align:center}
#bar{background:#ff8881;height:4px;margin-top:9px;border-radius:3px;transform-origin:left}
</style>
<div id="veil" hidden><aside role="dialog" aria-label="Game menu"><header><img src="kx-mark.png"><div><small id="status"></small><b id="title"></b></div></header><nav></nav><footer></footer></aside></div>
<div id="meter" hidden></div><div id="toast" hidden></div>
<div id="hold" hidden>Force exit · Unsaved progress will be lost<div id="bar"></div></div>`;
try{const f=new FontFace('KinetiX','url(kx-font.ttf)',{weight:'600'});f.load().then(()=>document.fonts.add(f)).catch(()=>{})}catch{}
const el=id=>root.getElementById(id), veil=el('veil'),nav=root.querySelector('nav');
const icons={
 play:'M6 4 20 12 6 20Z',
 shot:'M3 7H7L9 4H15L17 7H21V20H3ZM16 13A4 4 0 1 1 8 13A4 4 0 1 1 16 13',
 stats:'M2 12H7L10 4L14 20L17 12H22',
 settings:'M3 6H8M12 6H21M3 18H12M16 18H21M8 3V9H12V3ZM12 15V21H16V15Z',
 exit:'M10 4H4V20H10M9 12H21M16 7L21 12L16 17',
 back:'M20 12H4L11 5M4 12L11 19',
 screen:'M2 4H22V17H2ZM12 17V21M8 21H16'
};
let dismissUntil=0,ws,app={},open=false,idx=0,list=[],page='main',meter=false,fit=false,tm,hold=null;
const canvas=()=>document.querySelector('#noVNC_container canvas, canvas#noVNC_canvas')||[...document.querySelectorAll('canvas')].find(c=>c.width>=320);
function toast(msg){el('toast').textContent=msg;el('toast').hidden=false;clearTimeout(tm);tm=setTimeout(()=>el('toast').hidden=true,2200)}
function send(op){
 if(!app.id||ws?.readyState!==1){toast('Control link unavailable');return false}
 ws.send(app.id+' '+op);return true
}
function focus(i){
 idx=(i+list.length)%list.length;
 [...nav.children].forEach((b,j)=>b.classList.toggle('sel',j===idx));
 nav.children[idx]?.scrollIntoView({block:'nearest'})
}
function capture(){
 try{
  const c=canvas();if(!c)throw Error();
  const a=document.createElement('a');
  a.download='KinetiX-'+app.code+'-'+Date.now()+'.png';
  a.href=c.toDataURL('image/png');a.click();toast('Screenshot sent to Downloads')
 }catch{toast('Cannot capture this frame')}
}
function resize(){
 const c=canvas();if(!c)return;
 if(fit){
  const k=Math.min(innerWidth/c.width,innerHeight/c.height);
  c.style.width=c.width*k+'px';c.style.height=c.height*k+'px'
 }else{c.style.removeProperty('width');c.style.removeProperty('height')}
}
function draw(p='main',select=0){
 page=p;
 el('title').textContent=p==='main'?app.title:p==='settings'?'Game settings':'Exit '+app.title+'?';
 const foot=root.querySelector('footer');
 foot.textContent='Home to return · Hold Ctrl + Alt + Q for 3 seconds to force exit.';
 if(p==='main'){
 list=[['play','Resume',close],['shot','Take screenshot',capture],
 ['stats','Performance monitor',()=>{meter=!meter;stats();draw('main',2)},meter?'On':'Off'],
 ['settings','Game settings',()=>draw('settings'),'›'],
 ['exit','Exit '+(app.code===112?'Firefox':'game'),()=>draw('confirm')]]
 }else if(p==='settings'){
 list=[['screen','Fit to window',()=>{fit=!fit;resize();draw('settings')},fit?'On':'Off'],
 ['settings','Stick deadzone',()=>{window.kxZone=window.kxZone >= .59 ? .2 : window.kxZone + .05;draw('settings',1)},Math.round(window.kxZone*100)+'%'],
 ['back','Back',()=>draw('main',3)]];
 foot.textContent='Display and controller settings apply to this viewer session.'
 }else{
 list=[['back','Cancel',()=>draw('main',4)],['exit','Exit now',()=>{if(send('exit')){hide();toast('Exit requested')}}]];
 foot.textContent='Save first. Closing the session can discard unsaved progress.'
 }
 nav.replaceChildren();
 list.forEach(([icon,label,action,value],n)=>{
  const b=document.createElement('button');b.tabIndex=-1;
  b.innerHTML='<svg viewBox="0 0 24 24"><path d="'+icons[icon]+'"/></svg><span></span><i></i>';
  b.querySelector('span').textContent=label;b.querySelector('i').textContent=value||'';
  if(icon==='exit')b.classList.add('danger');
  b.onpointerenter=()=>focus(n);b.onmousedown=e=>e.preventDefault();b.onclick=action;nav.appendChild(b)
 });focus(select)
}
window.kxZone=.45;
window.addEventListener('resize',()=>{if(fit)resize()});
function hide(){dismissUntil=performance.now()+1800;open=false;veil.hidden=true;window.kxBlockPad=false;canvas()?.focus({preventScroll:true})}
function close(){send('resume');hide()}
function toggle(){
 if(!app.id)return;
 if(open){close();return}
 if(app.state==='exiting'){toast('Hold Ctrl + Alt + Q for 3 seconds to force exit');return}
 dismissUntil=0;if(!send('pause'))return;
 open=true;window.kxBlockPad=true;veil.hidden=false;el('status').textContent='Pausing…';draw()
}
function key(k){
 if(k==='Home'){toggle();return}
 if(!open)return;
 if(k==='Escape'){if(page==='main')close();else draw();return}
 if(k==='ArrowUp'||k==='ArrowDown')focus(idx+(k==='ArrowUp'?-1:1));
 if(k==='Enter'||k==='Space')list[idx][2]()
}
function cancel(){hold=null;el('hold').hidden=true}
function begin(){
 if(hold||!app.id)return;
 hold={id:app.id,start:performance.now()};el('hold').hidden=false;
 const tick=()=>{
  if(!hold||hold.id!==app.id||!document.hasFocus()||document.hidden){cancel();return}
  const fraction=Math.min(1,(performance.now()-hold.start)/3000);
  el('bar').style.transform='scaleX('+fraction+')';
  if(fraction>=1){cancel();if(send('force')){hide();toast('Force exit requested')}return}
  requestAnimationFrame(tick)
 };tick()
}
const swallowed=new Set();
window.addEventListener('keydown',e=>{
 if(!app.id)return;
 const force=e.code==='KeyQ'&&e.ctrlKey&&e.altKey&&!e.shiftKey&&!e.getModifierState('AltGraph');
 if(force||e.code==='Home'||open){
   e.preventDefault();e.stopImmediatePropagation();swallowed.add(e.code);
   if(!e.repeat){if(force)begin();else key(e.code)}
 }
},true);
window.addEventListener('keyup',e=>{
 if(e.code==='KeyQ'||!e.altKey||!e.ctrlKey)cancel();
 if(swallowed.delete(e.code)){e.preventDefault();e.stopImmediatePropagation()}
},true);
window.addEventListener('blur',()=>{cancel();swallowed.clear()});
document.addEventListener('visibilitychange',cancel);
function stats(){
 el('meter').hidden=!(meter&&app.id);
 if(app.id)el('meter').textContent='VM CPU '+app.cpu+'%   RAM '+app.ram+' MiB'
}
function update(d){
 if(d.id!==app.id){cancel();if(open)hide();if(d.id)toast('Home  ·  Game menu')}
 app=d;window.kxInApp=!!d.id;stats();
 el('status').textContent=d.state==='paused'?'Paused':'Game menu';
 if(d.state==='paused'&&!open&&performance.now()>dismissUntil){open=true;window.kxBlockPad=true;veil.hidden=false;draw()}
 if(d.state==='running'&&open&&page==='confirm')el('status').textContent='Running'
}
function connect(){
 const u=new URL('/kx-control',location.href);u.protocol=location.protocol==='https:'?'wss:':'ws:';u.searchParams.set('key','KX88_TOKEN');
 ws=new WebSocket(u);
 ws.onmessage=e=>update(JSON.parse(e.data));
 ws.onclose=()=>{update({});setTimeout(connect,1600)}
}
let prev=[];
function pad(){
 requestAnimationFrame(pad);
 if(!navigator.getGamepads||!document.hasFocus()||!app.id){prev=[];return}
 const p=Array.from(navigator.getGamepads()).find(p=>p?.mapping==='standard');
 if(!p){prev=[];return}
 const a=p.buttons.map(b=>b.pressed);
 a[12] ||= p.axes[1]<-.6;a[13] ||= p.axes[1]>.6;
 for(const [i,k] of [[16,'Home'],[9,'Home'],[12,'ArrowUp'],[13,'ArrowDown'],[0,'Enter'],[1,'Escape']]){
  if(a[i]&&!prev[i]){key(k);break}
 }
 prev=a
}
connect();requestAnimationFrame(pad)
})();
