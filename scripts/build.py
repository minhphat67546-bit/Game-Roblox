"""Synchronize Luau sources with the LastCore place without reserializing the map."""
import argparse
from base64 import b64encode
from pack_orbit import item, pack
from market import pack_market
from city_blocks import pack_blocks
from city import city
from trees import street_trees
from training import training
from districts import pack_districts
import re
from pathlib import Path
from xml.etree import ElementTree as ET
from uuid import NAMESPACE_URL, uuid5

ROOT = Path(__file__).resolve().parents[1]
PLACE = ROOT / "LastCore.rbxlx"
SERVICES = {
    "server": "ServerScriptService",
    "shared": "ReplicatedStorage",
    "client": "StarterPlayerScripts",
}


def _service_span(xml, service):
    start_m = re.search(r'<Item class="' + service + r'" [^>]+>', xml)
    if not start_m:
        raise ValueError(f"Missing service {service}")
    pos = start_m.end()
    depth = 1
    for m in re.finditer(r'<Item\b|</Item>', xml[pos:]):
        if m.group(0) == "</Item>":
            depth -= 1
            if depth == 0:
                return start_m.start(), pos + m.end()
        else:
            depth += 1
    raise ValueError(f"Unclosed service {service}")


def sync(xml, service, path):
    name = path.name.split(".")[0]
    source = path.read_text(encoding="utf-8")
    if "]]>" in source:
        raise ValueError(f"CDATA terminator in {path}")
    prefix = f'<string name="Name">{name}</string><ProtectedString name="Source"><![CDATA['
    suffix = "]]></ProtectedString>"
    if prefix in xml:
        if xml.count(prefix) != 1:
            raise ValueError(f"Ambiguous script {name}")
        before, rest = xml.split(prefix)
        return before + prefix + source + suffix + rest.split(suffix, 1)[1]

    # Studio-saved places format Properties across multiple lines with arbitrary property order.
    s_start, s_end = _service_span(xml, service)
    chunk = xml[s_start:s_end]
    item_pat = re.compile(
        r'(<Item class="(?:Script|LocalScript|ModuleScript)"[^>]*>\s*<Properties>)(.*?)(</Properties>)',
        re.S,
    )
    name_tag = f'<string name="Name">{name}</string>'
    src_pat = re.compile(r'(<ProtectedString name="Source"><!\[CDATA\[)(.*?)(\]\]></ProtectedString>)', re.S)
    matches = []
    for m in item_pat.finditer(chunk):
        if name_tag in m.group(2):
            sm = src_pat.search(m.group(2))
            if sm:
                matches.append((m, sm))
    if len(matches) == 1:
        m, sm = matches[0]
        abs_start = s_start + m.start(2) + sm.start(2)
        abs_end = s_start + m.start(2) + sm.end(2)
        return xml[:abs_start] + source + xml[abs_end:]
    if len(matches) > 1:
        raise ValueError(f"Ambiguous script {name} in {service}")

    # New modules only. Never replace a missing entry script with a module.
    if path.name != name + ".luau":
        raise ValueError(f"Missing entry point {name}")
    header = re.search(r'<Item class="' + service + r'" [^>]+>\s*<Properties>.*?</Properties>', xml, re.S)
    if not header:
        raise ValueError(f"Missing service {service}")
    ref = "RBX" + uuid5(NAMESPACE_URL, f"LastCore/{service}/{name}").hex.upper()
    item_xml = (f'<Item class="ModuleScript" referent="{ref}"><Properties>'
                + prefix + source + suffix + "</Properties></Item>")
    return xml[:header.end()] + item_xml + xml[header.end():]


def build(check):
    original = PLACE.read_bytes()
    xml = original.decode("utf-8")
    if "<!--END_ISLANDS-->" in xml and "<!--END_ORBIT-->" in xml:
        xml = pack_market(pack(xml))
        xml = re.sub(r"<!--ARK-->.*?<!--END_ARK-->", "", xml, flags=re.S)
        xml, trees = street_trees(xml)
        xml = pack_blocks(pack_districts(xml))
        xml = xml.replace("<!--END_ISLANDS-->", "<!--END_ISLANDS--><!--ARK-->" + city() + trees + training() + "<!--END_ARK-->")
        atlas = b64encode((ROOT / "assets/ui/Pack.zst").read_bytes()).decode("ascii")
        if len(atlas) > 120000:
            raise ValueError("Split the UI atlas before it exceeds a StringValue chunk")
        icons = item("StringValue", "PackArt", f'<string name="Value">{atlas}</string></Properties>')
        xml = re.sub(r"<!--PACK_ART-->.*?<!--END_PACK_ART-->", "", xml, flags=re.S)
        xml = xml.replace("<!--END_ORBIT-->", "<!--END_ORBIT--><!--PACK_ART-->" + icons + "<!--END_PACK_ART-->")
    for folder, service in SERVICES.items():
        for path in sorted((ROOT / "src" / folder).glob("*.luau")):
            xml = sync(xml, service, path)
    root = ET.fromstring(xml)
    refs = [i.attrib["referent"] for i in root.iter("Item")]
    if len(set(refs)) != len(refs):
        raise ValueError("Duplicate Roblox referent")
    data = xml.encode("utf-8")
    if data != original:
        if check:
            raise SystemExit("LastCore.rbxlx needs updating. Run python3 scripts/build.py")
        PLACE.write_bytes(data)
    print(f"{PLACE.name}: {len(refs)} instances, {len(list(root.iter('ProtectedString')))} scripts")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--check", action="store_true")
    build(parser.parse_args().check)
