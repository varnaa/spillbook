"""Finishes the still pictures into media/screens. Run from build/film."""
import glob,os
from audio import ROOT
from PIL import Image,ImageDraw
from frame import *
D=str(ROOT/'media/screens'); os.makedirs(D,exist_ok=True)
for f in glob.glob('shots/*.png'):
    im=Image.open(f).convert('RGB'); lights(im,2); w,h=im.size
    dark=sum(im.getpixel((300,10)))<380
    m=mask(w,h,22)
    # hairline so black pages keep an edge on dark sites
    inner=Image.new('L',(w,h),0); inner.paste(mask(w-4,h-4,20),(2,2))
    edge=Image.new('RGB',(w,h),(58,64,78) if dark else (176,182,194)); edge.paste(im,(0,0),inner)
    edge.putalpha(m); edge.save(f'{D}/{os.path.basename(f)}',optimize=True)
