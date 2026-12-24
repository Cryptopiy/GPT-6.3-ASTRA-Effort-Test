"""Route every studio job over MCP. Never try alternate ports or a different open file."""
import os, sys, asyncio, json, pathlib, shutil, hashlib
from mcp import ClientSession, StdioServerParameters
from mcp.client.stdio import stdio_client
from datetime import timedelta
ROOT=pathlib.Path(__file__).resolve().parents[2]
MASTER=ROOT/'Opus55ForzaUltracodeEffort.blend'
HOST,PORT='localhost',9882
HERE=pathlib.Path(__file__).resolve().parent
BACKUP=ROOT/'backups'/'pristine.blend'
LOG=ROOT/'backups'/'session.log'
def as_text(r):
    s='\n'.join(c.text for c in r.content if c.type=='text')
    if r.isError or s.startswith(('Error','Rejected','Failed')):
        raise RuntimeError(s)
    return s
async def run():
    assert MASTER.exists(), MASTER
    binary=shutil.which('mcp-for-blender') or str(pathlib.Path(sys.executable).parent/('mcp-for-blender.exe' if os.name=='nt' else 'mcp-for-blender'))
    env={**os.environ,'BLENDER_HOST':HOST,'BLENDER_PORT':str(PORT),'DISABLE_TELEMETRY':'true','BLENDER_MCP_DISABLE_TELEMETRY':'true'}
    params=StdioServerParameters(command=binary,args=['--host',HOST,'--port',str(PORT)],env=env)
    async with stdio_client(params) as streams, ClientSession(*streams, read_timeout_seconds=timedelta(seconds=180)) as client:
        init=await client.initialize()
        tools={t.name:t for t in (await client.list_tools()).tools}
        print('MCP',init.serverInfo.name,init.serverInfo.version,HOST,PORT,flush=True)
        if 'inspect' in sys.argv:
            print([(i,t.description[:65]) for i,t in tools.items() if 'scene' in i or 'code' in i])
        op=next(t.name for t in tools.values() if t.name=='execute_blender_code' and 'Blender' in t.description)
        if 'inspect' in sys.argv and 'get_scene_info' in tools:
            print(as_text(await client.call_tool('get_scene_info',{}))[:700])
        code="""import bpy, json
print(json.dumps([bpy.data.filepath,bpy.context.scene.name,len(bpy.data.objects),bpy.context.scene.blendermcp_port,bpy.types.blendermcp_server.host,bpy.types.blendermcp_server.port,bpy.app.version_string]))"""
        read=as_text(await client.call_tool(op,{'code':code}))
        status=json.loads(read[read.index('['):].strip())
        print('verified read',op,status,flush=True)
        assert pathlib.Path(status[0]).resolve()==MASTER and status[3]==PORT and status[4] in ['127.0.0.1','localhost'] and status[5]==PORT
        BACKUP.parent.mkdir(exist_ok=True)
        if not BACKUP.exists():
            shutil.copy2(MASTER,BACKUP)
            print('Backup sha256',hashlib.sha256(BACKUP.read_bytes()).hexdigest())
        with LOG.open('a',encoding='utf8') as f:
            print(init.serverInfo.name,op,status,sys.argv[1:],file=f)
        for arg in sys.argv[1:]:
            if arg=='inspect': continue
            paths=arg.split('+')
            code='import bpy\nassert bpy.data.filepath == '+repr(status[0])+' and bpy.types.blendermcp_server.port == 9882\n'
            code+='\n'.join((HERE/name).read_text(encoding='utf-8') for name in paths)
            resp=await client.call_tool(op,{'code':code})
            print(as_text(resp)[-2600:],flush=True)
if __name__=='__main__':asyncio.run(run())
