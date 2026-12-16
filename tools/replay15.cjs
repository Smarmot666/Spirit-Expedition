// 只按顺序播放 Godot 的绘制命令。顶点渐变、亮度和字体使用 Canvas 近似。
const {createCanvas,loadImage}=require('@napi-rs/canvas'),fs=require('fs')
const dir=process.env.SPIRIT_CAPTURE+'/',cv=createCanvas(1280,720),c=cv.getContext('2d'),tex={}
function path(points){
 c.beginPath()
 for(const p of points)c.lineTo(...p)
}
function draw([op,a,b,d,e,f,g,h,i]){
 switch(op){
 case 'set_transform':c.resetTransform();c.translate(...a);if(b)c.rotate(b);if(d)c.scale(...d);break
 case 'set_transform_matrix':c.setTransform(...a);break
 case 'circle':c.fillStyle=d;c.beginPath();c.arc(...a,b,0,Math.PI*2);c.fill();break
 case 'rect':
 if(d===false){c.strokeStyle=b;c.lineWidth=e||1;c.strokeRect(...a)}
 else{c.fillStyle=b;c.fillRect(...a)}break
 case 'arc':c.beginPath();c.arc(...a,b,d,e);c.strokeStyle=g;c.lineWidth=h||1;c.stroke();break
 case 'line':path([a,b]);c.strokeStyle=d;c.lineWidth=e||1;c.stroke();break
 case 'polyline':path(a);c.strokeStyle=b;c.lineWidth=d||1;c.stroke();break
 case 'polygon':case 'colored_polygon':
 if(e){c.drawImage(tex[e],...a[0],a[2][0]-a[0][0],a[2][1]-a[0][1]);break}
 path(a);c.fillStyle=b;c.fill();break
 case 'texture_rect':case 'texture_rect_region':
 c.save()
 if(e){c.globalAlpha=parseInt(e.slice(-2),16)/255;if(e.startsWith('#0'))c.filter='brightness(0)'}
 if(op==='texture_rect_region')c.drawImage(tex[a],...d,...b)
 else c.drawImage(tex[a],...b)
 c.restore();break
 case 'string':c.fillStyle=h||'#fff';c.font=g+'px "Noto Sans CJK SC"';c.textAlign=e===1?'center':'left'
 c.fillText(d,b[0]+(e===1?f/2:0),b[1]);break
 default:throw Error(op)
 }
}
async function run(){
 for(const name of fs.readdirSync(dir).filter(n=>n.endsWith('.png')))tex[name]=await loadImage(dir+name)
 const frames=fs.readFileSync(dir+'frames.jsonl','utf8').trim().split('\n')
 for(let i=0;i<frames.length;i++){
  const key=[6,34,47,61,75,108,174,224,250,264,299,343,402].includes(i)
  if(process.argv[2]==='stills'&&!key)continue
  c.resetTransform();c.imageSmoothingEnabled=false;c.clearRect(0,0,1280,720)
  JSON.parse(frames[i]).forEach(draw)
  if(key)fs.writeFileSync('docs/evidence/v15/'+i+'.png',cv.toBuffer('image/png'))
  if(process.argv[2]!=='stills'&&!process.stdout.write(cv.data()))await new Promise(r=>process.stdout.once('drain',r))
 }
}
run()
