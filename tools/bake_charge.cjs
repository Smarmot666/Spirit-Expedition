// 从已确认样版的关节动作生成 36 帧图集。角色足底在每格 (140,214)。
const {createCanvas,loadImage}=require('@napi-rs/canvas')
const fs=require('fs')
const code=fs.readFileSync('sample13/melee.js','utf8')
const bake=Function('pet','makeCanvas','c',`
 const {sin,cos,PI,round,abs,max,min,pow}=Math,tau=PI*2
 const clamp=x=>max(0,min(x,1)),sm=x=>clamp(x)**2*(3-2*clamp(x)),rand=n=>abs(sin(176.32*n+31.7)*43278.37)%1
 ${code}
 for(let i=0;i<36;i++){
  c.save();c.translate(i%6*290+140,Math.floor(i/6)*235+214)
  attackPose(ram((i-19)/19),189)
  c.restore()
 }
`)
loadImage('sample13/candle.png').then(im=>{
 const sheet=createCanvas(1740,1410)
 bake(im,createCanvas,sheet.getContext('2d'))
 fs.writeFileSync('expedition/runtime_art/charge.bytes',sheet.toBuffer('image/png'))
})
