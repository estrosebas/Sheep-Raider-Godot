"""Record actual game actions into portrait shots, with native synchronous audio."""
import argparse, subprocess, re
from pathlib import Path
HERE=Path(__file__).resolve().parent; ROOT=HERE.parent.parent
SHOTS={'frozen':3,'bomb':9.5,'thaw':8,'detector':5,'ice':5,'outro':3.5}
def run(cmd,**kwargs):return subprocess.run([str(x) for x in cmd],check=True,**kwargs)
def main():
 p=argparse.ArgumentParser();p.add_argument('--godot',required=True);p.add_argument('--still',action='store_true');p.add_argument('--only');p.add_argument('--reuse',action='store_true');args=p.parse_args()
 for shot,duration in SHOTS.items():
  if args.only and shot!=args.only:continue
  output=HERE/'assets'/(shot+'.mp4')
  if args.reuse and output.exists():continue
  movie=HERE/'raw'/(shot+'-audio.avi')
  command=[args.godot,'--path',ROOT,'--rendering-method','gl_compatibility','--fixed-fps','30']
  if not args.still:command+=['--write-movie',movie]
  command+=['--script','tools/capture_ice_update.gd','--','--shot='+shot]
  if args.still:command+=['--still']
  result=run(command,cwd=ROOT,capture_output=True,text=True,encoding='utf-8',errors='replace')
  text=result.stdout+result.stderr;(HERE/'raw'/(shot+'.log')).write_text(text,encoding='utf-8')
  if 'SCRIPT ERROR' in text or '\nERROR:' in text:raise RuntimeError('Capture errors: '+shot)
  if args.still:print('Still:',shot,flush=True);continue
  if shot=='bomb' and 'MINE_SAFE=true' not in text:raise RuntimeError('Defuse did not finish')
  if shot=='thaw' and 'LUCAS_THAWED=true' not in text:raise RuntimeError('Thaw did not finish')
  if shot=='ice' and 'ICE_BUTTON=true' not in text:raise RuntimeError('Cube did not press button')
  match=re.search(r'ICE_CAPTURE_START '+shot+r' frame=(\d+)',text);assert match
  frames=HERE/'raw'/shot;count=round(duration*30);assert len(list(frames.glob('frame_*.png')))==count
  run(['ffmpeg','-y','-hide_banner','-loglevel','error','-framerate','30','-i',frames/'frame_%04d.png','-i',movie,'-filter_complex',f'[1:a]atrim=start={(int(match[1])+1)/30}:duration={duration},asetpts=PTS-STARTPTS[a]','-map','0:v','-map','[a]','-frames:v',count,'-c:v','libx264','-preset','fast','-crf','17','-pix_fmt','yuv420p','-c:a','aac','-b:a','192k','-movflags','+faststart',output])
  for frame in frames.glob('frame_*.png'):frame.unlink()
  movie.unlink();print('Captured:',shot,flush=True)
if __name__=='__main__':main()
