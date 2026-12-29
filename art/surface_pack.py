"""Build tileable materials for the cutting, verges and terrace masonry."""
import hashlib
import json
import subprocess
import tempfile
from pathlib import Path
from PIL import Image, ImageChops
import numpy as np
from scipy.ndimage import gaussian_filter

OUT = Path(__file__).resolve().parents[1] / "coast"
OUT.mkdir(exist_ok=True)

def fetch(url, target):
    subprocess.run(["curl", "-fsSL", "--retry", "2", url, "-o", str(target)],check=True)

def material(name, dim, folder):
    meta = folder / "files.json"
    fetch("https://api.polyhaven.com/files/" + name, meta)
    maps = json.loads(meta.read_bytes())
    def load(role):
        file = maps[role]["1k"]["jpg"]
        target = folder / (name + role + ".jpg")
        fetch(file["url"],target)
        assert hashlib.md5(target.read_bytes()).hexdigest() == file["md5"]
        return Image.open(target).convert("RGB").resize((dim,dim), Image.Resampling.LANCZOS)
    color = load("Diffuse")
    ao = load("AO")
    Image.blend(color,ImageChops.multiply(color,ao),.60).save(OUT / (name+".jpg"), quality=91)
    x,y,_ = load("nor_gl").split()
    Image.merge("RGB",(x,y,load("Rough").getchannel(0))).save(OUT / (name+"_nr.jpg"),quality=90,subsampling=0)

def variations():
    rng = np.random.default_rng(23)
    octaves = []
    for scale in (44,20,10,4,2,1,.3):
        field = gaussian_filter(rng.normal(size=(512,512)),scale,mode="wrap")
        octaves.append(field/field.std())
    octaves=np.array(octaves)
    fields=[sum(octaves[i:] * (0.68**np.arange(len(octaves)-i))[:,None,None]) for i in (0,2,4)]
    Image.fromarray(np.clip(128+np.stack(fields,axis=-1)*34,0,255).astype('uint8')).save(OUT/'weather.jpg',quality=94,subsampling=0)

if __name__ == "__main__":
    variations()
    with tempfile.TemporaryDirectory() as tmp:
        for name,dim in [('marble_cliff_02',1024),('gravel_ground_01',512),('sparse_grass',512),('rock_wall_06',512)]:
            material(name,dim,Path(tmp))
