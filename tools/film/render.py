"""Turns the recorded window pictures and key log into a film. Run from build/film."""
import json,sys,os,subprocess,functools,bisect
import numpy as np
from multiprocessing import Pool
from PIL import Image,ImageDraw,ImageFont,ImageFilter
from frame import lights,mask
import audio
name=sys.argv[1]; FPS=60; BR=str(audio.ROOT/'brand')+'/'; OUT=str(audio.ROOT/'media')+'/'
F=json.load(open(name+'.film.json')); L=json.load(open(name+'/log.json')); W,H=F['W'],F['H']; sq=W==H
st=L['states']; ts=[s['t'] for s in st]; pw,ph=L['w'],L['h']; NIGHT=(10,15,30); GREEN=(74,222,128)
font=functools.lru_cache(None)(lambda z:ImageFont.truetype(BR+'courier-prime-latin-400-normal.ttf',z))
ease=lambda x:(lambda x:x*x*x*(x*(6*x-15)+10))(max(0,min(1,x)))
CY=H/2-10 if not sq else 500; TOP=45 if not sq else 40
LINE=next((s['caret'][1]+s['caret'][2]/2 for s in st if s['caret'] and s['chars']>1),290)
def cam(t):
    k=F['cam']; i=max(0,bisect.bisect_right([c['t'] for c in k],t+1e-6)-1); a=k[i]
    b=k[i+1] if i+1<len(k) and not k[i+1].get('cut') else a
    p=ease((t-a['t'])/(b['t']-a['t'])) if b is not a else 0
    S=np.exp(np.log(a['S'])*(1-p)+np.log(b['S'])*p); sx=a['sx']*(1-p)+b['sx']*p
    lo=min(c['S'] for c in k); wide=min(1,(S-lo)/(sorted({c['S'] for c in k})[1]-lo)) if len({c['S'] for c in k})>1 else 0
    x0=sx-(120 if not sq else 22)*S; y0=(TOP*(1-wide)+(CY-LINE*S)*wide) 
    if wide==1 and not (y0<=0): y0=0
    full=sorted({c['S'] for c in k})[1] if len({c['S'] for c in k})>2 else None
    if full and S>full: y0+=(S-full)/(max(c['S'] for c in k)-full)*max(0,H-ph*S-y0)
    return round(float(S),4),round(float(x0),2),round(float(y0),2)
@functools.lru_cache(6)
def load(i):
    im=Image.open(f"{name}/{st[i]['file']}").convert('RGB'); lights(im,im.width/pw); return im
def text_w(d,s,f): return d.textlength(s,font=f)
def wrap(text,z,maxw,d,split=False):
    if split and sum(ch=='.' for ch in text)>1 and d.textlength(text,font=font(z))>maxw: return [p.strip()+'.' for p in text.split('.') if p.strip()]
    lines=['']
    for w in text.split(' '):
        n=(lines[-1]+' '+w).strip()
        if d.textlength(n,font=font(z))>maxw and lines[-1]: lines.append(w)
        else: lines[-1]=n
    return lines
def caption(cv,c,al):
    z=58 if not sq else 46; f=font(z); lay=Image.new('RGBA',(W,H),(0,0,0,0)); d=ImageDraw.Draw(lay)
    if c['accent']:
        rows=[[(c['accent'],GREEN)]+([('  '+c['text'],(255,255,255))] if c['text'] else [])]
    else: rows=[[(x,(255,255,255))] for x in wrap(c['text'],z,W-(260 if not sq else 90),d,True)]
    lh=int(z*1.12); bw=max(sum(text_w(d,s,f) for s,_ in r) for r in rows); bh=lh*len(rows); cy=H-(78 if not sq else 82)
    d.rounded_rectangle((W/2-bw/2-34,cy-bh/2-16,W/2+bw/2+34,cy+bh/2+16),24,fill=NIGHT+(255,))
    for n,r in enumerate(rows):
        x=W/2-sum(text_w(d,s,f) for s,_ in r)/2
        for s,col in r: d.text((x,cy-bh/2+lh*(n+.5)+3),s,font=f,fill=col+(255,),anchor='lm'); x+=text_w(d,s,f)
    if al<1: lay.putalpha(lay.getchannel('A').point(lambda v:int(v*al)))
    cv.paste(lay,(0,0),lay)
def shadow(cv,box,r,al=.55):
    s=Image.new('L',(W//4,H//4),0); ImageDraw.Draw(s).rounded_rectangle([v/4 for v in (box[0],box[1]+14,box[2],box[3]+14)],r/4,fill=int(255*al)); cv.paste((0,0,0),(0,0),s.filter(ImageFilter.GaussianBlur(9)).resize((W,H)))
def endcard(p2):
    cv=Image.new('RGB',(W,H),NIGHT); lw=1180 if not sq else 900
    lg=Image.open('logo.png').convert('RGBA'); lg=lg.resize((lw,int(lg.height*lw/lg.width)),Image.LANCZOS)
    y=int(H/2-lg.height/2-60); cv.paste(lg,((W-lw)//2,y),lg)
    if p2>0:
        c=tuple(int(n+(255-n)*p2) for n in NIGHT); ImageDraw.Draw(cv).text((W/2,y+lg.height+90),"Spill it before it's gone.",font=font(64 if not sq else 50),fill=c,anchor='mm')
    return cv
def key(fr):
    t=fr/FPS+1e-4
    o=next((o for o in F['over'] if o['a']<=t<o['b']),None); kind=o['kind'] if o else None
    if t<F['marks'].get('open',-1): kind='black'
    if kind=='black': return ('black',)
    if kind=='end': return ('end',round(ease((t-o['a']-.55)/.5),2))
    cp=None
    for i,c in enumerate(F['caps']):
        if c['a']<=t<c['b']:
            quick=c['accent'] is not None
            cp=(i,1. if quick else round(min(1,(t-c['a'])/.2,(c['b']-t)/.2),2))
    return ('app',bisect.bisect_right(ts,t)-1,cam(t),cp,kind,round(ease((t-o['a'])/.3),2) if o else 0)
def draw(k):
    """One frame, as raw RGB bytes, from the description key() gave it."""
    if k[0]=='black': return Image.new('RGB',(W,H),(0,0,0) if 'open' in F['marks'] else NIGHT).tobytes()
    if k[0]=='end': return endcard(k[1]).tobytes()
    _,i,camera,cp,kind,p=k; im=load(i)
    cv=window_frame(im,camera)
    if kind and kind.startswith('sheet'): cv=sheet_overlay(cv,kind,camera,p)
    if kind=='file': cv=file_overlay(cv,p)
    if cp: caption(cv,F['caps'][cp[0]],cp[1])
    return cv.tobytes()
def window_frame(im,camera):
    """The part of the recorded window the camera sees, with rounded corners and a shadow when it has edges in view."""
    S,x0,y0=camera; q=im.width/pw
    cv=Image.new('RGB',(W,H),NIGHT); x1,y1=x0+pw*S,y0+ph*S
    a,b,c,d=max(0,round(x0)),max(0,round(y0)),min(W,round(x1)),min(H,round(y1))
    to_source=lambda v,o,m:min(m,max(0,(v-o)/S*q))
    box=(to_source(a,x0,im.width),to_source(b,y0,im.height),to_source(c,x0,im.width),to_source(d,y0,im.height))
    part=im.resize((c-a,d-b),Image.LANCZOS,box=box)
    if x0<=0 and y0<=0 and x1>=W and y1>=H: return part
    shadow(cv,(x0,y0,x1,y1),20)
    rr=round(12*S) if x0>0 or x1<W else 1
    full=mask(round(x1)-round(x0),round(y1)-round(y0),rr)
    m=full.crop((a-round(x0),b-round(y0),c-round(x0),d-round(y0)))
    e=Image.new('RGB',(W,H),(62,70,92))
    cv.paste(e.crop((0,0,c-a+4,d-b+4)),(a-2,b-2),mask(c-a+4,d-b+4,rr+2) if a>0 and c<W else None)
    cv.paste(part,(a,b),m)
    return cv
def sheet_overlay(cv,kind,camera,p):
    """A writing tool's sheet, sliding up over the dimmed window."""
    S=camera[0]
    sh=Image.open(f'{name}/{kind}.png').convert('RGBA'); z=2.9/3
    sh=sh.resize((int(sh.width*z),int(sh.height*z)),Image.LANCZOS)
    cv=Image.blend(cv,Image.new('RGB',(W,H),NIGHT),.28*p)
    X,Y=int(W/2-sh.width/2),int(TOP+ph*S/2-sh.height/2+4-24*(1-p)); r=48
    bx=(X,Y,X+sh.width,Y+sh.height); under=cv.copy(); shadow(cv,bx,r,.4)
    ImageDraw.Draw(cv).rounded_rectangle(bx,r,fill=(246,247,250)); cv.paste(sh,(X,Y),sh)
    return Image.blend(under,cv,p)
def file_overlay(cv,p):
    """The saved page shown as a plain Markdown file."""
    paper,bar,ink=(255,255,255),(238,242,250),(23,38,74)
    under=cv.copy(); cv=Image.blend(cv,Image.new('RGB',(W,H),NIGHT),.82)
    bx=(200,130,1720,850); shadow(cv,bx,28); dr=ImageDraw.Draw(cv)
    dr.rounded_rectangle(bx,28,fill=paper)
    dr.rounded_rectangle((200,130,1720,230),28,fill=bar); dr.rectangle((200,190,1720,230),fill=bar)
    dr.text((250,184),'The last train.md',font=font(52),fill=ink,anchor='lm'); yy=310
    for para in open(f'{name}/page.md').read().split('\n'):
        for ln in (wrap(para,50,1400,dr) if para else ['']):
            dr.text((250,yy),ln,font=font(50),fill=ink,anchor='lm'); yy+=68
    return Image.blend(under,cv,p)
def render():
    """Writes the film, its poster picture and its captions into media/."""
    N=round(F['dur']*FPS); keys=[key(i) for i in range(N)]
    uniq=[k for i,k in enumerate(keys) if i==0 or k!=keys[i-1]]
    print(name,'frames',N,'drawn',len(uniq),'dur',N/FPS)
    warn_if_caret_off_screen()
    y=audio.mix(L['sounds'],N/FPS); y.astype(np.float32).tofile(name+'.f32'); print('mix',audio.measure(y))
    write_video(keys,uniq)
    Image.frombytes('RGB',(W,H),draw(key(round(F['poster']*FPS)))).save(OUT+name+'-poster.jpg',quality=90)
    write_captions()
def warn_if_caret_off_screen():
    for s in st:
        if s['caret'] and s['chars'] and s['t']>0:
            S,x0,_=cam(s['t']+.001); x=x0+s['caret'][0]*S
            if x>W-20: print('caret off screen',s['t'],round(x))
def write_video(keys,uniq):
    """Draws each distinct frame once and feeds ffmpeg, repeating frames where nothing moves."""
    command=['ffmpeg','-y','-v','error',
             '-f','rawvideo','-pix_fmt','rgb24','-s',f'{W}x{H}','-r','60','-i','-',
             '-f','f32le','-ac','2','-ar','48000','-i',name+'.f32',
             '-vf','scale=out_color_matrix=bt709:out_range=tv,format=yuv420p',
             '-c:v','libx264','-preset','medium','-crf','18',
             '-colorspace','bt709','-color_primaries','bt709','-color_trc','bt709',
             '-c:a','aac','-b:a','256k','-t',str(len(keys)/FPS),'-movflags','+faststart',OUT+name+'.mp4']
    p=subprocess.Popen(command,stdin=subprocess.PIPE)
    with Pool(5) as pool:
        frames=pool.imap(draw,uniq,8); current=None
        for i,k in enumerate(keys):
            if i==0 or k!=keys[i-1]: current=next(frames)
            p.stdin.write(current)
    p.stdin.close(); assert p.wait()==0
def timestamp(t):
    return '%02d:%02d:%06.3f'%(t//3600,t//60%60,t%60)
def write_captions():
    with open(OUT+name+'.vtt','w') as v:
        v.write('WEBVTT\n\n')
        for c in F['caps']:
            tx=c['text']
            if c['accent']: tx=f"{c['accent']}, {c['text']}" if c['text'] else c['accent']
            v.write(f"{timestamp(c['a'])} --> {timestamp(c['b'])}\n{tx}\n\n")
        v.write(f"{timestamp(F['marks']['logo'])} --> {timestamp(F['dur'])}\nSpillbook. Spill it before it's gone.\n")
if __name__=='__main__': render()
