"""Copy only the packaged Blender add-on under this project's ignored backups.
No editor preferences or other Blender installations are changed.
"""
from hashlib import sha256
from importlib.metadata import distribution
from pathlib import Path

dist=distribution("mcp-for-blender")
assert dist.version=="2.5.2","Use mcp-for-blender 2.5.2"
src=Path(dist.locate_file("blender_mcp/bundled/addon.py"))
data=src.read_bytes()
checksum=sha256(data).hexdigest()
if checksum!="ad98efe466525b3df9bf6c296cfca6eb40e73c703ae523bae6948cbe29ee9dee":
    raise RuntimeError("The bundled add-on differs from the build tested for this release")
scripts=Path(__file__).resolve().parents[2]/"backups"/"blender-scripts"
target=scripts/"addons"/"blender_mcp.py"
target.parent.mkdir(parents=True,exist_ok=True)
if not target.exists():
    with target.open("xb") as f:
        f.write(data)
elif target.read_bytes()!=data:
    raise FileExistsError(target)
print("Local Blender add-on",checksum)
print("BLENDER_USER_SCRIPTS",scripts)
