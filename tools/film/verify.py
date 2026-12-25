"""Compare each logged key-down time with the first rise in the finished film's audio, and the level of slow and fast typing."""
import json,subprocess
import numpy as np
from audio import ROOT,SR,measure
for n in ('demo','demo-square','walkthrough'):
    p=ROOT/'media'/f'{n}.mp4'
    y=np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',p,'-f','f32le','-ac','2','-ar',str(SR),'-'],capture_output=True).stdout,np.float32).reshape(-1,2)
    d=json.loads(subprocess.run(['ffprobe','-v','error','-show_entries','stream=codec_name,pix_fmt,width,height,r_frame_rate,duration','-of','json',p],capture_output=True).stdout)['streams']
    print(n,[{k:v for k,v in s.items()} for s in d],'LUFS,peak',measure(y))
    L=json.load(open(n+'/log.json')); a=np.abs(y).max(1); err=[]
    ev=[s for s in L['sounds'] if s['phase']=='down']; st=L['states']
    e=np.convolve(a,np.ones(24)/24,'same')
    for s in ev:
        i=int(s['t']*SR); lo=max(0,i-1920); w=e[lo:i+2400]; pre=np.median(e[max(0,lo-480):lo+480]); pk=e[i-240:i+960].max()
        # strongest rise near the key
        r=w[240:]/(w[:-240]+.02*w.max()+1e-6); g=np.diff(np.pad(w,(120,0)),n=1) if 0 else w[120:]-w[:-120]; j=int(np.argmax(g))+60
        err.append((lo+j-i)/SR*1000)
    err=np.array(err); print(' keys',len(ev),'median offset ms',round(float(np.median(err)),1),'within 16.7ms',int((np.abs(err)<=16.7).sum()),'worst',[ (round(ev[i]['t'],2),ev[i]['folder'],ev[i]['key'],round(float(err[i]),1)) for i in np.argsort(-abs(err))[:8]])
    # letter frame check
    ks=[round(s['t'],4) for s in st]; print(' key times with a picture state at the same time',sum(round(s['t'],4) in ks for s in ev))
    rms=lambda A,B:20*np.log10(np.sqrt((y[int(A*SR):int(B*SR)]**2).mean()))
    v=lambda A,B:np.mean([s['volume'] for s in ev if A<=s['t']<B])
    if n=='demo':
        cut=json.load(open(n+'.film.json'))['marks']['cut']; fast=(cut-3.5,cut-1)
        heard=lambda A,B:20*np.log10(np.median([a[int(s['t']*SR)-240:int(s['t']*SR)+1500].max() for s in ev if A<=s['t']<B]))
        chosen=20*np.log10(v(*fast)/v(.5,3)); drop=heard(*fast)-heard(.5,3)
        print(' fast typing against slow, dB: app',round(chosen,1),'film',round(drop,1))
        assert abs(drop-chosen)<2.5,'the film does not soften the way the app does'
