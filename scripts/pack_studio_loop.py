"""Build the offline solo runner from the exact two packed places. No publishing."""
from pathlib import Path
from xml.etree import ElementTree as ET
from xml.sax.saxutils import escape
from hashlib import sha256
import argparse
from pack_raid07 import ROOT, LOBBY, RAID, scripts, item

def insert(data, service, block):
    i = data.index(b'<Item class="'+service.encode()+b'" ')
    at = data.index(b'</Properties>',i)+len(b'</Properties>')
    return data[:at]+block.encode()+data[at:]

def build(pair):
    data=(pair/LOBBY).read_bytes()
    lobby=ET.fromstring(data)
    raid=ET.parse(pair/RAID)
    a,b=scripts(lobby),scripts(raid)
    for key in b.keys() & a.keys():
        if b[key].text!=a[key].text:
            raise ValueError('places have different versions of '+key)
    schema='Properties/string[@name="Name"]'
    area=next(x for x in raid.find('Item[@class="Workspace"]').findall('Item') if x.findtext(schema)=='Map')
    lights=raid.find('Item[@class="Lighting"]').findall('Item')
    # Isolate the two Studio referent namespaces and reserved shared strings.
    trees=[area,*lights]
    refs={x.get('referent'):'RBX'+sha256(('studio/'+x.get('referent')).encode()).hexdigest()[:32].upper()
          for tree in trees for x in tree.iter('Item')}
    for tree in trees:
        for x in tree.iter('Item'):
            x.set('referent',refs[x.get('referent')])
        for x in tree.iter('Ref'):
            x.text=refs.get(x.text,'null')
    def serial(x):
        return ET.tostring(x,encoding='unicode')
    def script(kind,name,source):
        return item(kind,name,'<ProtectedString name="Source">'+escape(source)+'</ProtectedString>')
    old={x.get('md5') for x in lobby.findall('SharedStrings/SharedString')}
    extra=''.join(serial(x) for x in raid.findall('SharedStrings/SharedString') if x.get('md5') not in old)
    data=data.replace(b'</SharedStrings>',extra.encode()+b'</SharedStrings>')
    data=insert(data,'ServerStorage',item('Folder','RaidScene',children=serial(area))+
                item('Folder','RaidLight',children=''.join(map(serial,lights))))
    code=(ROOT/'evacuation/src/server/StudioLoop.luau').read_text(encoding='utf8')
    data=insert(data,'ServerScriptService',script('ModuleScript','StudioLoop',code))
    data=insert(data,'StarterPlayerScripts',script('LocalScript','RaidCameraClearance',b['RaidCameraClearance'].text))
    result=ET.fromstring(data)
    assert scripts(result).keys()==(a.keys()|b.keys()|{'StudioLoop'})
    return data

if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('pair', type=Path)
    p.add_argument('output', type=Path)
    args=p.parse_args()
    data=build(args.pair)
    with args.output.open('xb') as f:
        f.write(data)
    print('Studio loop',len(data),sha256(data).hexdigest())
