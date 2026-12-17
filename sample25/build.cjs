const fs=require('fs'),{createCanvas,loadImage}=require('@napi-rs/canvas')
const trace=require('./trace.json'),src=fs.readFileSync('scene.js','utf8')
const stage=Function(src+';return stage')()
const files=['../expedition/runtime_art/arena-ruins.png','candle.png','../expedition/runtime_art/shadow-beast.png']
async function run(){
 const images=await Promise.all(files.map(f=>loadImage(f)))
 const cv=createCanvas(1280,720),view=stage(cv,images,trace,createCanvas)
 if(process.argv[2]==='movie'){
  for(let i=0;i<view.length*30;i++){
   view.render(i/30)
   if(!process.stdout.write(cv.data()))await new Promise(r=>process.stdout.once('drain',r))
  }
  return
 }
 for(let [i,e] of trace[1].entries()){
  let t=1.35+i*2.25+1.09
  if(String(view.render(t+.01))!==String(e.slice(2,4)))throw Error('incorrect HP')
  if(String(view.render(t-.01,false))!==String(i?trace[1][i-1].slice(2,4):trace[0]))throw Error('early HP')
 }
 for(let t of [.7,2.18,2.56,6.72,17]){
  view.render(t);fs.writeFileSync('../docs/evidence/v10/'+t+'.png',cv.toBuffer('image/png'))
 }
 if(fs.existsSync('index.tpl'))fs.writeFileSync('../../Spirit-25D.html',fs.readFileSync('index.tpl','utf8').replace('/*scene*/',()=>src).replace('/*trace*/',JSON.stringify(trace)).replace('/*files*/',JSON.stringify(files.map(f=>'data:image/png;base64,'+fs.readFileSync(f).toString('base64')))))
}
run()
