from PIL import Image
import sys
a=Image.new("RGB",(1080,1216))
for i,p in enumerate(["../Референсы/1.jpg","../Референсы/2.jpg"]+["graphics_upgrade/"+sys.argv[1]+"/"+s+".png" for s in ["city","coast","rain","garage","night","highland"]]):
 a.paste(Image.open(p).resize((540,304)),(540*(i%2),304*(i//2)))
a.save("graphics_upgrade/look.jpg",quality=92)
