<!doctype html><html lang="zh-CN"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>幻灵远征 · 月纹遗迹</title>
<style>
*{box-sizing:border-box}body{margin:0;background:#0c0b17;color:#f5deb0;font:15px system-ui;display:grid;place-items:center;min-height:100dvh}main{width:min(100vw,154vh,1440px)}canvas{width:100%;display:block;cursor:pointer}footer{display:flex;align-items:center;gap:12px;padding:14px;flex-wrap:wrap}button{cursor:pointer;background:#222035;border:1px solid #514760;font:inherit;color:inherit;padding:7px 15px;border-radius:5px}button:hover,button[aria-pressed=true]{background:#473253;border-color:#e7b364}input{flex:1;min-width:85px;accent-color:#f5c87c;cursor:pointer}span{font-variant-numeric:tabular-nums} @media(max-width:700px){footer{gap:6px;padding:6px}button{font-size:12px;padding:5px}input{flex-basis:100%;order:-1}}
</style><main><canvas id="battle" width="1280" height="720" aria-label="月纹遗迹首战回放"></canvas><footer><button id="toggle">暂停</button><button id="again">三宠合击</button><button id="solo">单挑</button><input id="seek" type="range" min="0" step=".01" value="0" aria-label="进度"><span id="stamp"></span><button id="speed">1 ×</button><button id="fixed" aria-pressed="false">固定镜头</button></footer></main>
<script>
/*scene*/
async function load(){
 const el=id=>document.getElementById(id),cv=el('battle'),slider=el('seek')
 const images=await Promise.all(/*files*/.map(async src=>{let im=new Image();im.src=src;await im.decode();return im}))
 const v=stage(cv,images,/*trace*/,(w,h)=>{let b=document.createElement('canvas');b.width=w;b.height=h;return b})
 let time=0,last=performance.now(),playing=true,speed=1,motion=true,pan=0,goal=0
 slider.max=v.length
 function draw(){
  v.render(time,motion,pan);slider.value=time
  el('stamp').textContent=time.toFixed(1)+' / '+v.length.toFixed(1)+' s'
  el('toggle').textContent=playing?'暂停':time>=v.length?'重播':'播放'
 }
 function toggle(){if(time>=v.length)time=0;playing=!playing;draw()}
 el('again').onclick=()=>{time=0;playing=true;draw()}
 el('toggle').onclick=cv.onclick=toggle
 el("solo").onclick=()=>{time=5.6;playing=true;draw()}
 cv.onpointermove=e=>{let b=cv.getBoundingClientRect();goal=2*(e.clientX-b.left)/b.width-1}
 cv.onpointerleave=()=>goal=0
 slider.oninput=()=>{playing=false;time=+slider.value;draw()}
 el('speed').onclick=()=>{speed=speed===1?.5:speed===.5?1.5:1;el('speed').textContent=speed+' ×'}
 el('fixed').onclick=()=>{motion=!motion;el('fixed').setAttribute('aria-pressed',String(!motion));draw()}
 document.onkeydown=e=>{if(e.code==='Space'&&e.target.tagName!=='BUTTON'){e.preventDefault();toggle()}}
 function tick(now){
  let dt=Math.min(.1,(now-last)/1000);last=now
  if(playing||Math.abs(goal-pan)>.001){
   pan+=(goal-pan)*Math.min(1,dt*7)
   if(playing)time=Math.min(v.length,time+dt*speed)
   if(time>=v.length)playing=false
   draw()
  }
  requestAnimationFrame(tick)
 }
 draw();requestAnimationFrame(tick)
}
load().catch(()=>document.getElementById('stamp').textContent='素材加载失败，请重新打开文件')
</script></html>
