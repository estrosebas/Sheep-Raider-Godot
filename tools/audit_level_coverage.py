"""Read-only native WAR versus current resources and instantiated Godot scenes.
Run audit_level_runtime.gd first. Writes validation/level_coverage_audit.json.
An absent animation resource does not prove its native state is reachable.
"""
import argparse
from collections import Counter
import json
from pathlib import Path
import re
import struct

ROOT = Path(__file__).resolve().parents[1]
def read(path,default=None):
    return json.loads(path.read_text(encoding='utf-8-sig')) if path.exists() else default
def native_model(war,entry):
    if entry>>24 != 0x44: return []
    at = struct.unpack_from('<I',war,(entry&0xffffff)+16)[0]
    n = struct.unpack_from('<I',war,at)[0]
    return sorted({war[p:p+8].split(b'\0')[0].decode().lower()
                   for p in struct.unpack_from('<%dI'%n,war,at+4) if p})
def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--levels',required=True,type=Path)
    parser.add_argument('--decomp',required=True,type=Path)
    args = parser.parse_args()
    schema = {int(x['id']):x['name'] for x in read(args.decomp/'work/scenaric_classes.json',[])}
    runtime = read(ROOT/'validation/level_runtime_inventory.json',{})
    # These are the shared player's imported clips. Per-level model0 rigs are
    # not the player AnimationPlayer, even when they contain the same skeleton.
    shared = {}
    used_json = set(re.findall(r'res://(assets/models/[^"\n]+\.json)',(ROOT/'scripts/player/ralph_controller.gd').read_text()))
    used_json.add('assets/models/ralph_anims.json')
    for file in sorted(used_json):
        content = read(ROOT/file,{})
        for alias,clip in content.get('animations',content).items():
            if isinstance(clip,dict) and ('original_name' in clip or 'orig_name' in clip):
                shared.setdefault(clip.get('original_name',clip.get('orig_name')),[]).append({'alias':alias,'file':file})
    report = {'scope':'WAR Lvl-00 through Lvl-08; local resources and scene startup. No full playthrough.',
              'shared_player_imports':shared,'levels':{}}
    for index in range(9):
        slug = f'lvl_{index:02d}'; folder = args.levels/f'Lvl-{index:02d}'
        war = next(folder.glob('*.[wW][aA][rR]')).read_bytes()
        table = struct.unpack_from('<%dI'%struct.unpack_from('<I',war,12)[0],war,16)
        source = []
        for resource,entry in enumerate(table):
            if entry>>24==5:
                at = entry&0xffffff
                model = struct.unpack_from('<H',war,at)[0]
                kind = struct.unpack_from('<H',war,at+10)[0]
                source.append({'res':resource,'class_id':kind,'class_name':schema.get(kind,str(kind)),'model_res':model})
        base = ROOT/'assets/levels'/slug
        local = read(base/'data/entities.json',[])
        manifest = read(base/'data/manifest.json',{})
        rows = runtime.get(slug,[])
        cinematic_resources = {}
        for sequence in (base/'cinematics').glob('sequence_*.json'):
            for key,actor in read(sequence,{}).get('actors',{}).items():
                resource = int(actor.get('resource',key.split(':')[-1]))
                if actor.get('directory'): cinematic_resources.setdefault(resource,set()).add(actor['directory'])
        entities = []
        for entity in source:
            name = f"{entity['class_name']}_{entity['res']}"
            matches = [r for r in rows if r['path'].split('/')[-1]==name]
            if entity['class_id']==0: matches = [r for r in rows if r['path']=='Player']
            entities.append(dict(entity,runtime_nodes=matches))
        models = []
        for model in sorted({e['model_res'] for e in source}):
            if model>=len(table) or table[model]>>24 not in [0x43,0x44]: continue
            names = native_model(war,table[model])
            definition = manifest.get('models',{}).get(str(model),{})
            path = definition.get('directory',f'res://assets/levels/{slug}/models/{model}')
            rig = read(ROOT/path.removeprefix('res://')/'worn_data.json',{})
            imported = {v.get('original_name',k) for k,v in rig.get('animations',{}).items()}
            # Early maps reuse shared rigs instead of model/N. Follow actual
            # scene resources before counting a clip as absent.
            candidates = set()
            for entity in entities:
                if entity['model_res']!=model: continue
                candidates.update(cinematic_resources.get(int(entity['res']),set()))
                for match in entity['runtime_nodes']:
                    prefix = match['path']
                    candidates.update(r['resource'] for r in rows if r.get('resource') and
                                      (r['path']==prefix or r['path'].startswith(prefix+'/')))
            if index==0:
                common = {1:'assets/levels/lvl_00/puzzle/1',2:'assets/items/sheep',
                          4:'assets/items/mailbox',5:'assets/items/rocket',6:'assets/levels/lvl_00/puzzle/6',
                          7:'assets/levels/lvl_00/puzzle/7',8:'assets/cinematics/tutorial_intro/daffy',
                          16:'assets/cinematics/tutorial_intro/bipbip',19:'assets/cinematics/tutorial_intro/anvil',
                          40:'assets/levels/lvl_00/polish/40'}
                if model in common: candidates.add('res://'+common[model])
            for candidate in candidates:
                alternate = read(ROOT/candidate.removeprefix('res://')/'worn_data.json',{})
                imported.update(v.get('original_name',k) for k,v in alternate.get('animations',{}).items())
            if any(e['model_res']==model and e['class_id']==0 for e in source): imported.update(shared)
            models.append({'model':model,'classes':sorted({e['class_name'] for e in source if e['model_res']==model}),
                           'runtime_resources':sorted(candidates),
                           'resource':path,'native':names,'imported':sorted(imported),
                           'missing_resource_clips':sorted(set(names)-imported)})
        ralph = next(e['model_res'] for e in source if e['class_id']==0)
        player_names = native_model(war,table[ralph])
        changes = []
        local_by_id = {int(e['res']):e for e in local}
        for source_entity in source:
            other = local_by_id.get(source_entity['res'])
            if not other or int(other['class_id'])!=source_entity['class_id']:
                changes.append({'res':source_entity['res'],'source_class':source_entity['class_name'],
                                'local_class':other['class_name'] if other else None})
        report['levels'][slug] = {
            'native_entity_count':len(source),'local_entity_count':len(local),
            'native_classes':dict(sorted(Counter(e['class_name'] for e in source).items())),
            'entity_differences':changes,'entities':entities,'models':models,
            'shared_player_native_count':len(player_names),
            'shared_player_missing_clips':sorted(set(player_names)-set(shared)),
            'runtime_controller_scripts':sorted({r['script'] for r in rows if r['script']}),
        }
        gaps = sum(len(m['missing_resource_clips']) for m in models)
        print(f'{slug}: {len(source)} native / {len(local)} local entities; {len(changes)} source differences; '
              f'{gaps} missing clips in per-level rigs; {len(set(player_names)-set(shared))} missing shared Ralph clips')
    (ROOT/'validation/level_coverage_audit.json').write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
if __name__=='__main__': main()
