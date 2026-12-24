from pathlib import Path
import cv2,numpy as np,json
root=Path("graphics_upgrade")
cv2.setNumThreads(2)
diff={}
for path in sorted((root/"after").glob("*.png")):
    shapes=[]
    for category in ["before","editor","after"]:
        im=cv2.imread((root/category/path.name).as_posix())
        assert im.shape==(1440,2560,3) and np.std(im)>10
        if category=="editor":ed=im
    diff[path.name]=float(np.round(cv2.absdiff(ed,im).mean(),3))
assert len(diff)==11
print(diff)
(root/"validation"/"editor-vs-release.json").write_text(json.dumps(diff,indent=2))
