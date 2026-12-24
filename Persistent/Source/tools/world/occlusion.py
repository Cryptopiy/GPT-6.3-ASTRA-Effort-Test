"""Conservative subsurface occlusion for roads going behind a hillside.
Every vertex lies below the lowest point in adjacent cells, including
a 20 m safety apron for the distant terrain topology.
"""
from pathlib import Path
import numpy as np
from scipy.ndimage import minimum_filter
world=Path(__file__).resolve().parents[2]/'data'/'world'
fields=np.fromfile(world/'relief.lfb',dtype='<f4').reshape(1601,1601)
stride=20
top=minimum_filter(fields,2*(stride+8)+1,mode='nearest')[::stride,::stride]-.65
assert top.shape==(81,81)
top.astype('<f4').tofile(world/'ridge.lfb')
print(top.shape,float(top.min()),float(top.max()))
