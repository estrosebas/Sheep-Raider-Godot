"""Native ACENSURE, Sam fetch clips and authored sheep recovery boxes."""
import json,struct,sys
from pathlib import Path
from extract_shared_items import read_rig,page_image
ROOT=Path(__file__).resolve().parents[1]
def main():
 decomp,folder=map(Path,sys.argv[1:3]);sys.path.insert(0,str(decomp/'tools'))
 import level_editor as editor,war_meshes
 w=next(folder.glob('*.[wW][aA][rR]')).read_bytes();davp=next(folder.glob('*.[dD][aA][vV]'));raw=davp.read_bytes();dav=war_meshes.read_dav(davp)
 t=struct.unpack_from('<%dI'%struct.unpack_from('<I',w,12)[0],w,16);at=next(e&0xffffff for e in t if e>>24==0x82);n=struct.unpack_from('<I',w,at)[0];at+=4;ex={}
 for _ in range(n):
  identity,count=struct.unpack_from('<HH',w,at);ex[identity]=struct.unpack_from('<%dI'%count,w,at+4);at+=4+count*4
 resource=next(e for e in t if e&0xffffff==ex[137][0]);rig=read_rig(w,resource,editor,war_meshes,editor.dav_tables(raw),{'appear':'appear','dappear':'dappear'})
 rig.update(rotation_order='ZXY',rotation_axis_sign=[1,1,-1]);out=ROOT/'assets/effects/censored';(out/'textures').mkdir(parents=True,exist_ok=True);materials={}
 for page in rig['surfaces']:
  if int(page)<0:continue
  record=dav['pages'][int(page)];page_image(raw,record).save(out/'textures'/f'page_{page}.png');materials[page]=record['kind']
 (out/'worn_data.json').write_text(json.dumps(rig,separators=(',',':')))
 (out/'source.json').write_text(json.dumps(dict(materials=materials,directory='res://assets/effects/censored',export_id=137)))
 slug=folder.name.lower().replace('-','_');base=ROOT/'assets/levels'/slug;entities=json.loads((base/'data/entities.json').read_text());sam=next(e for e in entities if e['class_id']==1)
 def boxes(identity):return [dict(min=list(struct.unpack_from('<3h',w,p+4)),max=list(struct.unpack_from('<3h',w,p+10))) for p in ex.get(identity,[])]
 path=base/'data/sam.json';rules=json.loads(path.read_text());rules.update(catchable=boxes(sam['props']['0x8']),no_catch=boxes(sam['props']['0x28']),put_sheep=boxes(sam['props']['0x48']));path.write_text(json.dumps(rules,separators=(',',':')))
 model=sam['model_res'];rp=base/f'models/{model}/worn_data.json';body=json.loads(rp.read_text());additional=read_rig(w,t[model],editor,war_meshes,editor.dav_tables(raw),{n:n for n in ['carry1a','carry1b','carry2a','carry2b','carry3a','walk4','walk5']});body['animations'].update(additional['animations']);rp.write_text(json.dumps(body,separators=(',',':')))
 costume=ROOT/'assets/items/sheep_costume/worn_data.json';data=json.loads(costume.read_text());data['animations'].update(read_rig(w,t[18],editor,war_meshes,editor.dav_tables(raw),{'carry1b':'sam_carried'})['animations']);costume.write_text(json.dumps(data,separators=(',',':')))
 print('Censor clips:',{k:v['duration'] for k,v in rig['animations'].items()},'fetch boxes:',rules['catchable'],rules['no_catch'],rules['put_sheep'])
if __name__=='__main__':main()
