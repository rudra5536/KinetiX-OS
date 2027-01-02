(() => {
  const box=document.createElement('div');
  box.id='kxGap';
  box.style.cssText='position:fixed;z-index:200;display:none;pointer-events:none;background:#0b1018;color:white;place-items:center;text-align:center;font:600 21px system-ui';
  box.innerHTML='<div><img src="kx-mark.png" width="72" style="display:block;margin:0 auto 16px"><span>Loading</span><div style="width:110px;margin:20px auto;height:3px;background:#253341;border-radius:4px"><div style="width:40px;height:3px;background:#30c5f4;border-radius:4px"></div></div></div>';
  document.body.append(box);
  box.querySelector('img').onerror=e=>e.target.style.display='none';
  
  const track = box.querySelector('span + div');
  const indicator = track.firstElementChild;

  Object.assign(track.style, {
      width: '160px',
      height: '3px',
      overflow: 'hidden',
      position: 'relative',
      margin: '22px auto 0',
      borderRadius: '8px',
      background: '#253341'
  });

  Object.assign(indicator.style, {
      width: '55px',
      height: '100%',
      position: 'absolute',
      left: '0',
      top: '0',
      borderRadius: '8px',
      background: '#30c5f4'
  });

  indicator.animate([
      {transform:'translateX(-55px)'},
      {transform:'translateX(160px)'}
  ], {
      duration: 1350,
      iterations: Infinity,
      easing: 'ease-in-out'
  });

  const t=document.createElement('canvas');
  t.width=48;t.height=30;
  const c=t.getContext('2d',{willReadFrequently:true});
  let start=0;
  function reset(){start=0;box.style.display='none'}
  function check(){
    const v=document.querySelector('#noVNC_container canvas,canvas#noVNC_canvas') ||
      [...document.querySelectorAll('canvas')].find(x=>x.clientWidth>300);
    if(!v||!v.width||!v.height||document.hidden)return reset();
    const r=v.getBoundingClientRect();
    if(r.width<160||r.height<100)return reset();
    c.clearRect(0,0,48,30);
    c.drawImage(v,0,0,48,30);
    const a=c.getImageData(0,0,48,30).data;
    let lit=0;
    for(let i=0;i<a.length;i+=4)
      if((a[i]>6||a[i+1]>6||a[i+2]>6)&&++lit>3)return reset();
    const now=performance.now();
    if(!start)start=now;
    if(now-start>45000){box.style.display='none';return}
    box.querySelector('span').textContent=now-start>12000?'Waiting for display':'Loading';
    const x=Math.max(0,r.left), y=Math.max(0,r.top);
    Object.assign(box.style,{display:'grid',left:x+'px',top:y+'px',
      width:Math.max(0,Math.min(innerWidth,r.right)-x)+'px',
      height:Math.max(0,Math.min(innerHeight,r.bottom)-y)+'px'});
  }
  const id=setInterval(()=>{try{check()}catch(e){clearInterval(id);reset();console.warn(e)}},125);
})();
