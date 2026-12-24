import asyncio,json,shutil
from pathlib import Path
from mcp.server.fastmcp import FastMCP
folder=Path(__file__).resolve().parent
master=folder.parents[1]/'Opus55ForzaUltracodeEffort.blend'
server=FastMCP("Sierra Blender",host="127.0.0.1",port=9882,stateless_http=True,json_response=True)
lock=asyncio.Lock()
async def run(action,**kwargs):
    async with lock:
        if master.is_symlink(): raise ValueError("Unexpected path")
        cmd=['blender','-b','--factory-startup','--disable-autoexec','-t','2']
        if action!='init':
            if not master.is_file(): raise FileNotFoundError(master)
            cmd.append(str(master))
        if action=='mesh':
            backup=folder/'original.blend'
            if not backup.exists(): shutil.copy2(master,backup)
        proc=await asyncio.create_subprocess_exec(*cmd,'--python-exit-code','1','--python',str(folder/'scene.py'),'--',json.dumps([action,kwargs],separators=(',',':')),stdout=asyncio.subprocess.PIPE,stderr=asyncio.subprocess.STDOUT)
        output=(await proc.communicate())[0].decode(errors='replace')
        if proc.returncode: raise RuntimeError(output[-1000:])
        return json.loads(next(line[7:] for line in output.splitlines() if line.startswith('RESULT=')))
@server.tool()
async def scene_info()->dict:
    """Inspect the Sierra master file in Blender without changing it."""
    return await run('info')
@server.tool()
async def create_master()->dict:
    """Initialize an empty Sierra file only if missing."""
    return await run('init')
@server.tool()
async def add_mesh(name:str,vertices:list[list[float]],faces:list[list[int]])->dict:
    """Append a mesh using XYZ coordinates and zero-based faces, then save."""
    return await run('mesh',name=name,vertices=vertices,faces=faces)
@server.tool()
async def export_glb()->dict:
    """Export the current project scene to Sierra.glb."""
    return await run('export')
@server.tool()
async def build_sierra()->dict:
    """Rebuild the authored Sierra collections, save, render a proof and export GLBs."""
    return await run("sierra")
if __name__=='__main__':server.run(transport='streamable-http')
