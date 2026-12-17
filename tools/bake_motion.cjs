// 姿态坐标统一为 265×212 的标注空间。烘焙时恢复各自原始宽高比。
// 每条腿分别标注脚掌分界、负重关节与远近侧；挥动腿与支撑腿交替。
const {createCanvas,loadImage}=require('@napi-rs/canvas')
const fs=require('fs')
const names=['sample13/candle.png','bubble-whale','marten','deer','crimson-falcon','turtle','expedition/art_preview/evolved.png','moon','tiger','stag','phoenix','mountain','shadow-beast','nightmare-king']
const {sin,cos,PI,max,min,abs,round}=Math
const tau=2*PI,clamp=x=>max(0,min(1,x)),ease=x=>clamp(x)**2*(3-2*clamp(x))
const profiles=[
 // 身体纵轴、腿分区、腿根高度、头部分界、尾部分界
 [148,[60,134,140,186,230],[177,201,177,177],[151,99,107],[82,148,0]],
 [131,null,null,[165,132,90],[104,122,0]],
 [139,[53,95,135,178,207],[158,157,156,159],[161,129,100],[120,111,0]],
 [120,[44,86,138,178,224],[149,147,144,137],[148,108,93],[75,125,67]],
 [125,null,null,[116,77,73],null],
 [149,[16,71,100,163,239],[165,176,166,158],[178,130,81],null],
 [135,[57,147,244],[152,154],[184,79,68],[101,157,0]],
 [131,null,null,[169,125,88],[102,113,0]],
 [137,[0,69,110,176,236],[151,151,145,149],[155,117,103],[68,121,0]],
 [132,[36,112,150,186,230],[143,148,138,131],[167,117,99],[88,139,69]],
 [116,null,null,[168,87,69],[124,118,78]],
 [150,[0,63,98,173,263],[169,177,157,165],[194,130,95],null],
 [143,[0,73,138,186,265],[159,158,151,157],[172,145,100],[99,111,0]],
 [137,[0,72,138,190,265],[151,154,150,156],[159,123,118],[101,123,0]]
]
const poly=(ctx,vertices)=>{
 ctx.beginPath()
 for(let i=0;i<vertices.length;i+=2)ctx.lineTo(vertices[i],vertices[i+1])
 ctx.closePath()
}
async function prepare(id){
 const name=names[id],img=await loadImage(name.includes('/')?name:'expedition/runtime_art/'+name+'.png')
 const src=createCanvas(265,212),s=src.getContext('2d')
 if(id>=12){s.translate(265,0);s.scale(-1,1)}
 s.drawImage(img,0,0,265,212)
 const [axis,bins,roots,neck,tail]=profiles[id],type=id>=12?6:id%6
 const evolved=id>=6,whale=type===1,bird=type===4,shell=type===5
 const width=160,height=width*img.height/img.width
 const fit=min(1,117/height)
 const w=width*fit,h=height*fit
 const result=createCanvas(2048,1152),sheet=result.getContext('2d')
 const raw=s.getImageData(0,0,265,212).data
 let base=211
 while(base>0&&!raw.slice(base*1060,(base+1)*1060).some((a,i)=>i%4===3&&a>160))base--
 const body=createCanvas(265,212),b=body.getContext('2d')
 b.drawImage(src,0,0)
 // 先拆出独立关节层，关节两侧保留重叠，旋转时由上层遮住连接缝。
 function part(mask,pivot,inside=mask){
  const piece=createCanvas(265,212),p=piece.getContext('2d')
  poly(p,mask);p.clip();p.drawImage(src,0,0)
  b.save();poly(b,inside);b.clip();b.clearRect(0,0,265,212);b.restore()
  return (angle,x=0,y=0,sx=1,sy=1,sleep=false)=>{
   sheet.save();sheet.translate(pivot[0]+x,pivot[1]+y);sheet.rotate(angle);sheet.scale(sx,sy)
   sheet.translate(-pivot[0],-pivot[1])
   sheet.drawImage(piece,0,0)
   if(sleep)closeEye()
   sheet.restore()
  }
 }
 const legs=[]
 if(bins)for(let j=0;j<roots.length;j++){
  const x=bins[j],r=bins[j+1],y=roots[j],front=j>=roots.length/2
  let l=265,u=0
  for(let k=x;k<r;k++)if(raw[(y*265+k)*4+3]>128){l=min(l,k);u=max(u,k)}
  const px=u?(l+u)/2:(x+r)/2
  const piece=part([x,y-5,r,y-5,r,212,x,212],[px,y],[x,y+6,r,y+6,r,212,x,212])
  legs.push({px,y,front,piece,far:j%2===1})
 }
 const [nx,ny,ny2]=neck
 const head=whale||bird?()=>{}:id===0?part([47,0,265,0,265,115,191,133,150,104,135,91,89,74,47,20],[163,106],[47,0,265,0,265,117,195,124,169,105,144,89,83,73,47,20]):part([nx,0,265,0,265,ny+18,nx+16,ny+18,nx,ny2],[nx+12,ny],
  [nx+14,0,265,0,265,ny+13,nx+22,ny+13,nx+14,ny2])
 const eyes=[[208,91,15,14,'#674385'],[199,99,15,14,'#79bafa'],[204,117,10,6,'#ffcf56'],[205,77,9,4,'#eaf5ff'],[224,50,12,10,'#f5be89'],[203,109,9,8,'#8aa755'],[216,28,5,4,'#e97120'],[188,88,9,4,'#364c9f'],[228,85,8,4,'#ffd262'],[206,64,7,4,'#cdf1fe'],[207,52,5,3,'#dd5222'],[233,107,6,4,'#a6a752']]
 let swish
 if(tail){
  const [x,y,y0]=tail
  swish=id===2?part([0,0,122,0,122,70,95,94,71,118,65,148,0,149],[63,128],[0,0,123,0,123,71,95,94,62,118,55,145,0,147]):id===0?part([0,16,52,16,78,80,78,109,49,112,52,138,0,138],[26,117],[0,16,52,16,79,80,79,109,46,111,41,124,0,124]):id===1?part([0,50,108,50,108,115,69,118,64,147,0,147],[59,121],[0,50,109,50,109,115,65,115,52,133,0,133]):part([0,y0,x-11,y0,x,y,x-12,y+20,0,y+20],[x-15,y-5],[0,y0,x-10,y0,x-16,y,x-20,y+11,0,y+17])
 }
 let wing,farWing
 if(whale)wing=id===1?
  part([91,212,116,174,154,139,179,134,180,160,158,212],[164,145],[95,212,123,177,152,164,171,164,149,212]):
  part([0,198,75,145,175,120,168,158,142,203],[152,146],[0,195,75,151,137,144,137,177,64,198])
 if(bird){
  wing=id===4?part([0,138,100,97,163,83,201,106,179,133,99,190,0,211],[170,110],[0,140,114,103,132,122,96,185,0,203]):
   part([0,0,160,0,173,85,158,120,56,103,0,66],[151,88],[0,0,145,0,145,81,123,104,0,93])
  if(id===10)farWing=part([210,0,265,0,265,125,213,126],[217,101])
 }
 function closeEye(){
  if(!eyes[id])return
  const [x,y,rx,ry,c]=eyes[id]
  sheet.beginPath();sheet.ellipse(x,y,rx,ry,0,0,tau);sheet.fillStyle=c;sheet.fill()
  sheet.beginPath();sheet.moveTo(x-rx,y);sheet.quadraticCurveTo(x,y+ry*.76,x+rx,y-1);sheet.lineWidth=3;sheet.strokeStyle='#251934';sheet.stroke()
 }
 function frame(mode,j,n){
  const walk=mode===0,run=mode===1,travel=walk||run,attack=mode===2,dead=mode===3
  const t=j/(travel?n:n-1),phase=t*tau
  const wind=attack?ease(j/4)*(1-ease((j-4)/3)):0
  const strike=attack?ease((j-4)/3)*(1-ease((j-8)/5)):0
  const recoil=attack?sin(PI*clamp((j-8)/5)):0
  const fall=dead?ease((t-.10)/.53):0,flinch=dead?sin(PI*clamp(t/.32)):0
  const settle=dead?sin(PI*clamp((t-.63)/.35)):0
  const span=[.56,.4,.86,.63,.52,.34,.71][type]*(run?1:.49)
  const gait=travel?sin(phase):0
  const lift=travel?(run?1:0.48)*sin(phase*2-.65):0
  const push=[14,10,20,6,9,14,17][type]*strike-9*wind-8*flinch
  const knees=[26,0,26,36,0,22,37][type]
  let dy=lift*(shell?2:6)+fall*knees-3*settle+wind*8-flinch*6
  let pitch=gait*(shell?.023:.055)+flinch*-.15+fall*[.17,.55,.15,.16,.35,.04,.19][type]
  if(whale){dy=11*gait+12*wind-16*strike+fall*6;pitch=gait*.14+.24*wind-.29*strike+fall*.38}
  if(bird){dy=6*gait-12*wind+7*strike+17*fall;pitch=gait*.08-.13*wind+.24*strike+.29*fall}
  if(type===3){dy-=19*wind;pitch+=-.26*wind+.13*strike}
  if(type===2||type===6){pitch+=wind*.12-strike*.12;dy-=strike*10}
  if(shell)dy+=strike*3
  if(type===0)pitch+=wind*-.13+strike*.18
  const index=[0,10,20,34][mode]+j
  const ox=index%8*256,oy=Math.floor(index/8)*192
  sheet.save();sheet.beginPath();sheet.rect(ox,oy,256,192);sheet.clip()
  sheet.translate(ox+128,oy+151)
  sheet.scale(w/265,h/212);sheet.translate(-132.5,-base)
  sheet.translate(132+push,axis+dy);sheet.rotate(pitch);sheet.translate(-132,-axis)
  if(farWing)farWing(.31*gait-.27*wind+.49*strike+.67*fall)
  if(swish){
   const wave=travel?sin(phase-1.1):0
   swish((whale?.38:type===2?.31:.19)*wave+wind*.22-strike*.21-.36*fall+recoil*.17)
  }
  function limb(leg,k){
   const f=leg.front,sign=f?1:-1
   const offset=(leg.far?PI:0)+(f?(run?PI*.78:PI):0)
   const phaseLeg=phase+offset
   const weight=travel?max(0,sin(phaseLeg)):0
   let angle=travel?span*cos(phaseLeg):0
   angle+=sign*fall*(shell?.46:0.82)
   let rise=(run?15:8)*weight
   if(type===3&&f){rise+=wind*21;angle+=wind*.82-strike*.2}
   if(type===2||type===6){angle+=strike*sign*(f&&!leg.far?1.01:.57);rise+=strike*(f?8:2)}
   if(type===0){angle+=strike*sign*(evolved?.42:.54)-wind*.28}
   if(shell){angle+=strike*sign*.36;rise+=fall*9}
   const correction=clamp(1-weight)*(dy+sin(pitch)*(leg.px-132))
   const squash=clamp(1-(rise+correction)/(base-leg.y+5))
   leg.piece(-angle,0,0,1,max(.32,squash))
  }
  legs.forEach((l,k)=>{if(l.far)limb(l,k)})
  if(shell){
   sheet.fillStyle='#484927';sheet.beginPath();sheet.ellipse(186,131,30,20,0,0,tau);sheet.fill()
  }
  sheet.drawImage(body,0,0)
  if((whale||bird)&&dead&&j>=3)closeEye()
  legs.forEach((l,k)=>{if(!l.far)limb(l,k)})
  if(wing){
   const flap=travel?sin(phase-.57):0
   if(whale)wing(.35*flap+.36*wind-.41*strike-.42*fall)
   else wing((id===4?.78:.50)*flap+.57*wind-.36*strike-.49*fall,0,0,1,1-.41*fall)
  }
  const nod=[.29,-.20,.07,.35,.12,.08,.19][type]
  const neckPush=shell?strike*10-wind*8-fall*20:8*strike-3*wind
  head((travel?.06*cos(phase):0)+nod*strike-.15*wind+(type===3?.21:shell?.18:.42)*fall-.12*flinch,neckPush,fall*(shell?1:8),1-.38*fall*Number(shell),1,dead&&j>=3)
  sheet.restore()
 }
 ;[10,10,14,14].forEach((n,m)=>{for(let j=0;j<n;j++)frame(m,j,n)})
 return {png:result.toBuffer('image/png'),result,width:w,height:h}
}
;(async()=>{
 const atlas=createCanvas(8*256,14*192),ctx=atlas.getContext('2d')
 ctx.fillStyle='#2a3442';ctx.fillRect(0,0,atlas.width,atlas.height)
 for(let i=0;i<names.length;i++){
  const {png,result}=await prepare(i)
  fs.writeFileSync('expedition/runtime_art/motion-'+i+'.bytes',png)
  ;[1,12,17,24,27,31,39,46].forEach((j,k)=>ctx.drawImage(result,j%8*256,Math.floor(j/8)*192,256,192,k*256,i*192,256,192))
 }
 if(process.env.CHECK_SHEET)fs.writeFileSync(process.env.CHECK_SHEET,atlas.toBuffer('image/png'))
})()
