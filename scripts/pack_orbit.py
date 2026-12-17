"""Pack the precomputed sky in small StringValues for Studio and live servers."""
from base64 import b64encode
from uuid import uuid5,NAMESPACE_URL
from pathlib import Path
import re
def item(kind,name,body='',key=''):
    ref='RBX'+uuid5(NAMESPACE_URL,'LastCore/Orbit/'+key+name).hex.upper()
    return f'<Item class="{kind}" referent="{ref}"><Properties><string name="Name">{name}</string>'+body+'</Item>'
def pack(xml):
    blobs=sorted((Path(__file__).resolve().parents[1]/'assets/space').glob('*.zst'))
    assert len(blobs)==16
    data=''
    for file in blobs:
        raw=b64encode(file.read_bytes()).decode()
        chunks=''.join(item('StringValue',f'Chunk{i//120000:02}',f'<string name="Value">{raw[i:i+120000]}</string></Properties>',file.stem) for i in range(0,len(raw),120000))
        data+=item('Folder',file.stem,'</Properties>'+chunks)
    folder='<!--ORBIT-->'+item('Folder','OrbitArt','</Properties>'+data)+'<!--END_ORBIT-->'
    if '<!--ORBIT-->' in xml:
        return re.sub('<!--ORBIT-->.*?<!--END_ORBIT-->',lambda _:folder,xml,flags=re.S)
    pos=re.search('<Item class="ReplicatedStorage" [^>]+><Properties>.*?</Properties>',xml,re.S).end()
    return xml[:pos]+folder+xml[pos:]
