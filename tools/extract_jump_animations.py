"""Recover ordinary JUMP0/1/2/3 and landings: pass PATH_TO_LVL_01."""
import json
from pathlib import Path
import struct
import sys
from extract_run_assets import decode
ROOT = Path(__file__).resolve().parents[1]
ALIASES = {'jump0':'jump_start','jump1':'jump','jump2':'jump_apex',
           'jump3':'double_jump','recept1':'land_move','recept2':'land'}
def main():
    folder = Path(sys.argv[1])
    war = next(folder.glob('*.[wW][aA][rR]')).read_bytes()
    table = struct.unpack_from('<%dI'%struct.unpack_from('<I',war,12)[0],war,16)
    at = table[0]&0xffffff
    p = struct.unpack_from('<I',war,at+16)[0]
    joints = struct.unpack_from('<H',war,at+24)[0]
    pointers = struct.unpack_from('<%dI'%struct.unpack_from('<I',war,p)[0],war,p+4)
    names = {war[q:q+8].split(b'\0')[0].decode().lower():q for q in pointers if q}
    animations = {alias:decode(war,names[name],joints) for name,alias in ALIASES.items()}
    sounds = {}
    wanted = {int(cue['sound_id']) for a in animations.values() for cue in a['sound_cues']}
    snd = next(folder.glob('*.[sS][nN][dD]')).read_bytes()
    at = 12
    for _ in range(struct.unpack_from('<I',snd,8)[0]):
        identity,size,flags = struct.unpack_from('<III',snd,at)
        if identity in wanted:
            path = ROOT/f'assets/audio/sfx/original_{identity:04x}.wav'
            path.write_bytes(snd[at+12:at+12+size])
            sounds[str(identity)] = {'path':'res://'+path.relative_to(ROOT).as_posix(),'loop':bool(flags&1)}
        at += 12+size
    assert wanted <= {int(k) for k in sounds}, 'Missing jump sound'
    (ROOT/'assets/models/ralph_jump_data.json').write_text(json.dumps(dict(animations=animations,sounds=sounds),separators=(',',':'))+'\n')
    print({k:v['original_name'] for k,v in animations.items()})
if __name__=='__main__': main()
