import sys
from PIL import Image
ims=[Image.open(p).convert('RGB').resize((1000,625)) for p in sys.argv[2:]]
c=Image.new('RGB',(1000,625*len(ims)))
for i,m in enumerate(ims): c.paste(m,(0,625*i))
c.save(sys.argv[1])
