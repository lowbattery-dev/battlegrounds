import bpy, numpy as np
im = bpy.data.images.load("C:/projects/BattleGrounds/downloads/polyhaven/skies/simons_town_harbour_8k.exr")
w,h = im.size
a = np.empty(w*h*4, np.float32); im.pixels.foreach_get(a)
a = a.reshape(h,w,4)[::-1,:,:3]
band = a[1411:2230].copy()
np.save("band.npy", band)
def srgb(x):
    x=np.clip(x,0,1); return np.where(x<0.0031308,x*12.92,1.055*x**(1/2.4)-0.055)
def save(name, arr):
    H,W = arr.shape[:2]
    o = bpy.data.images.new(name, W, H, alpha=True)
    buf = np.ones((H,W,4),np.float32); buf[...,:3]=arr[::-1]
    o.pixels.foreach_set(buf.ravel()); o.filepath_raw=name; o.file_format='PNG'; o.save()
for i in range(4):
    save("C:/projects/BattleGrounds/build/crews/scratch/horizon/band%d.png"%i, srgb(band[:, i*2048:(i+1)*2048]*1.6))
print(w,h, np.percentile(band,[5,50,95]))
