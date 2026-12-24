from PIL import Image,ImageDraw,ImageFont
from pathlib import Path
out=Path(__file__).parent
def sheet():
 im=Image.new("RGB",(1920,2256),"#13191f")
 draw=ImageDraw.Draw(im)
 font=ImageFont.truetype("C:/Windows/Fonts/segoeui.ttf",28)
 for i,(name,title) in enumerate([("city","Город"),("coast","Побережье"),("rain","Дождь"),("night","Ночь")]):
  for j,folder in enumerate(("before","after")):
   frame=Image.open(out/folder/(name+".png"))
   assert frame.size==(2560,1440)
   im.paste(frame.resize((944,531),Image.Resampling.LANCZOS),(8+j*960,33+564*i))
   draw.text((12+960*j,564*i-4),title+"    /    "+["до","после"][j],font=font,fill="#f3efe9")
 im.save(out/"comparison.jpg",quality=94)
if __name__=="__main__":sheet()
