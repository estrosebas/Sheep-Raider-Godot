"""Native GeyserIn/Out links, boxes, trajectories and Wolf umbrella clips."""
import json
import struct
import sys
from pathlib import Path
from extract_run_assets import decode

ROOT = Path(__file__).resolve().parents[1]
folder = Path(sys.argv[1])
base = ROOT/'assets/levels'/folder.name.lower().replace('-', '_')
war = next(folder.glob('*.[wW][aA][rR]')).read_bytes()
table = struct.unpack_from('<%dI' % struct.unpack_from('<I',war,12)[0],war,16)
pointer = next(entry & 0xffffff for entry in table if entry >> 24 == 0x82)
count = struct.unpack_from('<I',war,pointer)[0]
pointer += 4
exports = {}
for _ in range(count):
    identity, length = struct.unpack_from('<HH',war,pointer)
    exports[identity] = struct.unpack_from(f'<{length}I',war,pointer+4)
    pointer += 4+length*4

def boxes(identity):
    result = []
    for pointer in exports.get(identity,[]):
        flags,*corners = struct.unpack_from('<I6h',war,pointer)
        result.append(dict(flags=flags,min=corners[:3],max=corners[3:]))
    return result

def object_id(identity):
    return next((index for index,entry in enumerate(table)
                 if (entry & 0xffffff) in exports.get(identity,[])), -1)

def trajectory(identity):
    pointer = exports[identity][0]
    count = struct.unpack_from('<H',war,pointer)[0]
    return [list(struct.unpack_from('<3h',war,pointer+2+index*6)) for index in range(count)]

entities = json.loads((base/'data/entities.json').read_text())
records = []
for entity in entities:
    kind = entity['class_id']
    if kind not in [72,73,186]: continue
    props = entity['props']
    record = dict(entity)
    if kind == 72:
        record.update(detect=boxes(props['0x4']),output=object_id(props['0x14']),
                      controller=object_id(props['0x10']),idle_seconds=props['0xc']*1.024,
                      active_seconds=props['0x20']*1.024,cork_seconds=props['0x18']*1.024,
                      transit_seconds=props['0x1c'])
    elif kind == 73:
        record.update(detect=boxes(props['0x10']),always=bool(props['0x0']),
                      trajectory=trajectory(props['0x14']),wolf_trajectory=trajectory(props['0x18']))
    else:
        record.update(detect=boxes(props['0x0']),output=object_id(props['0x4']),transit_seconds=props['0x8'])
    records.append(record)
(base/'data/geysers.json').write_text(json.dumps(records,indent=2)+'\n')
pointer = table[0] & 0xffffff
joints = struct.unpack_from('<H',war,pointer+24)[0]
pointer = struct.unpack_from('<I',war,pointer+16)[0]
count = struct.unpack_from('<I',war,pointer)[0]
names = {war[p:p+8].split(b'\0')[0].decode().lower():p
         for p in struct.unpack_from(f'<{count}I',war,pointer+4) if p}
clips = {f'umbrella_{i}':decode(war,names[f'umbrel{i}'],joints) for i in range(1,12)}
clips.update({f'geyser_{alias}':decode(war,names[name],joints)
              for alias,name in [('in','torna4'),('out','torna5')]})
(ROOT/'assets/models/ralph_geyser_data.json').write_text(json.dumps(clips,separators=(',',':')))
audit_path = base/'data/import_audit.json'
audit = json.loads(audit_path.read_text())
audit['pending_exclusive_classes'] = [82,83]
audit_path.write_text(json.dumps(audit,indent=2)+'\n')
sequence_path = base/'cinematics/sequence_3.json'
sequence = json.loads(sequence_path.read_text())
sequence['return_blend_seconds'] = 1.0
sequence_path.write_text(json.dumps(sequence,separators=(',',':')))
catalog_path = ROOT/'assets/cinematics/camera_catalog.json'
catalog = json.loads(catalog_path.read_text())
for entry in catalog['sequences'].values():
    if entry['source'].endswith('lvl_08/cinematics/sequence_3.json'):
        entry['return_transition'] = 'none'
catalog_path.write_text(json.dumps(catalog,indent=2)+'\n')
print('Native geyser records',len(records),'Wolf clips',len(clips))
