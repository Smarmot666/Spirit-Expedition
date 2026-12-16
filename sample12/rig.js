// 局部关节位移场。每格反向采样原画，保留像素边缘，地面动作锁住足尖。
function rig(src,id){
 const pad=56,W=src.width,H=src.height,w=W+pad*2,h=H+pad*2
 const out=makeCanvas(w,h),ctx=out.getContext('2d',{willReadFrequently:true})
 ctx.drawImage(src,pad,pad)
 const raw=new Uint32Array(ctx.getImageData(0,0,w,h).data.buffer)
 const frame=ctx.createImageData(w,h),dst=new Uint32Array(frame.data.buffer)
 const cell=id===0?4:7,cols=Math.ceil(w/cell)+1,rows=Math.ceil(h/cell)+1
 const nodes=[]
 for(let j=0;j<rows;j++)for(let i=0;i<cols;i++){
  const x=i*cell-pad,y=j*cell-pad,X=x/W,Y=y/H
  const front=id===1?1-X:X
  const neck=sm((front-.50)*4)*sm((.96-Y)*4)
  const tail=sm((.44-front)*4.6)*sm((.92-Y)*3)
  const legs=sm((Y-.66)*3.4)
  const crest=sm((.4-Y)*3)*sm((front-.22)*5)*sm((.91-front)*6)
  const toe=sin(X*22)*legs
  nodes.push({x,y,X,Y,neck,tail,legs,crest,toe,dx:0,dy:0})
 }
 function pose(t,wind,jump,pain,land){
  t=Math.floor(t*16)/16
  const cycle=t*(id===1?3.35:4.25)+id*2.2
  const breath=sin(cycle),sway=sin(cycle*.72),dir=id===1?-1:1
  const blink=abs((t+1.75)%2.75-2.35)<.078||pain>.62
  const speed=sin(t*10),whale=id===2
  for(const n of nodes){
   let {X,Y,neck,tail,legs,crest,toe}=n
   let lock=whale?1:1-legs
   let nod=neck*(.038*sin(cycle+.63)-.047*jump+.07*wind-.09*pain)
   let body=lock*(breath*.024+.084*wind+.077*land)
   let wag=tail*(.085*sin(cycle*1.3+X*3)+.09*jump-.063*wind)
   let flick=crest*(.054*sin(cycle-2.8*Y)+.085*jump-.062*wind)
   n.dx=W*(dir*(neck*(.024*sway-.057*wind+.058*jump-.067*pain)-flick+toe*jump*.028+tail*.04*sway)+
     (id===0?tail*sm((.42-Y)*4)*sin(12*t+Y*7)*.047:0))
   n.dy=H*(body+nod+wag+flick*.55-legs*jump*(.073+.031*speed*toe)+
    (whale?.051*sin(X*7+t*4):0))
  }
  for(let j=0;j<rows-1;j++)for(let i=0;i<cols-1;i++){
   const q=j*cols+i,a=nodes[q],b=nodes[q+1],d=nodes[q+cols],e=nodes[q+cols+1]
   for(let y=j*cell;y<min(h,(j+1)*cell);y++){
    let v=y/cell-j,dx=mix(a.dx,d.dx,v),dy=mix(a.dy,d.dy,v)
    let sx=(mix(b.dx,e.dx,v)-dx)/cell,sy=(mix(b.dy,e.dy,v)-dy)/cell
    for(let x=i*cell;x<min(w,(i+1)*cell);x++,dx+=sx,dy+=sy){
     let px=round(x-dx),py=round(y-dy),pixel=raw[py*w+px]||0
     if(!id&&blink){
      let ex=px-pad-149,ey=py-pad-63
      if(ex*ex+ey*ey<110)pixel=abs(ey-2+ex*ex*.033)<1.7?0xff270f10:raw[(pad+51)*w+pad+148]
     }
     dst[y*w+x]=pixel
    }
   }
  }
  ctx.putImageData(frame,0,0)
  return out
 }
 function draw(w,h){let r=w/W;c.drawImage(out,round(-w/2-pad*r),round(-h-pad*r),round(out.width*r),round(out.height*r))}
 return {pose,draw}
}
const rigs=images.slice(1).map(rig)
