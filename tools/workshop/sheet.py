"""One sheet of many pictures: sheet.py OUT.png COLUMNS WIDTH FILES..."""
import sys
from PIL import Image
out,cols,w,*fs=sys.argv[1:]; cols=int(cols); w=int(w)
ims=[Image.open(f).convert('RGB') for f in fs]; h=w*ims[0].height//ims[0].width
o=Image.new('RGB',(cols*w,((len(ims)+cols-1)//cols)*h))
for i,m in enumerate(ims): o.paste(m.resize((w,h)),((i%cols)*w,(i//cols)*h))
o.save(out)
