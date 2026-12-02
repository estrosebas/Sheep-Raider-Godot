"""Connect the level08 ice block and classify the native entry movie."""
import json
import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def extract(folder):
    folder = Path(folder)
    base = ROOT / 'assets/levels/lvl_08/data'
    raw = next(folder.glob('*.[wW][aA][rR]')).read_bytes()
    count = struct.unpack_from('<I', raw, 12)[0]
    table = struct.unpack_from(f'<{count}I', raw, 16)
    pointer = next(value & 0xffffff for value in table if value >> 24 == 0x82)
    count = struct.unpack_from('<I', raw, pointer)[0]
    pointer += 4
    exports = {}
    for _ in range(count):
        identity, length = struct.unpack_from('<HH', raw, pointer)
        exports[identity] = struct.unpack_from(f'<{length}I', raw, pointer + 4)
        pointer += 4 + length * 4

    def read(name):
        return json.loads((base / name).read_text(encoding='utf-8'))

    def save(name, value):
        (base / name).write_text(json.dumps(value, indent=2) + '\n', encoding='utf-8')

    manifest = read('manifest.json')
    solids = {record['res']: record['boxes'] for record in read('solid_boxes.json')}
    records = []
    for entity in read('entities.json'):
        if entity['class_id'] != 79:
            continue
        zones = []
        for pointer in exports.get(entity['props']['0x0'], []):
            flags, *corners = struct.unpack_from('<I6h', raw, pointer)
            zones.append(dict(flags=flags, min=corners[:3], max=corners[3:]))
        records.append(dict(entity,
                            directory=manifest['models'][str(entity['model_res'])]['directory'],
                            boxes=solids[entity['res']], zones=zones))
    save('snow.json', dict(records=records, print_zones=[], sprites={}))
    audit = read('import_audit.json')
    # CIN3's activation box contains the authored spawn.
    audit['intro_cine_id'] = 3
    audit['pending_exclusive_classes'] = [62, 72, 73, 82, 83, 186]
    save('import_audit.json', audit)


if __name__ == '__main__':
    extract(sys.argv[1])
