(() => {
  const box=document.createElement('div');
  box.id='kxGap';
  box.style.cssText='position:fixed;z-index:200;display:none;pointer-events:none;background:#0b1018;color:white;place-items:center;text-align:center;font:600 21px system-ui';
  
box.innerHTML = `
<style>
#kxLoadingV3 {
    display:flex;
    flex-direction:column;
    align-items:center;
    justify-content:center;
    width:240px;
}

#kxLoadingV3 img {
    width:76px;
    height:76px;
    object-fit:contain;
    margin-bottom:24px;
}

#kxLoadingV3 span {
    color:#f5f7fa;
    font-size:20px;
    font-weight:600;
}

#kxTrackV3 {
    position:relative;
    width:180px;
    height:4px;
    margin-top:24px;
    background:#263442;
    border-radius:8px;
    overflow:hidden;
}

#kxFillV3 {
    position:absolute;
    left:0;
    top:0;
    height:100%;
    width:100%;
    background:#30c5f4;
    border-radius:8px;
    transform-origin:left center;
    animation:kxProgressV3 2s ease-in-out infinite;
}

@keyframes kxProgressV3 {
    0% {
        transform:scaleX(0);
        opacity:1;
    }
    75% {
        transform:scaleX(1);
        opacity:1;
    }
    95% {
        transform:scaleX(1);
        opacity:0;
    }
    100% {
        transform:scaleX(0);
        opacity:0;
    }
}
</style>

<div id="kxLoadingV3">
    <img src="kx-mark.png">
    <span>Loading</span>
    <div id="kxTrackV3">
        <div id="kxFillV3"></div>
    </div>
</div>
`;

document.body.append(box);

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
