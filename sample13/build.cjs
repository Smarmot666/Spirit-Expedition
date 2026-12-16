const fs=require('fs'),{createCanvas,loadImage}=require('@napi-rs/canvas')
const trace=[...require('./trace.json'),require('./group.json')],src=fs.readFileSync('scene.js','utf8').replace('/*melee*/',fs.readFileSync('melee.js','utf8')).replace('/*rig*/',fs.readFileSync('rig.js','utf8')).replace('/*idle*/',fs.readFileSync('idle.js','utf8')).replace('/*group*/',fs.readFileSync('group.js','utf8'))
const stage=Function(src+';return stage')()
const files=['../expedition/runtime_art/arena-moss.png','candle.png','../expedition/runtime_art/shadow-beast.png','../expedition/runtime_art/bubble-whale.png','../expedition/runtime_art/marten.png']
async function run(){
 const images=await Promise.all(files.map(f=>loadImage(f)))
 const cv=createCanvas(1280,720),view=stage(cv,images,trace,createCanvas)
 if(process.argv[2]==='detail'){
  for(let i=0;i<174;i++){
   view.idle(i/30)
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
 for(let t of [.7,2.43,6.2]){
  view.render(t);fs.writeFileSync('../docs/evidence/v13/'+t+'.png',cv.toBuffer('image/png'))
 }
 for(let t of [.1,.66,1.35]){view.idle(t);fs.writeFileSync('../docs/evidence/v13/idle-'+t+'.png',cv.toBuffer('image/png'))}
 if(fs.existsSync('index.tpl'))fs.writeFileSync('../../Spirit-V13.html',fs.readFileSync('index.tpl','utf8').replace('/*scene*/',()=>src).replace('/*trace*/',JSON.stringify(trace)).replace('/*files*/',JSON.stringify(files.map(f=>'data:image/png;base64,'+fs.readFileSync(f).toString('base64')))))
}
run()
