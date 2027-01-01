"""writes the sheets and ghost_girl_two_legs_sheets.gd into the working copy"""
from where import ROOT,MODELS
import json,pickle,shutil,glob,os,sys
R=ROOT+'/';C=json.load(open('clips.json'));W=62
r=lambda *v:[round(float(x),3) for x in v];xy=lambda p:r(p[0]*W,-p[1]*W);out={}
for k,c in C.items():
    d=pickle.load(open(f'cells/{k}.pkl','rb'));P=[q[1] for q in d['cells']]
    out[k]=dict(sheet=c['sheet'],start=c['start'],count=c['count'],length=round(d['length'],4),loop=c['loop'],time=r(*d['time']),hands=sum((xy([(a+b)/2 for a,b in zip(*p['hands'])]) for p in P),[]),grip=sum((xy(p['grip'][0])+r(-p['grip'][1],p['grip'][2]) for p in P),[]),head=sum((xy(p['head'])+r(p['head_lean']) for p in P),[]),back=sum((xy(p['back'])+r(p['back_lean']) for p in P),[]))
    assert len(P)==c['count']
f=R+'player/ghost_girl_two_legs_sheets.gd';s=open(f).read();i=s.index('const CLIPS := ')+15
s=s[:i]+json.dumps(out).replace('}, "','},\n"')+'\n';s=s.replace('## Written by tools/character/full_model/sheets.py; do not edit by hand.','## Written by tools/character/two_legs_model/pack.py; do not edit by hand.');open(f,'w',newline='\n').write(s)
n=glob.glob('out/*.png');old={os.path.basename(x) for x in glob.glob(R+'art/player/girl/two_legs/*_*.png')};new={os.path.basename(x) for x in n};print('missing',old-new,'extra',new-old)
for x in n: shutil.copy2(x,R+'art/player/girl/two_legs/')
