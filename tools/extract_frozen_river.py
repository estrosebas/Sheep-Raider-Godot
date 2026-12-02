"""Native FrozenRiver route, Crane properties and breakable ice animations."""
import json
import struct
import sys
from pathlib import Path
from extract_shared_items import read_rig
from extract_run_assets import decode

ROOT = Path(__file__).resolve().parents[1]
decomp, folder = map(Path,sys.argv[1:3])
sys.path.insert(0,str(decomp/'tools'))
import level_editor as editor
import war_meshes
base = ROOT/'assets/levels/lvl_08'
war = next(folder.glob('*.[wW][aA][rR]')).read_bytes()
raw = next(folder.glob('*.[dD][aA][vV]')).read_bytes()
table = struct.unpack_from('<%dI'%struct.unpack_from('<I',war,12)[0],war,16)
p = next(v & 0xffffff for v in table if v >> 24 == 0x82)
count = struct.unpack_from('<I',war,p)[0]
p += 4
exports = {}
for _ in range(count):
    identity,length = struct.unpack_from('<HH',war,p)
    exports[identity] = struct.unpack_from(f'<{length}I',war,p+4)
    p += 4+length*4

def boxes(identity):
    result = []
    for p in exports.get(identity,[]):
        flags,*v = struct.unpack_from('<I6h',war,p)
        result.append(dict(flags=flags,min=v[:3],max=v[3:]))
    return result

def camera(identity):
    if not identity: return None
    focal,*v = struct.unpack_from('<H6h',war,exports[identity][0])
    return dict(focal=focal,rotation=v[:3],eye=v[3:])

entities = json.loads((base/'data/entities.json').read_text())
river = next(e for e in entities if e['class_id']==83)
crane = next(e for e in entities if e['class_id']==82)
p = exports[river['props']['0x8']][0]
count = struct.unpack_from('<H',war,p)[0]
points = [list(struct.unpack_from('<3h',war,p+2+i*6)) for i in range(count)]
data = dict(river=river,crane=crane,water=boxes(river['props']['0x4']),trajectory=points,
            river_camera=camera(river['props']['0x0']),crane_camera=camera(crane['props']['0x4']),
            floes=[e['res'] for e in entities if e['class_id']==79],
            source='FrozenRiver::LaunchFloe/MoveCargo; Crane::SetState/HandleMessage; Wolf frozen states')
(base/'data/frozen_river.json').write_text(json.dumps(data,indent=2)+'\n')
resource = next(v for v in table if (v & 0xffffff)==exports[212][0])
rig = read_rig(war,resource,editor,war_meshes,editor.dav_tables(raw),{s:s for s in ['closed','freeze5','freeze6']})
rig.update(rotation_order='ZXY',rotation_axis_sign=[1,1,-1])
target = base/'effects/frozen_shore'
target.mkdir(parents=True,exist_ok=True)
(target/'worn_data.json').write_text(json.dumps(rig,separators=(',',':')))
manifest = json.loads((base/'data/manifest.json').read_text())
(target/'definition.json').write_text(json.dumps(dict(materials=manifest['materials'],texture_directory='res://assets/levels/lvl_08',loop_animations=['closed','freeze5'])))
p = table[0] & 0xffffff
joints = struct.unpack_from('<H',war,p+24)[0]
p = struct.unpack_from('<I',war,p+16)[0]
count = struct.unpack_from('<I',war,p)[0]
names = {war[q:q+8].split(b'\0')[0].decode().lower():q for q in struct.unpack_from(f'<{count}I',war,p+4) if q}
clips = {alias:decode(war,names[name],joints) for name,alias in [('freeze4','frozen_shake_start'),('freeze5','frozen_shake'),('freeze6','frozen_break'),('freeze3','frozen_shiver')]}
(ROOT/'assets/models/ralph_frozen_escape_data.json').write_text(json.dumps(clips,separators=(',',':')))
audit_path = base/'data/import_audit.json'
audit = json.loads(audit_path.read_text())
audit['pending_exclusive_classes'] = []
audit['implemented_exclusive_classes'] = [62,72,73,79,82,83,186]
audit['crane_dialogue'] = dict(cine=crane['props']['0x8'],flags=crane['props']['0x10'],text_index=crane['props']['0x18'],voiced_sequences=[])
audit_path.write_text(json.dumps(audit,indent=2)+'\n')
print('Frozen river',len(points),'nodes;',len(data['floes']),'recycled floes; crane cinematic',crane['props']['0x8'])
