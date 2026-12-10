import sys
from PIL import Image
src,out=sys.argv[1],sys.argv[2]
names=["basket","gift","calendar","check","wheel","stopwatch","potion","sneaker","cash","key","chest","torch","orb","gear","bill","trophy"]
im=Image.open(src).convert("RGB"); W,H=im.size; cw,ch=W//4,H//4
import os; os.makedirs(out,exist_ok=True)
for i,n in enumerate(names):
  r,c=divmod(i,4); im.crop((c*cw,r*ch,(c+1)*cw,(r+1)*ch)).save(os.path.join(out,n+".png"))
