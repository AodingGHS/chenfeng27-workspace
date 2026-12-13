import pathlib
from PIL import Image

src = pathlib.Path.home() / "panic.ppm"
dst = pathlib.Path(r"E:\新建文件夹 (2)\logs-shots\panic.png")
dst.parent.mkdir(parents=True, exist_ok=True)
im = Image.open(src)
print("size", im.size, "mode", im.mode)
im.save(dst)
print("saved", dst, dst.stat().st_size)
