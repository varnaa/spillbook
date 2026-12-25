"""Mix the app's own recordings at the logged times, with the volume and rate the app chose."""
import re,subprocess
from pathlib import Path
import numpy as np
ROOT=Path(__file__).resolve().parents[2]
SR=48000; cache={}
def wav(folder,file):
    k=(folder,file)
    if k not in cache:
        b=subprocess.run(['ffmpeg','-v','error','-i',ROOT/'Sounds'/folder/file,'-f','f32le','-ac','2','-ar',str(SR),'-'],capture_output=True).stdout
        cache[k]=np.frombuffer(b,np.float32).reshape(-1,2)
    return cache[k]
def onset(x):
    """Sample index of the main hit: the steepest rise of the smoothed level."""
    e=np.convolve(np.pad(np.abs(x).max(1),(240,0)),np.ones(24)/24,'same'); return max(0,int(np.argmax(e[120:]-e[:-120]))+60-240)
def mix(log,dur,lufs=-18.0):
    n=int(round(dur*SR)); out=np.zeros((n+SR,2)); live=[]
    for s in sorted(log,key=lambda s:s['t']):
        x=wav(s['folder'],s['file']); on=onset(x)
        idx=np.arange(0,len(x)-1,s['rate']); i=idx.astype(int); f=(idx-i)[:,None]; y=(x[i]*(1-f)+x[i+1]*f)*s['volume']
        a=max(0,int(round(s['t']*SR))-int(on/s['rate'])+48)   # attack lands on the frame the letter appears
        env=np.ones(len(y))
        if s['phase']=='down':
            for L in live:                                     # earlier tails drop to 35% in 35 ms
                p=a-L[0]
                if 0<p<len(L[2]):
                    r=min(int(.035*SR),len(L[2])-p); L[2][p:p+r]*=np.linspace(1,.35,r); L[2][p+r:]*=.35
        live=[L for L in live if a-L[0]<len(L[2])]; L=[a,y,env]; live.append(L); s['_']=L
    for s in log:
        a,y,e=s.pop('_'); m=min(len(y),len(out)-a); out[a:a+m]+=(y*e[:,None])[:m]
    out=out[:n]; out[-int(.05*SR):]*=np.linspace(1,0,int(.05*SR))[:,None]
    raw=out
    g=4.0
    for _ in range(8):
        y=limit(raw*g,10**(-3/20)); l=measure(y)[0]
        if abs(l-lufs)<.15: break
        g*=10**((lufs-l)/20)
    return y
def limit(x,c):
    a=np.abs(x).max(1); need=np.minimum(1,c/np.maximum(a,1e-9)); w=int(.002*SR)
    k=np.lib.stride_tricks.sliding_window_view(np.pad(need,(w,w),constant_values=1),2*w+1).min(1)
    k=np.convolve(np.pad(k,(w,w),mode='edge'),np.ones(2*w+1)/(2*w+1),'valid')
    return x*k[:,None]
def measure(y):
    r=subprocess.run(['ffmpeg','-hide_banner','-f','f32le','-ac','2','-ar',str(SR),'-i','-','-af','ebur128=peak=true','-f','null','-'],input=y.astype(np.float32).tobytes(),capture_output=True).stderr.decode()
    r=r[r.rindex('Summary'):]; return float(re.search(r'I:\s*(-?[\d.]+)',r)[1]),float(re.search(r'Peak:\s*(-?[\d.]+)',r)[1])
