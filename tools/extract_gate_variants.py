"""FallingGate::PostLoadInit swaps to AGRILL01..05 before obtaining its solid box."""
import json,struct,sys
from pathlib import Path
from extract_shared_items import read_rig
ROOT=Path(__file__).resolve().parents[1]
def main():
 decomp,folder=map(Path,sys.argv[1:3]);sys.path.insert(0,str(decomp/'tools'))
 import level_editor as editor,war_meshes
 w=next(folder.glob('*.[wW][aA][rR]')).read_bytes();raw=next(folder.glob('*.[dD][aA][vV]')).read_bytes();t=struct.unpack_from('<%dI'%struct.unpack_from('<I',w,12)[0],w,16)
 at=next(e&0xffffff for e in t if e>>24==0x82);n=struct.unpack_from('<I',w,at)[0];at+=4;ex={}
 for _ in range(n):
  identity,count=struct.unpack_from('<HH',w,at);ex[identity]=struct.unpack_from('<%dI'%count,w,at+4);at+=4+count*4
 base=ROOT/'assets/levels'/folder.name.lower().replace('-','_');path=base/'data/switches.json';switches=json.loads(path.read_text(encoding='utf-8'));manifest=json.loads((base/'data/manifest.json').read_text(encoding='utf-8'));exports=[147,150,148,161,198]
 definitions=[]
 for gate in switches['gates']:
  variant=max(1,min(5,int(gate['props']['0x10'])%10));ptr=ex[exports[variant-1]][0];res=next(e for e in t if e&0xffffff==ptr)
  out=base/'gates'/str(variant);out.mkdir(parents=True,exist_ok=True)
  rig=read_rig(w,res,editor,war_meshes,editor.dav_tables(raw),{n:n for n in ['closed','open','mv_close','mv_open']});(out/'worn_data.json').write_text(json.dumps(rig,separators=(',',':')))
  boxptr=struct.unpack_from('<I',w,ptr+12)[0];boxes=[]
  if boxptr:
   for i in range(struct.unpack_from('<I',w,boxptr)[0]):
    p=boxptr+4+i*16;boxes.append(dict(flags=struct.unpack_from('<I',w,p)[0],min=list(struct.unpack_from('<3h',w,p+4)),max=list(struct.unpack_from('<3h',w,p+10))))
  gate.update(directory='res://'+out.relative_to(ROOT).as_posix(),boxes=boxes,original_gate_variant=variant)
  if not any(entry['directory']==gate['directory'] for entry in definitions):
   definitions.append(dict(directory=gate['directory'],materials=manifest['materials'],texture_directory='res://'+base.relative_to(ROOT).as_posix()))
  print('Gate',gate['res'],'AGRILL%02d'%variant,boxes)
 path.write_text(json.dumps(switches,indent=2)+'\n',encoding='utf-8');(base/'data/gate_variants.json').write_text(json.dumps(definitions,separators=(',',':')))
if __name__=='__main__':main()
