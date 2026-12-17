const fs=require('fs'),{createCanvas,loadImage}=require('@napi-rs/canvas')
const trace=[...require('./trace.json'),require('./group.json')],src=fs.readFileSync('scene.js','utf8').replace('/*melee*/',fs.readFileSync('melee.js','utf8')).replace('/*rig*/',fs.readFileSync('rig.js','utf8')).replace('/*group*/',fs.readFileSync('group.js','utf8'))
const stage=Function(src+';return stage')()
const files=['../expedition/runtime_art/arena-ruins.png','candle.png','../expedition/runtime_art/shadow-beast.png','../expedition/runtime_art/bubble-whale.png','../expedition/runtime_art/marten.png']
async function run(){
 const images=await Promise.all(files.map(f=>loadImage(f)))
 const cv=createCanvas(1280,720),view=stage(cv,images,trace,createCanvas)
 if(process.argv[2]==='detail'){
  for(let i=0;i<204;i++){
   view.render(6.78+i/80,false)
   if(!process.stdout.write(cv.data()))await new Promise(r=>process.stdout.once('drain',r))
  }
  return
 }
 if(process.argv[2]==='movie'){
  for(let i=0;i<view.length*30;i++){
   view.render(i/30)
   if(!process.stdout.write(cv.data()))await new Promise(r=>process.stdout.once('drain',r))
  }
  return
 }
 for(let [i,e] of trace[1].entries()){
  let t=5.6+1.35+i*2.25+1.09
  if(String(view.render(t+.01))!==String(e.slice(2,4)))throw Error('incorrect HP')
  if(String(view.render(t-.01,false))!==String(i?trace[1][i-1].slice(2,4):trace[0]))throw Error('early HP')
 }
 for(let [i,t] of [2.67,2.96,3.27].entries()){
  if(view.render(t-.001)!==[71,47,32][i]||view.render(t+.001)!==[47,32,0][i])throw Error('group hp')
 }
 for(let t of [.7,2.43,2.68,6.2,7.78,8.05]){
  view.render(t);fs.writeFileSync('../docs/evidence/v12/'+t+'.png',cv.toBuffer('image/png'))
 }
 if(fs.existsSync('index.tpl'))fs.writeFileSync('../../Spirit-V12.html',fs.readFileSync('index.tpl','utf8').replace('/*scene*/',()=>src).replace('/*trace*/',JSON.stringify(trace)).replace('/*files*/',JSON.stringify(files.map(f=>'data:image/png;base64,'+fs.readFileSync(f).toString('base64')))))
}
run()
