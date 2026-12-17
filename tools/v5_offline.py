# 在旧 Web 包解压目录中运行。先以当前工程导出的 index.pck 替换旧包同名文件。
import base64,pathlib
P=pathlib.Path
s=P('index.html').read_text().replace('101380',str(P('index.pck').stat().st_size))
def enc(name):return base64.b64encode(P(name).read_bytes()).decode()
for f in P('.').glob('*.png'):s=s.replace('"'+str(f)+'"','"data:image/png;base64,'+enc(f)+'"')
js=P('index.js').read_text()
for f in P('.').glob('*worklet.js'):
 js=js.replace("`$" + "{loadPath}"+str(f)[5:]+"`", "'data:application/javascript;base64,"+enc(f)+"'")
tag="""<script>
const bundled={"""+','.join('"'+n+'":"'+enc(n)+'"' for n in ['index.wasm','index.pck'])+"""};
const getFile=window.fetch.bind(window);
window.fetch=async function(input,opts){
 const key=String(input.url||input).split('/').pop();
 if(!(key in bundled))return getFile(input,opts);
 const b=atob(bundled[key]), bytes=new Uint8Array(b.length);
 for(let i=0;i<b.length;i++)bytes[i]=b.charCodeAt(i);
 return new Response(bytes,{headers:{'Content-Type':key.endsWith('.wasm')?'application/wasm':'application/octet-stream','Content-Length':String(bytes.length)}});
};
</script>"""
s=s.replace('<script src="index.js"></script>',tag+'<script>'+js+'</script>')
P('Spirit-V5.html').write_text(s)
