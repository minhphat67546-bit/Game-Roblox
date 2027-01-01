"""Rebuild the L1 pair from the playable templates without editing either source place."""
import argparse
from hashlib import sha256
from pathlib import Path
import json
from xml.etree import ElementTree as ET
from xml.sax.saxutils import escape
from pack_evacuation import pack, MAP, ROOT, item

PAIR = MAP / 'raid07'
RAID = 'Raid-560-07-Orbit-L1.rbxlx'
LOBBY = 'Lobby-Orbit-L1.rbxlx'
CAMERA = 'evacuation/src/client/RaidCameraClearance.client.luau'

def digest(buf):
    return sha256(buf).hexdigest()

def scripts(tree):
    table = {}
    for item in tree.iter('Item'):
        if item.get('class') not in {'LocalScript','Script','ModuleScript'}:
            continue
        name = item.findtext('Properties/string[@name="Name"]')
        if name in table:
            raise ValueError('duplicate script '+name)
        table[name] = item.find('Properties/ProtectedString[@name="Source"]')
    return table

def lobby_counters(buf):
    # The six marker centers in the Orbit template sit on the desks.
    # Shift each prompt 4 studs along +Z onto the walkable side of the desk.
    for label in ('Gallery','Leaderboard','Market','Return','Storage','Workshop'):
        key = ('<string name="Name">Interact_'+label+'</string>').encode()
        if buf.count(key) != 1:
            raise ValueError('missing or duplicate counter '+label)
        start = buf.rindex(b'<Item ', 0, buf.index(key))
        end = buf.index(b'</Properties>', start)
        cf = buf.index(b'<CoordinateFrame name="CFrame">', start, end)
        z = buf.index(b'<Z>', cf, end) + 3
        stop = buf.index(b'</Z>', z, end)
        buf = buf[:z] + str(int(buf[z:stop])+4).encode() + buf[stop:]
    return buf

def generate(name):
    is_raid = name == RAID
    base, manifest = pack('Raid-AC-BD-Mini' if is_raid else 'Lobby-Orbit-UIverse')
    expected = {key:node.text for key,node in scripts(ET.fromstring(base)).items()}
    if not is_raid:
        return lobby_counters(base), manifest
    src = (ROOT/CAMERA).read_text(encoding='utf8')
    expected['RaidCameraClearance'] = src
    manifest[CAMERA] = digest(src.encode())
    template = (PAIR/name).read_bytes()
    slots = scripts(ET.fromstring(template))
    for key in sorted(expected.keys()-slots.keys()):
        if not key.startswith('FinalEvacuation'):
            raise ValueError('missing script '+key)
        node = item('ModuleScript',key,'<ProtectedString name="Source">'+escape(expected[key])+'</ProtectedString>')
        anchor = template.index(b'<Item class="ServerScriptService" ')
        end = template.index(b'</Properties>',anchor)+len(b'</Properties>')
        template = template[:end]+node.encode()+template[end:]
    slots = scripts(ET.fromstring(template))
    if slots.keys() != expected.keys():
        raise ValueError('unexpected script set in '+name)
    # Limit the byte-level change to unique source bodies. Do not re-encode
    # instance IDs, Studio XML shared strings, fonts or the map hierarchy.
    for key, node in slots.items():
        if expected[key] == node.text:
            continue
        old = ('<![CDATA['+node.text+']]>').encode()
        body = ('<![CDATA['+expected[key]+']]>').encode()
        if old not in template:
            old = escape(node.text).encode()
            body = escape(expected[key]).encode()
        elif ']]>' in expected[key]:
            body = escape(expected[key]).encode()
        def tag(content):
            return b'<ProtectedString name="Source">'+content+b'</ProtectedString>'
        if template.count(tag(old)) != 1:
            raise ValueError('source needs a fresh template for '+key)
        template = template.replace(tag(old), tag(body), 1)
    packed = {key:node.text for key,node in scripts(ET.fromstring(template)).items()}
    if packed != expected:
        raise ValueError('source drift')
    def art(xml):
        return [v.findtext('Properties/string[@name="Value"]') for v in ET.fromstring(xml).iter('Item')
                if v.findtext('Properties/string[@name="Name"]')=='PackArt']
    if art(template)!=art(base):
        raise ValueError('PackArt changed, update the template first')
    return template, manifest

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('output', nargs='?', type=Path, help='new folder, omit to check the two tracked places')
    args=parser.parse_args()
    data={}
    if args.output:
        args.output.mkdir(parents=True,exist_ok=False)
    for name in (LOBBY,RAID):
        buf, sources=generate(name)
        if args.output:
            (args.output/name).write_bytes(buf)
        elif buf!=(PAIR/name).read_bytes():
            raise SystemExit('Stale place '+name)
        data[name]={'sha256':digest(buf),'sources':sources}
        print('PASS',name,digest(buf),len(sources),'tracked sources')
    if args.output:
        (args.output/'manifest.json').write_text(json.dumps(data,indent=2)+'\n',encoding='utf8')
if __name__=='__main__':
    main()
