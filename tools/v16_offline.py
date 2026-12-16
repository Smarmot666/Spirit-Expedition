"""保持 V15 Web 引擎及其导入资源，替换主脚本，附加动作图集。"""
from pathlib import Path
import argparse, base64, struct, hashlib, tempfile
from v8_offline import bundle

def build(template, target):
    old = template.read_text().split('"index.pck":"', 1)[1].split('"', 1)[0]
    data = base64.b64decode(old)
    magic, fmt, major, minor, patch, flags, base, index = struct.unpack_from('<4s5IQQ', data)
    if (magic, fmt, major, minor, patch, flags, base) != (b'GDPC',4,4,7,2,2,112):
        raise ValueError('需要 V15 的 Godot 4.7.2 Web 包')
    count, = struct.unpack_from('<I',data,index)
    pos=index+4
    entries={}
    for _ in range(count):
        n, = struct.unpack_from('<I',data,pos)
        name=data[pos+4:pos+4+n].rstrip(b'\0').decode()
        pos+=n+4
        offset,size,digest,mode=struct.unpack_from('<QQ16sI',data,pos)
        pos+=36
        if mode or offset+size+base>index: raise ValueError(name)
        entries[name]=data[base+offset:base+offset+size]
    for key in ['skills.gd.remap','skills.gdc','main.gd.remap','main.gdc']:entries.pop(key,None)
    entries.pop('runtime_art/motions.bytes',None)
    for name in ['main.gd','skills.gd','realtime.gd','runtime_art/charge.bytes','motion.gd']+[f'runtime_art/motion-{i}.bytes' for i in range(14)]:
        entries[name]=(Path('expedition')/name).read_bytes()
    out=bytearray(data[:base])
    directory=bytearray(struct.pack('<I',len(entries)))
    for name,content in sorted(entries.items()):
        key=name.encode()
        key+=bytes(-len(key)%4)
        directory+=struct.pack('<I',len(key))+key
        directory+=struct.pack('<QQ16sI',len(out)-base,len(content),hashlib.md5(content).digest(),0)
        out+=content
        out+=bytes(-len(out)%16)
    struct.pack_into('<Q',out,32,len(out))
    with tempfile.TemporaryDirectory() as folder:
        pack=Path(folder)/'v15.pck'
        pack.write_bytes(out+directory)
        bundle(template,pack,target)

if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('template',type=Path)
    parser.add_argument('target',type=Path)
    args=parser.parse_args()
    build(args.template,args.target)
