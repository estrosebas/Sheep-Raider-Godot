"""Recover native Wolf DEFUSE_MINE animations MINE and MINE2."""
import json
import struct
import sys
from pathlib import Path
from extract_run_assets import decode

war = next(Path(sys.argv[1]).glob('*.[wW][aA][rR]')).read_bytes()
count = struct.unpack_from('<I', war, 12)[0]
table = struct.unpack_from(f'<{count}I', war, 16)
model = table[0] & 0xffffff
pointer = struct.unpack_from('<I', war, model+16)[0]
joints = struct.unpack_from('<H', war, model+24)[0]
count = struct.unpack_from('<I', war, pointer)[0]
names = {}
for offset in struct.unpack_from(f'<{count}I', war, pointer+4):
    if offset:
        names[war[offset:offset+8].split(b'\0')[0].decode().lower()] = offset
clips = {alias: decode(war, names[source], joints)
         for source, alias in [('mine', 'mine_idle'), ('mine2', 'mine_action')]}
target = Path(__file__).resolve().parents[1]/'assets/models/ralph_mine_data.json'
target.write_text(json.dumps(clips, separators=(',', ':')), encoding='utf-8')
