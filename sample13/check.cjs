const {createCanvas,loadImage}=require('@napi-rs/canvas'),fs=require('fs'),assert=require('node:assert/strict')
const ui={battle:createCanvas(1280,720)},getElementById=id=>ui[id]??={setAttribute(k,v){this[k]=v}}
const document={getElementById,createElement:()=>createCanvas(1,1)}
const paths=["../expedition/runtime_art/arena-moss.png","candle.png","../expedition/runtime_art/shadow-beast.png","../expedition/runtime_art/bubble-whale.png","../expedition/runtime_art/marten.png"]
class Image{decode(){const path=paths.shift();assert.ok(fs.readFileSync(path).equals(Buffer.from(this.src.split(",")[1],"base64")));return loadImage(path).then(i=>Object.assign(this,{native:i}))}}
const script=fs.readFileSync('../../Spirit-V13.html','utf8').split('<script>')[1].split('</script>')[0]
const body=script.split('load().catch')[0].concat('return load()').replace('return im})).','return im.native})).').replace('return im}))','return im.native}))').replace('load().catch','return load().catch')
Function('document','Image','requestAnimationFrame',body)(document,Image,()=>{}).then(()=>{
 ui.toggle.onclick();assert.equal(ui.toggle.textContent,'播放')
 ui.seek.value='6.5';ui.seek.oninput();assert.ok(ui.stamp.textContent.startsWith('6.5'))
 ui.fixed.onclick();assert.equal(ui.fixed['aria-pressed'],'true')
 ui.speed.onclick();assert.equal(ui.speed.textContent,'0.5 ×')
 ui.idle.onclick();assert.equal(ui.seek.max,5.75)
 ui.solo.onclick();assert.equal(ui.seek.value,5.6)
 ui.again.onclick();assert.equal(ui.seek.value,0);assert.equal(ui.toggle.textContent,'暂停')
 console.log('PASS simulated inputs')
})
