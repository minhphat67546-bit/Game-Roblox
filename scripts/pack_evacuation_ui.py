"""Make private, reproducible UI copies only. Never reserialize terrain or models."""
import argparse
import base64
import hashlib
import json
from pathlib import Path
import re
from xml.etree import ElementTree as ET
from xml.sax.saxutils import escape

ROOT = Path(__file__).resolve().parents[1]
MAP_SHA = '45d7be4661bf1fddae5ea76a6066eb055f2deb85'
MAPS = {
    'Lobby-Orbit-UIverse': '46ad3c534dcc9570bb9c6b411571943fff7b7bf499651a8f8031c41e1f8bf662',
    'Raid-AC-BD-Mini': '3968f7da74efe8f3fa3d916a17bf2a0e7728aa9c4f1ddd1b837860a9eabc91ea',
}
CLIENT = ('EvacuationBridge EvacuationMap EvacuationStations EvacuationUI FlightHUD '
          'Inspection ItemModels Journal LootFeedback Movement PackLayout PackMenu '
          'PackStyle Swords TradeUI LootHUD.client').split()
SHARED = ['Collection', 'Field', 'Gear', 'SlotGrid']


def sha(data):
    return hashlib.sha256(data).hexdigest()


def item(kind, name, props='', children=''):
    ref = sha((kind + '/' + name).encode())[:32].upper()
    return (f'<Item class="{kind}" referent="RBX{ref}"><Properties>'
            f'<string name="Name">{name}</string>{props}</Properties>{children}</Item>')


def build(data, raid, preview):
    original = data.decode()
    xml = original
    if raid:
        scripts = list(re.finditer(r'<Item class="LocalScript" [^>]+>.*?</Item>', xml, re.S))
        if len(scripts) != 1 or 'name="Name">RaidRouteDemo<' not in scripts[0][0]:
            raise ValueError("unrecognized demo")
        xml = xml.replace(scripts[0][0], '')
    stripped = xml
    files = {}

    def module(path, name, kind='ModuleScript'):
        source = (ROOT / path).read_text(encoding='utf-8')
        files[name] = (path, source)
        return item(kind, name, '<ProtectedString name="Source">'+escape(source)+'</ProtectedString>')

    client = ''.join(module(("evacuation/" if n.startswith(("Evacuation","LootHUD")) else "")+f'src/client/{n}.luau' , n.split('.')[0],
                            'LocalScript' if n.endswith('.client') else 'ModuleScript') for n in CLIENT)
    if not raid:
        client += item('Folder', 'OrbitLobby')
    if preview:
        client += module('tests/evacuation_preview.luau', 'StudioPreview')
        client += module('tests/evacuation_fixture.luau', 'StudioItems')
    shared = ''.join(module(f'src/shared/{n}.luau', n) for n in SHARED)
    shared += item('Folder', 'ItemArt')  # explicit fallback, no third-party art copied
    atlas = base64.b64encode((ROOT / 'assets/ui/Pack.zst').read_bytes()).decode()
    shared += item('StringValue', 'PackArt', '<string name="Value">'+atlas+'</string>')
    inserts = {'StarterPlayerScripts':item('Folder','FinalEvacuationUI',children=client),
               'ReplicatedStorage':shared}
    for service, block in inserts.items():
        anchor = f'<Item class="{service}" '
        if xml.count(anchor) != 1:
            raise ValueError(service)
        end = xml.index('</Properties>',xml.index(anchor))+len('</Properties>')
        xml = xml[:end]+block+xml[end:]
    check = xml
    for block in inserts.values():
        check = check.replace(block,'',1)
    if check != stripped:
        raise ValueError('unexpected mutation outside UI')
    tree = ET.fromstring(xml.encode())
    verified = set()
    for node in tree.iter('Item'):
        if node.get('class') in ('Script','RemoteEvent','RemoteFunction'):
            raise ValueError('unexpected server or transport')
        if node.get('class') not in ('LocalScript','ModuleScript'):
            continue
        name = node.findtext('Properties/string[@name="Name"]')
        if name == 'FirstView' and not raid:
            continue
        source = node.findtext('Properties/ProtectedString[@name="Source"]')
        if name not in files or source != files[name][1] or name in verified:
            raise ValueError(name)
        verified.add(name)
    if verified != set(files):
        raise ValueError('missing sources')
    return xml.encode(), {path:sha(source.encode()) for path,source in files.values()}


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('maps',type=Path)
    parser.add_argument('output',type=Path)
    parser.add_argument('--studio-fixture',action='store_true')
    a = parser.parse_args()
    raw = {n:(a.maps/(n+'.rbxlx')).read_bytes() for n in MAPS}
    if any(sha(v)!=MAPS[n] for n,v in raw.items()):
        raise ValueError("map SHA mismatch")
    if sha((a.maps/'markers.csv').read_bytes())!='ae7722e9ae0a78e751154c14044f8a47844db14ce90173987eac972ee2fb4a95':
        raise ValueError("marker SHA mismatch")
    a.output.mkdir(parents=True,exist_ok=False)
    report={'mapCommit':MAP_SHA,'fixture':a.studio_fixture,'maps':{}}
    for name,data in raw.items():
        out,sources=build(data,name.startswith('Raid'),a.studio_fixture)
        path=a.output/(name+'-UI.rbxlx')
        path.write_bytes(out)
        report['maps'][path.name]={'input':MAPS[name],'sha256':sha(out),'sources':sources}
        print('PASS',path.name,len(sources),'Source, unchanged bytes outside UI/demo',sha(out))
    (a.output/'manifest.json').write_text(json.dumps(report,indent=2)+'\n',encoding='utf-8')


if __name__=='__main__':
    main()
