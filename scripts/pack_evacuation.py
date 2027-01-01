"""Package the two handoffs independently of the legacy LastCore place."""
import argparse
import json
from pathlib import Path
from xml.etree import ElementTree as ET
from xml.sax.saxutils import escape

from pack_evacuation_ui import ROOT, MAPS, MAP_SHA, build, item, sha

MAP = ROOT / 'maps/final-evacuation'
CSV_SHA = 'ae7722e9ae0a78e751154c14044f8a47844db14ce90173987eac972ee2fb4a95'


def pack(name):
    data = (MAP / (name+'.rbxlx')).read_bytes()
    if sha(data) != MAPS[name]:
        raise ValueError(name)
    raid = name.startswith('Raid')
    ui, sources = build(data, raid, False)
    xml = ui.decode()
    expected = {}

    def module(path, kind='ModuleScript'):
        path = 'evacuation/src/' + path + '.luau'
        source = (ROOT/path).read_text(encoding='utf-8')
        sources[path] = sha(source.encode())
        key = Path(path).name.split('.')[0]
        expected[key] = source
        return item(kind, key, '<ProtectedString name="Source">'+escape(source)+'</ProtectedString>')

    server = ''.join(module('server/FinalEvacuation'+n) for n in ('Raid','Markers','Admission','Settlement','Gameplay','Session','Config','Queue','Ledger','Transport','Travel'))
    server += module('server/Host.server','Script')
    if not raid:
        server += item('Folder','LobbyHost')
    inserts = {
        '<Item class="ServerScriptService" ': server,
        '<Item class="ReplicatedStorage" ': module('shared/FinalEvacuationContract') + item('RemoteEvent','EvacuationV2'),
        '<string name="Name">FinalEvacuationUI</string>': module('client/Transport.client','LocalScript'),
    }
    for anchor, block in inserts.items():
        if xml.count(anchor) != 1:
            raise ValueError(anchor)
        at = xml.index('</Properties>',xml.index(anchor))+len('</Properties>')
        xml = xml[:at]+block+xml[at:]
    restored = xml
    for block in inserts.values():
        restored = restored.replace(block,'',1)
    if restored.encode()!=ui:
        raise ValueError('geometry')
    for path in sources:
        expected[Path(path).name.split('.')[0]]=(ROOT/path).read_text(encoding='utf-8')
    for node in ET.fromstring(xml.encode()).iter('Item'):
        if node.get('class') not in ('ModuleScript','Script','LocalScript'):
            continue
        key = node.findtext('Properties/string[@name="Name"]')
        if key=='FirstView' and not raid:
            continue
        if expected.pop(key)!=node.findtext('Properties/ProtectedString[@name="Source"]'):
            raise ValueError(key)
    if expected or len(sources)!=34:
        raise ValueError(expected)
    return xml.encode(), sources


def main():
    parser=argparse.ArgumentParser()
    parser.add_argument('output',type=Path)
    out=parser.parse_args().output
    if sha((MAP/'markers.csv').read_bytes())!=CSV_SHA:
        raise ValueError('marker manifest mismatch')
    out.mkdir(parents=True,exist_ok=False)
    manifest={'originalCommit':MAP_SHA,'markers':CSV_SHA,'places':{}}
    for name in MAPS:
        data,sources=pack(name)
        path=out/(name+'-QA.rbxlx')
        path.write_bytes(data)
        manifest['places'][path.name]=dict(original=MAPS[name],sha256=sha(data),sources=sources)
        print('PASS',path.name,sha(data),len(sources),'Source, no geometry edits')
    (out/'manifest.json').write_text(json.dumps(manifest,indent=2)+'\n',encoding='utf-8')


if __name__=='__main__':
    main()
