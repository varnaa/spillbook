"""Window finish: colour the three window buttons, round the corners, add a hairline edge."""
from PIL import Image,ImageDraw,ImageChops
def lights(im,s):
    k=4; r=int(6*s*k)
    for cx,c in zip(CX,((255,95,87),(254,188,46),(40,200,64))):
        d=Image.new('L',(int(16*s*k),)*2,0); m=d.width//2; ImageDraw.Draw(d).ellipse((m-r,m-r,m+r,m+r),fill=255)
        d=d.resize((int(16*s),)*2,Image.LANCZOS); im.paste(c,(round(cx*s)-d.width//2,round(CY*s)-d.height//2),d)
CX=(15.95,35.95,55.95); CY=13.95
def mask(w,h,r):
    k=4; tile=Image.new('L',(r*2*k,r*2*k),0); ImageDraw.Draw(tile).ellipse((0,0,r*2*k-1,r*2*k-1),fill=255); tile=tile.resize((r*2,r*2),Image.LANCZOS)
    m=Image.new('L',(w,h),255)
    for x,y in((0,0),(1,0),(0,1),(1,1)): m.paste(tile.crop((x*r,y*r,x*r+r,y*r+r)),(x*(w-r),y*(h-r)))
    return m
