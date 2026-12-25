"""Builds the timed key script for each film."""
import json,random
Q=lambda t: round(round(t*60)/60,6)
class S:
    def __init__(s,seed): s.o=[]; s.t=0.; s.r=random.Random(seed); s.caps=[]; s.cam=[]; s.over=[]; s.marks={}
    def op(s,name,/,**k): s.o.append(dict(op=name,t=Q(s.t),**k))
    def key(s,c,gap):
        s.op('key',s=c); u=s.t+min(.085,gap*.62)*s.r.uniform(.85,1.1); s.o.append(dict(op='up',t=u,s=c)); s.t+=gap
    def type(s,text,g,settle=True):
        """Uneven gaps: quicker inside words, a breath between words, a pause after punctuation."""
        for i,c in enumerate(text):
            k=s.r.uniform(.74,1.24)
            if i and text[i-1]==' ': k*=1.22
            elif c==' ': k*=.92
            else: k*=.93
            if c in ',.': k=max(k,1)+(.32/g if settle and i<len(text)-1 else 0)
            s.key(c,g*k)
    def wait(s,d): s.t+=d
    def cap(s,text,dur=None,t=None,accent=None):
        t=s.t if t is None else t
        if s.caps and s.caps[-1]['b'] is None: s.caps[-1]['b']=t
        s.caps.append(dict(a=t,b=None if dur is None else t+dur,text=text,accent=accent))
    def view(s,**k): s.cam.append(dict(t=s.t,**k))
    def save(s,name,**k):
        s.o.sort(key=lambda o:o['t']); json.dump(s.o,open(name+'.ops.json','w'))
        json.dump(dict(dur=Q(s.t),caps=s.caps,cam=s.cam,over=s.over,marks=s.marks,**k),open(name+'.film.json','w'),indent=1) 
    def tap(s,c,up):
        """A key that changes the app without typing text: released after `up` seconds."""
        s.op('soundkey',s=c); s.o.append(dict(op='up',t=s.t+up,s=c))
    def overlay(s,kind,dur):
        s.over.append(dict(kind=kind,a=Q(s.t),b=Q(s.t+dur)))
    def end_card(s,hold):
        s.over.append(dict(kind='end',a=Q(s.t),b=99)); s.marks['logo']=s.t
        s.tap('\n',.1); s.wait(hold)

THEMES=['Green Terminal','Amber Terminal','Moonlight','Ivory Paper','Vintage Ribbon','Blue Carbon','Rose Letter','Midnight Press']

# The short film, landscape and square.

def demo(name,W,H,w,h,big,full,rev,left,rl):
    s=S(11); fl=39 if W==H else left
    demo_opening(s,w,h,big,left)
    demo_speeding_up(s,big,full,left,fl)
    s.wait(.7); s.view(S=rev,sx=rl); s.wait(.7)
    demo_every_keyboard(s,full,rev,fl,rl)
    s.overlay('black',.55); s.wait(.55)
    s.end_card(3.1)
    s.save(name,W=W,H=H,poster=s.marks['logo']-1.2)

def demo_opening(s,w,h,big,left):
    s.op('scale',v=4.0 if w>800 else 3.2); s.op('win',w=float(w),h=float(h)); s.op('size',v=34)
    s.op('theme',s='Green Terminal'); s.op('pack',s='Typewriter')
    s.op('new',s=' '); s.op('focus',s='body'); s.op('header',on=False); s.op('auto',on=True)
    s.t=.6; s.marks['open']=s.t
    s.view(S=big,sx=left)
    s.key('I',.62); s.key(' ',.42)
    for c,g in zip('went ',(.4,.32,.29,.33,.38)): s.key(c,g)

def demo_speeding_up(s,big,full,left,fl):
    s.cap('Every key makes a sound.',3.6)
    s.type('downst',.19); s.view(S=big,sx=left)
    s.type('ari',.17); s.wait(.24); s.key('\b',.19); s.key('\b',.17); s.wait(.07)
    s.type('irs for a glass',.15); s.view(S=full,sx=fl); s.type(' of water',.15); s.wait(.5)
    s.cap('Your thoughts speed up. The sound softens.',3.75)
    s.type(' and came back with a plan to move to Lisbon',.066,False); s.view(S=full,sx=fl); s.key('.',.3)

def demo_every_keyboard(s,full,rev,fl,rl):
    """The same sentence again, each phrase on another keyboard and theme."""
    parts=[('I went ','Terminal','Green Terminal'),('downstairs ','Cherry MX Blue','Amber Terminal'),
           ('for a glass ','Topre','Blue Carbon'),('of water ','Alpaca','Midnight Press'),
           ('and came back ','Kailh Box Navy','Moonlight'),('with a plan ','Laptop Keys','Rose Letter'),
           ('to move ','NovelKeys Cream','Vintage Ribbon'),('to Lisbon.','Typewriter','Ivory Paper')]
    s.marks['cut']=s.t; s.op('new',s=' '); s.op('focus',s='body'); s.op('header',on=False)
    s.cam.append(dict(t=s.t,S=full,sx=fl,cut=True))
    for text,pack,theme in parts:
        s.op('theme',s=theme); s.op('pack',s=pack); s.cap(theme,None,accent=pack)
        s.key(text[0],.2); s.type(text[1:],.094,False); s.wait(.05)
    s.wait(.35); s.view(S=full,sx=fl); s.wait(.8); s.view(S=rev,sx=rl)
    s.caps[-1]['b']=s.t-.45; s.cap('One sentence. Eight keyboards.',1.7,t=s.t-.4); s.wait(1.3)

# The walkthrough.

FAR=dict(S=1.72,sx=100+120*1.72)
NEAR=dict(S=2.18,sx=130)

def walk():
    s=S(5)
    walk_first_page(s)
    walk_keyboards(s)
    walk_themes(s)
    walk_chapter(s)
    walk_highlights(s)
    walk_writing_tools(s)
    s.caps[-1]['b']=s.t
    s.end_card(3.4)
    s.save('walkthrough',W=1920,H=1080,poster=s.marks['gold'])

def walk_first_page(s):
    s.op('scale',v=3.); s.op('win',w=1000.,h=484.); s.op('size',v=34)
    s.op('theme',s='Moonlight'); s.op('pack',s='Typewriter')
    s.op('new',s=''); s.op('focus',s='title'); s.op('header',on=False); s.op('auto',on=True); s.op('header',on=False)
    s.view(**FAR); s.t=.35; s.cap('Start a page. Give it a name.'); s.wait(1.2)
    s.type('The long way home',.15); s.wait(.5); s.key('\n',.8)
    s.cap('Slow keys ring out.'); s.type('The bus was late, so I walked,',.21); s.wait(.35)
    s.cap('Type faster and the sound gets softer.')
    s.type(' and by the bakery the whole story had spilled out.',.07,False); s.wait(1.4)

def walk_keyboards(s):
    s.op('theme',s='Midnight Press'); s.op('new',s='Sound check'); s.op('focus',s='body'); s.op('header',on=False)
    s.cap('Pick from 15 keyboards.'); s.wait(1.7)
    for text,pack in [('One for the morning. ','Typewriter'),('One for bad ideas. ','Cherry MX Blue'),
                      ('One for letters. ','Topre'),('One for long lists. ','Kailh Box Navy'),
                      ('One for late nights. ','Laptop Keys'),('One for fun.','Terminal')]:
        s.op('pack',s=pack); s.cap('',accent=pack); s.type(text,.105,False); s.wait(.32)
    s.wait(.7)

def walk_themes(s):
    s.op('pack',s='Alpaca'); s.op('new',s='Any light you like'); s.op('focus',s='body')
    s.op('text',s='Dark for the night shift. Paper for the morning after.'); s.op('header',on=False)
    s.cap('Pick from 8 themes.'); s.wait(1.5)
    for number,theme in enumerate(THEMES,1):
        s.op('theme',s=theme); s.tap(str(number),.09); s.cap('',accent=theme); s.wait(1.12)

def walk_chapter(s):
    s.op('pack',s='Typewriter'); s.op('new',s='Chapter One'); s.op('focus',s='body'); s.op('header',on=False)
    s.cap('Open a chapter.'); s.wait(.5); s.type('The house on the pier had been empty for years.',.105); s.wait(.5)
    s.op('caret',s='The house'); s.view(**FAR); s.wait(.7); s.view(**NEAR)
    s.cap('Press / to add an ornament.'); s.wait(.5); s.tap('/',.09); s.wait(.7)
    s.op('style',k='chapter',s='Victorian'); s.wait(1.9)
    s.cap('Start with a vintage initial.'); s.wait(.7); s.op('initial'); s.wait(.9)
    s.cap('Then make it gold.'); s.op('style',k='illumination',s='Gold'); s.marks['gold']=s.t+1
    s.wait(2.0); s.view(**NEAR); s.wait(.6); s.view(**FAR)

def walk_highlights(s):
    s.op('theme',s='Ivory Paper'); s.op('size',v=30); s.op('center',on=False)
    s.op('new',s='The last train'); s.op('focus',s='body')
    s.op('text',s='The train was late. The station was empty, and the light above the platform kept humming.'
                  '\n\nI counted the light, the train, the clock. Nothing moved. Then the light went out.')
    s.op('header',on=False)
    s.cap('Highlight the lines worth keeping.'); s.wait(1.1)
    for line,ink in [('The train was late.',0xFFCA46),('Nothing moved.',0xF38FBA),
                     ('Then the light went out.',0x56C8DB)]:
        s.op('select',s=line); s.wait(.35); s.op('mark',v=ink); s.wait(.75)
    s.wait(.6)

def walk_writing_tools(s):
    s.op('tool',s='Echoes'); s.op('tool',s='Rhythm'); s.op('savemd')
    s.cap('Echoes finds the words you repeat.'); s.overlay('sheet-Echoes',4); s.wait(4)
    s.cap('Rhythm counts the words in each sentence.'); s.overlay('sheet-Rhythm',4.4); s.wait(4.4)
    s.cap('Pages are plain Markdown files.',2.5); s.cap('They stay on your Mac.',t=s.t+2.5)
    s.overlay('file',5); s.wait(5)

demo('demo',1920,1080,1000,484,4.5,2.18,1.72,130,100+120*1.72)
demo('demo-square',1080,1080,600,520,2.7,1.81,1.6,52,60+22*1.6)
walk()
