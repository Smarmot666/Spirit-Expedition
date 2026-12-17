// 火焰冲撞共用时间轴，零点来自结算。起步、腾跃、撞击停顿、后跳、落地各自定姿。
function ram(t){
 const load=sm((t+1.04)/.36)*(1-sm((t+.67)/.22))
 const run=sm((t+.65)/.38),lunge=sm((t+.31)/.31),back=sm((t-.115)/.58)
 const reach=(.38*run+.62*lunge)*(1-back)
 const leap=sin(PI*lunge),spring=sin(PI*back),landing=sm((t-.58)/.12)*(1-sm((t-.70)/.22))
 const stride=clamp((t+.68)/.39)
 const bound=sin(PI*stride*2)**2
 return {reach,load,leap,spring,landing,stride,bound,active:t>-.99&&t<.88,
   height:bound*13+leap*38+spring*59,press:sm((t+.20)/.20)*(1-sm((t-.106)/.17)),time:t}
}
function groundShadow(x,y,w,H,id){
 const s=1/(1+H/65)
 function shade(x,y,r,h,a){
  c.save();c.translate(x,y);c.scale(r,h)
  let g=c.createRadialGradient(0,0,0,0,0,1)
  g.addColorStop(0,'rgba(9,7,21,'+a+')');g.addColorStop(.52,'rgba(15,12,28,'+a*.6+')');g.addColorStop(1,'rgba(20,16,35,0)')
  c.fillStyle=g;c.fillRect(-1,-1,2,2);c.restore()
 }
 shade(x-6,y-3,w*.54,w*.115,.7*s)
 if(id!==2)for(let toe of (id===0?[-.18,.126,.275]:id===1?[-.396,-.208,-.06,.268]:[-.17,.18])){
  shade(x+w*toe,y-2,w*.124,w*.046,.98*s*s)
 }
}
function dust(x,y,d,w){
 for(const mark of [-.61,.69]){
  const a=(d.time-mark)/.32
  if(a<0||a>1)continue
  c.save();c.globalAlpha=(1-a)*.83
  for(let j=0;j<19;j++){
   const dir=mark<0?-1:j%2?1:-1
   rect(x+dir*w*(.14+a*rand(j)*.49),y-sin(a*PI)*rand(57+j)*22,3+j%6,3+j%3,j%2?'#92846a':'#e4c896')
  }
  c.restore()
 }
}
// 使用原稿头尾，单独绘制胸腹、前后腿、爪和鳞片，四肢随动作关键帧换姿。
const poseCanvas=makeCanvas(290,235),p=poseCanvas.getContext('2d')
function attackPose(d,w){
 const {load,leap,spring,landing,stride,bound,press,time}=d
 const wave=sin(stride*PI*4),low=load+landing
 const stretch=leap+.58*press
 p.clearRect(0,0,290,235);p.save();p.translate(46,65);p.imageSmoothingEnabled=false
 function piece(path,px,py,x,y,angle){
  p.save();p.translate(x,y);p.rotate(angle);p.translate(-px,-py)
  p.beginPath();for(let k=0;k<path.length;k+=2)p.lineTo(path[k],path[k+1])
  p.closePath();p.clip();p.drawImage(pet,0,0);p.restore()
 }
 function oval(x,y,rx,ry,color,a=0){
  p.fillStyle=color;p.beginPath();p.ellipse(x,y,rx,ry,a,0,tau);p.fill()
 }
 const outline='#16122d',shade='#25204a',blue='#3f4391',lit='#6264b0',gold='#ffbf41'
 function link(x,y,j,k,r,color){
  p.strokeStyle=color;p.lineWidth=r;p.lineCap='round';p.beginPath();p.moveTo(x,y);p.lineTo(j,k);p.stroke()
 }
 let hip=111+low*13-bound*5-leap*6,shoulder=108+low*21+press*6-spring*16
 let hx=64-load*8-stretch*9,fx=119+stretch*9-load*9
 function leg(front,near){
  let a=front?fx:hx,b=front?shoulder:hip
  let dir=front?1:-1,step=dir*(near?1:-1)*wave
  let toe=(front?119:60)+(near?0:21)+step*23+dir*(stretch*(near?34:11)-spring*16)+low*dir*8
  let floor=142-(near?0:5)-max(0,step)*17-(front?23:13)*leap-spring*(front?8:23)
  let knee=(a+toe)*.5-dir*(front?6:-7)+low*(front?-14:7)
  let joint=(b+floor)*.5-5
  const ink=near?blue:shade
  for(let pass=0;pass<2;pass++){
   let color=pass?ink:outline
   link(a,b,knee,joint,pass?21:26,color)
   link(knee,joint,toe,floor,pass?15:20,color)
  }
  oval(toe+3,floor,14,7,outline);oval(toe+3,floor-1,12,6,ink)
  for(let j=0;j<3;j++)oval(toe+1+j*5,floor+2,2,2.8,near?'#ffdeb8':'#bc948b',-.32)
  if(near){oval(a-2,b-3,7,5,lit);oval(a+2,b-5,2,3,gold);oval(knee-2,joint,2,2,gold)}
 }
 leg(false,false);leg(true,false)
 piece([0,0,33,0,52,41,51,94,66,100,58,129,0,134],54,113,hx-6,hip,stretch*-.67+spring*.43+load*.28+wave*.19)
 const angle=Math.atan2(shoulder-hip,fx-hx)
 const mid=(hx+fx)/2,my=(hip+shoulder)/2
 oval(mid,my-6,54+stretch*8,27,outline,angle)
 oval(mid,my-6,52+stretch*8,25,blue,angle)
 oval(mid+11,my+5,34,12,'#e4bda4',angle)
 oval(mid,my-17,42,11,lit,angle)
 for(let j=0;j<29;j++){
  let x=rand(j)*73-36
  oval(mid+x,my-24+rand(j+31)*21+x*angle,1.2+rand(j+20)*2,2.5,gold,.47)
 }
 leg(false,true);leg(true,true)
 oval(fx+7,shoulder-17,21,20,blue);oval(fx+15,shoulder-14,14,15,'#ffe0b3')
 piece([37,0,189,0,189,102,144,103,113,88,104,80,99,64,48,51],128,86,fx+8,shoulder-21,low*.43+stretch*.26-.39*spring-.23*leap-.10*wave)
 p.restore()
 c.drawImage(poseCanvas,-140*w/189,-214*w/189,290*w/189,235*w/189)
}
