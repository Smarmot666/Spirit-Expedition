function stage(canvas, images, trace, makeCanvas){
 const c=canvas.getContext('2d'),[arena,pet,enemy]=images,[caps,events]=trace

 const {sin,cos,PI,round,abs,max,min,pow}=Math, tau=PI*2
 const clamp=x=>max(0,min(x,1)), mix=(a,b,t)=>a+(b-a)*t
 const sm=x=>clamp(x)**2*(3-2*clamp(x)), rand=n=>Math.abs(sin(176.32*n+31.7)*43278.37)%1
 const start=1.35, step=2.25, length=start+events.length*step+1.1
 function rect(x,y,w,h,col){c.fillStyle=col;c.fillRect(round(x),round(y),round(w),round(h))}
 function light(x,y,r,h,col,strength){
  if(strength<=0)return
  c.save();c.globalCompositeOperation='lighter';c.globalAlpha=clamp(strength)
  c.translate(x,y);c.scale(r,h)
  let g=c.createRadialGradient(0,0,0,0,0,1);g.addColorStop(0,col);g.addColorStop(.38,col+'77');g.addColorStop(1,col+'00')
  c.fillStyle=g;c.fillRect(-1,-1,2,2);c.restore()
 }
 function text(s,x,y,size,color='#fff3ca',align='center'){
  c.save();c.fillStyle=color;c.font='bold '+size+'px "Noto Sans CJK SC","Microsoft YaHei",sans-serif';c.textAlign=align
  c.shadowBlur=5;c.shadowColor='#090517';c.shadowOffsetY=2;c.fillText(s,x,y);c.restore()
 }
 function ring(x,y,r,h,col,w){
  c.beginPath();c.ellipse(x,y,r,h,0,0,tau);c.strokeStyle=col;c.lineWidth=w;c.stroke()
 }
 function leaves(side){
  const b=makeCanvas(320,235),d=b.getContext('2d')
  let colors=['#100f28','#1c1739','#341e49','#582451','#8f3863','#c14a75','#ff92a3']
  for(let i=0;i<85;i++){
   let x=rand(i+side*944)*298,y=225+rand(81+i*17)*65-165*pow(1-x/300,2)
   for(let j=0;j<67;j++){
    let a=rand(i*89+j)*tau,r=rand(i*117+j)*41,dx=cos(a)*r,dy=sin(a)*r*.72
    let v=clamp((-dy/27+rand(j)*.9-.45)*.6+rand(i+551)*.55)
    d.fillStyle=colors[Math.floor(v*6)];d.fillRect(round((x+dx)/4)*4,round((y+dy)/4)*4,8+4*(j%3),8)
   }
  }
  return b
 }
 const branches=[leaves(0),leaves(1)]
 /*melee*/
 /*rig*/
 /*group*/
 /*idle*/
 function render(time,motion=true,pan=0){
  let t=time<duration?time:time-duration,idx=min(events.length-1,max(0,Math.floor((t-start)/step))),u=t-start-idx*step
  let [att,loss,hp0,hp1,log]=events[idx],target=1-att,hit=u-1.09
  let hp=hit>=0?[hp0,hp1]:idx?events[idx-1].slice(2,4):caps
  let theme=att?'#a041ff':'#ff6812',core=att?'#f5c9ff':'#fff29a'
  let strike=sm((u-.41)/.68),charge=sm(u/.47)*(1-sm((u-.48)/.29))
  let kick=sm((u-.48)/.61)*(1-sm(hit/.69)),burst=hit>=0?pow(1-clamp(hit/.65),2):0
  let shot=sm((u+.15)/1.15)*(1-sm((hit-.04)/.96))
  if(time<duration){groupCamera(time,motion);shot=0;motion=false}
  let zoom=motion?1.024+(idx?.042:.13)*shot+.015*sin(t*1.12):1
  let yaw=motion?(.068*sin(t*.78-.7)+.055*pan+.056*shot*(att?-1:1)):0
  let shake=motion?burst*4:0
  let cx=640+(motion?(att?1:-1)*shot*21+shake*cos(hit*87):0)
  let cy=360+(motion?sin(t*.77)*9+shot*(att?-24:30)+shake*sin(hit*102):0)
  // Perspective projection of horizontal ground strips. World Y points up.
  function project(x,z,height=0){
   let k=zoom*1400/(1400+z)
   return [cx+k*(x+yaw*max(-290,min(z,337))*1.32),cy-k*(z*.50+height),k]
  }
  function ground(x,y){
   let z=(360-y)/(.50-(360-y)/1400)
   return project((x-640)*(1+z/1400),z)
  }
  c.imageSmoothingEnabled=false
  rect(0,0,1280,720,'#100e24')
  let offset=0
  if(time<duration)c.drawImage(arena,0,4,arena.width,arena.height-8,-120,0,1520,720)
  else for(let y=0;y<720;y+=3){
   let [x,v]=ground(-120,y),end=ground(-120,y+3)[1]
   c.drawImage(arena,0,4+y*(arena.height-8)/720,arena.width,(arena.height-8)/240,round(x),round(v),round(1520*zoom),round(end)-round(v))
  }
  rect(0,0,1280,720,'#1b103833')
  for(let side of [-1,1]){
   let [x,y]=ground(640+side*542,155)
   light(x,y,98,93,'#ff8b27',.45+sin(t*7+side)*.09)
   for(let j=0;j<22;j++){
    let f=(j*.317+t*.52)%1
    rect(x+sin(j*38+f*4)*21,y-f*81,2,3,'#ffca6280')
   }
  }
  let base=[[-112,-221],[177,285]],d=ram(hit)
  let pos=base.map(([x,z],i)=>{
   let mult=i?-1:1,offset=i===att?(idx===0?.69:.15)*kick-.038*charge:-.095*burst
   if(!idx&&!i)return [x+117*d.reach-13*d.load,z+402*d.reach-15*d.load,d.height]
   if(!idx)offset*=sm((hit-.081)/.13)
   return [x+mult*289*offset,z+mult*506*offset,i===att?28*sin(PI*kick):burst*22*(idx?1:sm((hit-.081)/.13))]
  })
  // World-space ballistic arc and projected pool of light.
  let a=pos[att],b=base[target],s=strike
  let orb=project(mix(base[att][0],b[0],s),mix(base[att][1],b[1],s),74+120*4*s*(1-s))
  let pool=project(mix(base[att][0],b[0],s),mix(base[att][1],b[1],s))
  if(u>0&&hit<.64)light(pool[0],pool[1],256,94,theme,.27*charge+.47*sin(s*PI)+burst)
  for(let j=0;j<96;j++){
   let [x,y,k]=project(rand(j)*1500-750,rand(j+91)*1020-415,(t*21+rand(j*22)*155)%155)
   let r=k*(1.8+sin(t*3+j))
   rect(x+sin(t+j)*9,y,r,r,j%3?'#ffda8f9f':'#bfffff9f')
  }
  if(time<duration)return group(time)
  function actor(i){
   let [X,Z,H]=pos[i],[x,y,k]=project(X,Z),top=y-H*k+(i?4:1)*k,img=i?enemy:pet
   let died=hp[i]===0?sm((hit-.1)/.6):0
   let w=(i?261:167)*k,h=w*img.height/img.width,dir=i?-1:1
   if(died===1)return
   const r=rigs[i],air=i===att?sin(PI*kick):0
   r.pose(t,i===att?charge:0,air,i===target?burst:0,i===att?sm((hit-.48)/.23)*(1-sm((hit-.71)/.24)):0)
   c.save();c.globalAlpha=1-died
   c.save();c.translate(x,y);c.transform(1,0,.67,-.18,0,0);c.globalAlpha*=.36
   c.filter='brightness(0)';r.draw(w,h);c.restore()
   groundShadow(x,y,w,H*k,i)
   if(!idx&&!i)dust(x,y,d,w)
   let heat=.43+.09*sin(11*t)+(!att?charge*.58:0)
   if(!i)light(x-w*.36,y-7,188*k,67*k,'#ff6814',heat)
   if(i===att)light(x,top-h*.47,w*.88,h,theme,charge*.92)
   c.save();c.translate(round(x),round(top));c.rotate(dir*(i===att?(idx?air*.113:0):-burst*.15))
   let breath=sin(t*3.8+i)*.008
   c.scale(1-breath*.46,1+breath)
   if(i===target&&burst>.01)c.filter='brightness('+(1+burst*1.48)+')'
   else c.filter='saturate(82%) brightness(93%)'
   if(!idx&&!i&&d.active)attackPose(d,w);else r.draw(w,h)
   c.restore()
   if(!i&&(!d.active||idx)){
    let tx=x-w*.37,ty=top-h*.61
    light(tx,ty,85*k,85*k,'#ff7611',heat)
    for(let j=0;j<25;j++){
     let f=(t*1.18+rand(j)*2)%1,r=(1-f)*6*k
     rect(tx+sin(j*7+f*5)*20*k-f*20,ty-f*83*k,r,r,j%2?'#ff8b20':'#ffe078')
    }
   }else if(i)light(x-w*.32,top-h*.31,34,24,'#bf3aff',.61)
   c.restore()
  }
  actor(1)
  if(idx===0&&u>.48&&hit<.04){
   let [x,y,k]=project(...pos[0]);x-=k*67;y-=74*k
   let f=sm((u-.48)/.4)*(1-sm(hit/.31))
   light(x-38,y,170,93,theme,f*.82)
   for(let j=0;j<104;j++){
    let v=rand(j)*f,dy=sin(j*4+t*13)*v*54,r=(1-v)*f*(3+rand(j+3)*11)
    rect(x-217*v,y+dy+v*45,r,r,j%3?theme:core)
   }
  }
  actor(0)
  if(idx&&u>.45&&hit<.32){
   let tail=1-sm(hit/.32)
   for(let j=0;j<85;j++){
    let f=j/85,v=max(0,s-f*.43),p=project(mix(base[att][0],b[0],v),mix(base[att][1],b[1],v),74+(idx?120:96)*4*v*(1-v))
    let r=(1-f)*tail*13+1
    let x=p[0]+(rand(j)-.5)*f*80,y=p[1]+(rand(j+9)-.5)*f*80
    if(v<.035)continue
    rect(x-r*.5,y-r*.5,r,r,j%3?theme:core)
   }
   light(...orb.slice(0,2),98,98,theme,tail)
   light(...orb.slice(0,2),38,38,core,tail)
  }
  if(hit>=0&&hit<.85){
   let [x,y,k]=project(b[0]-(idx?0:92),b[1],idx?70:44),f=clamp(hit/.75),r=1-(1-f)**3
   light(x,y,162,134,theme,burst*.63);light(x,y,68,62,core,burst*.72)
   c.save();c.globalAlpha=1-f
   ring(x,y+70*k,44+r*172,15+r*51,core,4)
   for(let j=0;j<46;j++){
    let angle=rand(j)*tau,len=(49+rand(j+83)*167)*r
    let dx=cos(angle),dy=sin(angle),px=x+dx*len,py=y+dy*len*.81+132*f*f
    for(let l=0;l<5;l++){
     let size=(6-l)*(1+rand(j))
     rect(px-dx*l*6,py-dy*l*5,size,size,l>1?theme:core)
    }
   }
   c.restore()
   text('−'+loss,x,y-43-64*r,43,core)
  }
  for(let i=0;i<2;i++){
   c.save();c.translate(i?1280:0,720);c.scale(i?-1:1,1)
   c.drawImage(branches[i],-35+(i?1:-1)*yaw*440-shot*66,-234+shot*46+sin(t+i)*6);c.restore()
  }
  for(let j=0;j<54;j++){
   let f=(rand(j)+t*(.04+rand(j+2)*.085))%1
   let x=(rand(j+1)*1510+f*210+sin(f*7+j)*53)%1510-120+yaw*360
   let y=f*760-32,size=2+rand(j+9)**4*8
   c.save();c.translate(x,y);c.rotate(j+t*2);c.scale(1,.22+abs(sin(j+t*2))*.78)
   rect(0,0,size*1.7,size,'#f998bcd9');rect(-size*.5,0,size,size*.55,'#ffced7');c.restore()
  }
  let g=c.createLinearGradient(0,0,0,720)
  for(let [f,col] of [[0,'#09091aee'],[.19,'#0e0b2000'],[.74,'#08051800'],[1,'#080519ee']])g.addColorStop(f,col)
  rect(0,0,1280,720,g)
  for(let i=0;i<2;i++){
   let x=i?958:48
   text(i?'影兽':'烛尾兽',x,54,24,'#fff2cd','left')
   text(hp[i]+' / '+caps[i],x+274,53,18,'#eee8f6','right')
   rect(x,66,274,11,'#0e0b1f');rect(x+2,68,270*hp[i]/caps[i],7,i?'#ee7292':'#66e3bb')
   rect(x+2,68,270*hp[i]/caps[i],2,i?'#ffb2ac':'#bffff0')
  }
  text('月 纹 遗 迹',640,52,22)
  text('第 一 日    ·    '+(idx+1)+' / '+events.length,640,81,15,'#e7cda1')
  let label=t<start?'战 斗 开 始':hp1===0&&hit>.6?'胜 利':att?'暗影冲击':idx===0?'火焰冲撞':'火花'
  text(label,640,645,31,att?'#edd4ff':'#ffe3a1')
  text(t<start?'暮 光 山 谷':hp1===0&&hit>.6?'烛尾兽  ·  剩余 '+hp0+' 生命':(att?'影兽':'烛尾兽')+(hit<0?(u<.48?'  ·  蓄势':'  ·  出击'):'  ·  伤害 '+loss+(idx===1?'  ·  护盾吸收 6':'')),640,678,17,'#f8ecdf')
  return hp
 }
 return {render,idle,length:length+duration}
}
