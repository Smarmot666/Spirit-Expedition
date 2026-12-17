function groupCamera(t,motion){
 const wide=sm((t-.45)/.96)*(1-sm((t-3.71)/1.2))
 const zoom=motion?1.087-.087*wide:1
 const jolt=motion&&t>3.27?sin((t-3.27)*87)*6*pow(1-clamp((t-3.27)/.3),2):0
 c.save();c.translate(640+jolt,360);c.scale(zoom,zoom);c.translate(-640,-360)
}
// 演出合批，三次伤害仍取 Godot 顺序。首击前取全景，最后一次命中后收镜。
const impacts=[2.67,2.96,3.27],duration=5.6
function group(t){
 const colors=['#ff722a','#42eaff','#ffe655'],names=['火焰冲撞','潮湿','导电']
 const records=trace[2][1],hits=impacts.filter(v=>t>=v).length
 const hp=hits?records[hits-1][3]:trace[2][0][1]
 const line=[[371,468],[260,268],[633,564],[970,316]]
 const flashes=impacts.map(v=>t<v?0:pow(1-clamp((t-v)/.48),2))
 let hurt=max(...flashes)
 function unit(i){
  const foe=i===3,id=[0,2,3,1][i],img=images[id+1],r=rigs[id]
  let [x,y]=line[i],w=[212,185,172,289][i],h=w*img.height/img.width
  let u=t-(impacts[i]||0),wind=sm((u+1.23)/.53)*(1-sm((u+.72)/.28))
  let fly=sm((u+.72)/.72)*(1-sm(u/.84)),jump=sin(PI*fly)
  let altitude=0
  if(foe){x+=30*hurt;altitude=24*hurt;c.save();c.globalAlpha=1-sm((t-3.46)/.59)}
  else{
   x+=fly*[388,43,66][i]-wind*12;y-=fly*[135,6,40][i]
   altitude=jump*[103,26,43][i]+(i===1?27+sin(t*4)*11:0)
   light(x,y-12,154,52,colors[i],.17+wind*.74)
   if(!i)light(x-76,y-altitude-99,75,72,colors[i],.54+sin(10*t)*.09)
  }
  r.pose(t,foe?0:wind,foe?0:jump,foe?hurt:0,foe?0:sm((u-.62)/.23)*(1-sm((u-.85)/.24)))
  c.save();c.translate(x,y);c.transform(1,0,.59,-.16,0,0);c.globalAlpha*=.36;c.filter='brightness(0)';r.draw(w,h);c.restore()
  c.fillStyle='#0b081b85';c.beginPath();c.ellipse(x,y,w*.43,w*.078,0,0,tau);c.fill()
  ring(x,y,w*.54,w*.11,foe?'#ca75eeaa':colors[i]+'a0',2)
  c.save();c.translate(round(x),round(y-altitude));if(foe&&hurt)c.filter='brightness('+(1+hurt*2)+')'
  r.draw(w,h);c.restore()
  if(foe)c.restore()
 }
 unit(3);unit(1);unit(0);unit(2)
 for(let i=0;i<3;i++){
  let u=t-impacts[i],s=sm((u+.91)/.91),col=colors[i]
  if(u<-.91||u>.83)continue
  let [ax,ay]=line[i]
  if(i&&u<.13){
   let px,py
   for(let n=0;n<45;n++){
    let f=max(0,s-(44-n)*.012),x=mix(ax+88,959,f),y=mix(ay-95,248,f)-sin(f*PI)*(i===1?94:18)
    if(i===2)y+=sin(n*21+round(t*24))*10
    if(n){
     c.beginPath();c.moveTo(px,py);c.lineTo(x,y);c.lineWidth=1+n*.16;c.strokeStyle=col;c.stroke()
     if(!(n%5))ring(x,y,n*.24,n*.24,'#ffffffba',2)
    }
    px=x;py=y
   }
   light(px,py,70,70,col,.86)
  }
  if(u>=0){
   let fade=clamp(1-u/.78)
   light(968,241,173,137,col,flashes[i])
   c.save();c.globalAlpha=fade
   for(let j=0;j<36;j++){
    let a=j*2.4,d=(1-fade**3)*(65+rand(j)*97)
    rect(963+cos(a)*d,235+sin(a)*d+79*u*u,7*fade,7*fade,col)
   }
   text('−'+records[i][1],861+107*i,181-75*(1-fade),34,col)
   c.restore()
  }
 }
 c.restore()
 const grad=c.createLinearGradient(0,0,0,720)
 for(let [f,s] of [[0,'#09091af5'],[.18,'#09091a00'],[.78,'#09091a00'],[1,'#09091af5']])grad.addColorStop(f,s)
 rect(0,0,1280,720,grad)
 text('三宠合击',57,61,26,'#ffe5bb','left')
 text('月 纹 遗 迹',640,54,22)
 text('影兽     '+hp+' / 71',1228,52,21,'#ffe6bc','right')
 rect(953,65,275,10,'#100b21');rect(955,67,271*hp/71,6,'#ed759e')
 if(t<3.94){
  for(let i=0;i<3;i++){
   let x=413+i*227
   text(['烛尾兽','泡泡鲸','霆光貂'][i],x,633,17,'#f3e7db')
   text(names[i],x,672,25,t>impacts[i]-1.23?colors[i]:'#ddd1c1')
   if(i<2)text('›',x+113,660,30)
  }
 }else text('胜利   ·   潮湿 × 导电',640,657,29)
 return hp
}
