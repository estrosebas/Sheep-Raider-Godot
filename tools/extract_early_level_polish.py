"""Native Bird, Cactus, FallingRock, Watch and ambient audio for levels00/01.
Usage: python tools/extract_early_level_polish.py DECOMP LEVELS
"""
from collections import Counter
import copy,json,math,struct,sys
from pathlib import Path
from extract_shared_items import read_rig,page_image
from extract_inventory_ui import read_lists
from extract_run_assets import decode
ROOT=Path(__file__).resolve().parents[1]
def save(path,data):
    path.parent.mkdir(parents=True,exist_ok=True)
    path.write_text(json.dumps(data,ensure_ascii=False,separators=(',',':')),encoding='utf8')
def main():
    decomp,levels=map(Path,sys.argv[1:3]);sys.path.insert(0,str(decomp/'tools'))
    import level_editor as editor,war_meshes
    for index in [0,1]:
        slug=f'lvl_{index:02}';base=ROOT/'assets/levels'/slug;folder=levels/f'Lvl-{index:02}'
        w=next(folder.glob('*.[wW][aA][rR]')).read_bytes();davpath=next(folder.glob('*.[dD][aA][vV]'))
        raw=davpath.read_bytes();dav=war_meshes.read_dav(davpath);dt=editor.dav_tables(raw)
        table=struct.unpack_from('<%dI'%struct.unpack_from('<I',w,12)[0],w,16)
        p=next(v&0xffffff for v in table if v>>24==0x82);count=struct.unpack_from('<I',w,p)[0];p+=4;exports={}
        for _ in range(count):
            identity,n=struct.unpack_from('<HH',w,p);exports[identity]=struct.unpack_from('<%dI'%n,w,p+4);p+=4+n*4
        entities=json.loads((base/'data/entities.json').read_text(encoding='utf8'))
        def boxes(identity):
            return [dict(flags=struct.unpack_from('<I',w,q)[0],min=list(struct.unpack_from('<3h',w,q+4)),max=list(struct.unpack_from('<3h',w,q+10))) for q in exports.get(identity,[])]
        def camera(identity):
            if not identity:return None
            focal,*v=struct.unpack_from('<H6h',w,exports[identity][0]);return dict(focal=focal,rotation=v[:3],eye=v[3:])
        definitions=[];built={};sound_ids={63,68}
        def rig(model):
            if model in built:return built[model]
            at=table[model]&0xffffff;p=struct.unpack_from('<I',w,at+16)[0];n=struct.unpack_from('<I',w,p)[0]
            names={w[q:q+8].split(b'\0')[0].decode().lower() for q in struct.unpack_from('<%dI'%n,w,p+4) if q}
            data=read_rig(w,table[model],editor,war_meshes,dt,{name:name for name in names})
            data.update(rotation_order='ZXY',rotation_axis_sign=[1,1,-1])
            directory=base/'polish'/str(model);definition=dict(directory='res://'+directory.relative_to(ROOT).as_posix(),materials={},loop_animations=['fly','speed','slow','on','stand1'])
            save(directory/'worn_data.json',data)
            (directory/'textures').mkdir(exist_ok=True)
            for page in data['surfaces']:
                if int(page)<0:continue
                entry=dav['pages'][int(page)];page_image(raw,entry).save(directory/'textures'/f'page_{page}.png');definition['materials'][page]=entry['kind']
            for clip in data['animations'].values():sound_ids.update(cue['sound_id'] for cue in clip['sound_cues'])
            save(directory/'definition.json',definition);definitions.append(definition);built[model]=definition['directory'];return built[model]
        result=dict(birds=[],cacti=[],rocks=[],ambient=[],models=definitions)
        for e in entities:
            kind=e['class_name'];props=e['props'];record=copy.deepcopy(e)
            if kind=='Bird':record.update(directory=rig(e['model_res']),zones=boxes(props['0x0']));result['birds'].append(record)
            elif index==0 and kind=='Cactus':record['directory']=rig(e['model_res']);result['cacti'].append(record)
            elif index==0 and kind=='FallingRock':record.update(directory=rig(e['model_res']),activation=boxes(props['0x0']),camera=camera(props['0x4']));result['rocks'].append(record)
            elif index==0 and kind=='Watch':result['watch']=dict(record,directory=rig(e['model_res']))
            elif kind=='AmbientSoundManager':
                record.update(flags=props['0x0'],max_distance=props['0x4']*.01,delay_max=props['0x8']*.001,delay_min=props['0xc']*.001,
                              sound_id=props['0x14'],volume=props['0x1c'],boxes=boxes(props['0x10']),full_volume=boxes(props['0x18']))
                result['ambient'].append(record);sound_ids.add(props['0x14'])
        # Remove only the replaced models from the tutorial's baked object mesh.
        if index==0:
            at=table[0]&0xffffff;pointer=struct.unpack_from('<I',w,at+16)[0]
            joints=struct.unpack_from('<H',w,at+24)[0];n=struct.unpack_from('<I',w,pointer)[0]
            poses=struct.unpack_from('<%dI'%n,w,pointer+4)
            flight=next(q for q in poses if q and w[q:q+8].split(b'\0')[0].lower()==b'seesaw')
            save(ROOT/'assets/models/ralph_trajectory_data.json',{'trajectory_flight':decode(w,flight,joints)})
            static=copy.deepcopy(json.loads((base/'data/puzzle_static_data.json').read_text()))
            def key(vs,uvs):return tuple(round(c,4) for v in vs for c in v)+tuple(round(c,5) for uv in uvs for c in uv)
            removed=0
            for e in [v for v in entities if v['class_name'] in ['Cactus','Bird','Butterfly']]:
                geometry=editor.geometry(w,dt,table[e['model_res']]&0xffffff,True)
                yaw=math.radians(e.get('rot_deg',[0,0,0])[1]);c,s=math.cos(yaw),math.sin(yaw)
                for page,values in geometry['groups'].items():
                    vertices=[];uvs=[]
                    for j in range(0,len(values),8):
                        x,y,z=values[j]*.01,-values[j+1]*.01,values[j+2]*.01
                        vertices.append([x*c+z*s+e['pos'][0],y+e['pos'][1],-x*s+z*c+e['pos'][2]]);uvs.append(values[j+3:j+5])
                    wanted=Counter(key(vertices[j:j+3],uvs[j:j+3]) for j in range(0,len(vertices),3))
                    group=static[str(page)];keep={k:[] for k in ['verts','uvs','cols']}
                    for j in range(0,len(group['verts']),3):
                        triangle=key(group['verts'][j:j+3],group['uvs'][j:j+3])
                        if wanted[triangle]:wanted[triangle]-=1;removed+=3
                        else:
                            for name in keep:keep[name].extend(group[name][j:j+3])
                    group.update(keep)
                    if e['class_name']=='Cactus':assert not any(wanted.values()),('Cactus geometry split',e['res'])
            save(base/'data/polish_static_data.json',static);result['removed_static_vertices']=removed
            groups,bitmap_groups=read_lists(raw);out=ROOT/'assets/ui/race_watch';out.mkdir(parents=True,exist_ok=True)
            first=groups[130][0];groups[130]=next(group for group in bitmap_groups if first in group)[:10]
            for identity,name in [(55,'frame'),(130,'digit')]:
                for j,bitmap in enumerate(groups[identity]):
                    x,ww,y,hh,page=dav['rects'][bitmap];page_image(raw,dav['pages'][page]).crop((x,y,x+ww,y+hh)).save(out/(f'{name}_{j}.png'))
            result['watch']['digits']=len(groups[130])
        snd=next(folder.glob('*.[sS][nN][dD]')).read_bytes();p=12;sounds={}
        for _ in range(struct.unpack_from('<I',snd,8)[0]):
            identity,size,flags=struct.unpack_from('<III',snd,p)
            if identity in sound_ids:
                target=base/'polish/audio'/f'{identity}.wav';target.parent.mkdir(parents=True,exist_ok=True);target.write_bytes(snd[p+12:p+12+size]);sounds[str(identity)]='res://'+target.relative_to(ROOT).as_posix()
            p+=12+size
        result['sounds']=sounds;save(base/'data/early_polish.json',result)
        print(slug,'birds',len(result['birds']),'cacti',len(result['cacti']),'rocks',len(result['rocks']),'ambient',len(result['ambient']))
if __name__=='__main__':main()
