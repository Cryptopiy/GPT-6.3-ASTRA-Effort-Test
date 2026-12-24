"""Install the matching unmodified Blender addon locally, outside the game project."""
from pathlib import Path
from urllib.request import urlopen
import hashlib
dst=Path(__file__).resolve().parents[2]/"addon121.py"
content=urlopen("https://raw.githubusercontent.com/ahujasid/blender-mcp/6a5959f7374ce46f51b3664ea80444d038529248/addon.py",timeout=45).read()
if hashlib.sha256(content).hexdigest()!="28f68969b5941c595c6fcd2060e63a3ac0c8e0250b95183510df2d78ed4a64b4":raise RuntimeError("addon checksum mismatch")
if dst.exists() and dst.read_bytes()!=content:raise FileExistsError(dst)
dst.write_bytes(content)
print(dst)
