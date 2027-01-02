(()=>{
'use strict';
if(document.getElementById('kx89'))return;
const layer=document.createElement('div');
layer.id='kx89';
layer.style.cssText='position:fixed;pointer-events:none;z-index:200;display:none;background:#0b1018;place-items:center;overflow:hidden';
const shell=layer.attachShadow({mode:'open'});
shell.innerHTML=`<style>
section{display:grid;justify-items:center;gap:20px;color:#f4f7fc;font:600 22px KinetiX,system-ui,sans-serif}
img{width:72px;height:72px;object-fit:contain}
i{display:block;width:44px;height:3px;border-radius:2px;background:#30c5f4;animation:light89 1.6s ease-in-out infinite}
@keyframes light89{0%,100%{opacity:.4}50%{opacity:1}}
@media(prefers-reduced-motion:reduce){i{animation:none}}
</style><section><img src="kx-mark.png" alt="KinetiX"><span>Loading</span><i></i></section>`;
document.body.append(layer);
const t=document.createElement('canvas');
t.width=48;t.height=30;
const c=t.getContext('2d',{willReadFrequently:true});
let start=0;
function reset(){start=0;layer.style.display='none'}
function check(){
 const v=document.querySelector('#noVNC_container canvas,canvas#noVNC_canvas')||[...document.querySelectorAll('canvas')].find(x=>x.clientWidth>300);
 if(!v||!v.width||!v.height||document.hidden)return reset();
 const r=v.getBoundingClientRect();
 if(r.width<160||r.height<100)return reset();
 c.clearRect(0,0,48,30);c.drawImage(v,0,0,48,30);
 const a=c.getImageData(0,0,48,30).data;
 let lit=0;
 for(let i=0;i<a.length;i+=4)if((a[i]>6||a[i+1]>6||a[i+2]>6)&&++lit>3)return reset();
 const now=performance.now();
 if(!start)start=now;
 if(now-start>45000){layer.style.display='none';return}
 shell.querySelector('span').textContent=now-start>12000?'Waiting for display':'Loading';
 // Set the same viewport bounds once. Guest resolution changes never reposition the line.
 if(layer.style.display!=='grid'){
  const x=Math.max(0,r.left), y=Math.max(0,r.top);
  Object.assign(layer.style,{display:'grid',left:x+'px',top:y+'px',
    width:Math.max(0,Math.min(innerWidth,r.right)-x)+'px',height:Math.max(0,Math.min(innerHeight,r.bottom)-y)+'px'});
 }
}
const id=setInterval(()=>{try{check()}catch(e){clearInterval(id);reset();console.warn(e)}},125);
document.title='KinetiX 6089';
console.info('[KX89] Fixed light active');
})();
