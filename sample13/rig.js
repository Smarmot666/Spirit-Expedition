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
  t=Math.floor(t*24)/24
  const cycle=t*(id===1?3.35:4.25)+id*2.2
  const breath=sin(cycle),sway=sin(cycle*.72),dir=id===1?-1:1
  // 三只角色各有独立的眼眶、闭眼曲线、相位和眨眼节奏。
  const eyes=[[148,63,10.4,10.2],null,[320,169,23.7,23.6],[234,141,11,6.7]][id]
  const phase=t%5.75
  const times=[[.66,1.08,3.97],[],[1.35,4.61],[.38,2.65,5.2]][id]
  const gap=min(...times.map(t0=>abs(phase-t0)))
  const blink=pain>.62?1:1-sm((gap-.073)/.119)
  const perk=(1-clamp(wind+jump+pain+land))*(sm((phase-.31)/.35)-sm((phase-1.18)/.48)+.67*(sm((phase-3.34)/.46)-sm((phase-4.29)/.43)))
  function lid(px,py,pixel){
   const [cx,cy,rx,ry]=eyes,dx=px-pad-cx,dy=py-pad-cy
   const x=dx/rx,y=(dy-(id===3?.37*dx:0))/ry
   if(abs(x)>1.1||abs(y)>1.1||x*x+y*y>1.19)return pixel
   if(blink<.02){
    if((x-.29)**2+(y+.38)**2<.043&&perk>.3)return 0xffffffff
    return pixel
   }
   const arc=(pain>.5?.15-.32*x*x:-.08+.44*x*x),k=1-blink
   const v=y-arc*blink
   if(abs(v)<.165&&abs(x)<.96&&blink>.7)return 0xff281223
   if(abs(v)<k&&k>.23)return raw[(pad+cy+round(ry*v/k+(id===3?.37*dx:0)))*w+px]
   return raw[(pad+cy+round(dy*.30))*w+pad+cx-round(rx*1.18)]
  }
  const speed=sin(t*10),whale=id===2
  for(const n of nodes){
   let {X,Y,neck,tail,legs,crest,toe}=n
   let lock=whale?1:1-legs
   let nod=neck*(.038*sin(cycle+.63)-.047*jump+.07*wind-.09*pain)
   if(id===0)nod+=neck*perk*(.046-.30*(X-.67))
   if(id===3)nod-=neck*perk*.058
   let body=lock*(breath*.024+.084*wind+.077*land)
   let wag=tail*(perk*.033*sin(t*9)+.085*sin(cycle*1.3+X*3)+.09*jump-.063*wind)
   let flick=crest*(perk*(id===0?.035*sin(phase*9-Y*3):.025)+.033*sin(cycle-2.8*Y)+.052*jump-.062*wind)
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
     if(eyes&&abs(px-pad-eyes[0])<eyes[2]*1.2&&abs(py-pad-eyes[1])<eyes[3]*2)pixel=lid(px,py,pixel)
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
