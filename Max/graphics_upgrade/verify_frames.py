from pathlib import Path
import cv2,numpy as np,json
base=Path(__file__).parent
files=sorted((base/'before').glob('*.png'))
assert len(files)==18
cv2.setNumThreads(2)
result={}
for file in files:
    imgs=[cv2.imdecode(np.fromfile(base/d/file.name,dtype=np.uint8),1) for d in ['before','after','editor']]
    assert all(im.shape==(1440,2560,3) and np.std(im[::16,::16])>5 for im in imgs),file
    a,b,c=imgs
    delta=cv2.absdiff(c,b)
    result[file.stem]=dict(resolution=[b.shape[1],b.shape[0]],mean_abs_diff_vs_project=round(float(delta.mean()),4),pct_pixels_changed_gt16=round(float(100*(delta.max(axis=2)>16).mean()),4),mean_abs_diff_vs_original=round(float(cv2.absdiff(a,b).mean()),3))
    print(file.stem,result[file.stem]["mean_abs_diff_vs_project"],result[file.stem]["pct_pixels_changed_gt16"])
(base/'validation.json').write_text(json.dumps(result,indent=2))
