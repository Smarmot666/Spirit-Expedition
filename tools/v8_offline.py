"""复用同版 Godot 4.7.2 离线运行时，更新完整内嵌的 Web 资源包和长度。"""
import argparse
import base64
from pathlib import Path
import re

def bundle(template, pack, target):
    html = template.read_text(encoding="utf-8")
    payload = pack.read_bytes()
    if not payload.startswith(b"GDPC"):
        raise ValueError("需要 Godot PCK")
    prefix = '"index.pck":"'
    start = html.index(prefix) + len(prefix)
    html = html[:start] + base64.b64encode(payload).decode("ascii") + html[html.index('"', start):]
    html, count = re.subn(r'"index.pck":\d+', f'"index.pck":{len(payload)}', html)
    if count != 1:
        raise ValueError("未找到唯一资源包长度字段")
    # 本地文件不支持 Service Worker，跳过引擎的离线更新查询。
    html = html.replace('if("serviceWorker"in navigator){try{const cb=',
                        'if(location.protocol!=="file:"&&"serviceWorker"in navigator){try{const cb=')
    target.write_text(html, encoding="utf-8")

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ("template", "pack", "target"):
        parser.add_argument(name, type=Path)
    args = parser.parse_args()
    bundle(args.template, args.pack, args.target)
