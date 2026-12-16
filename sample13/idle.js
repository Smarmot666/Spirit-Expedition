// 近景查看，复用战斗姿态。循环只改变本地演示时钟。
function idle(t){
 c.imageSmoothingEnabled=false
 c.drawImage(arena,0,4,arena.width,arena.height-8,-340,-55,1960,880)
 rect(0,0,1280,720,'#1c11363a')
 for(let j=0;j<82;j++){
  let f=(t/6+j*.337)%1
  let size=1+3*rand(j)
  rect(rand(7*j)*1280+sin(f*tau+j)*16,620-f*530,size,size,'#fff0af88')
 }
 for(let [id,x,y,w] of [[2,247,502,301],[3,1036,509,330],[0,650,542,366]]){
  let h=w*images[id+1].height/images[id+1].width
  let lift=id===2?52+sin(t*PI)*16:0
  let r=rigs[id];r.pose(t,0,0,0,0)
  groundShadow(x,y,w,lift,id)
  if(id===0)light(x-144,y-9,180,65,'#ff892c',.45+sin(t*11)*.07)
  c.save();c.translate(x,y-lift+(id===3?25:0));if(id===3)c.scale(-1,1)
  r.draw(w,h);c.restore()
  if(!id){
   light(x-144,y-h*.60,107,102,'#ff7809',.42+sin(t*11)*.06)
   for(let j=0;j<14;j++){
    let f=(rand(j)+t)%1
    rect(x-139+sin(j+f*4)*18,y-185-f*87,4*(1-f),5*(1-f),'#ffcf71')
   }
  }
 }
}
