from mcp import ClientSession,StdioServerParameters
from mcp.client.stdio import stdio_client
import asyncio,os,sys,shutil
from pathlib import Path
master=Path('Opus55ForzaUltracodeEffort.blend').resolve(strict=True)
async def main():
 env=dict(os.environ,BLENDER_HOST='localhost',BLENDER_PORT='9882',DISABLE_TELEMETRY='1')
 async with stdio_client(StdioServerParameters(command=str(Path(sys.executable).with_name('mcp-for-blender')),env=env)) as pipes:
  async with ClientSession(*pipes) as c:
   print((await c.initialize()).serverInfo)
   print([(t.name,t.description[:65]) for t in (await c.list_tools()).tools if t.name in ('get_scene_info','execute_blender_code')])
   async def call(name,**args):
    res=await c.call_tool(name,args)
    s=res.content[0].text
    print(s[:2000],s[2000:][-500:])
    assert not res.isError
    return s
   if len(sys.argv)==1: await call('get_scene_info')
   result=await call('execute_blender_code',code='import bpy;print(bpy.data.filepath); print(bpy.types.blendermcp_server.port)')
   assert str(master)+'\n9882' in result
   backup=master.parent.parent/'initial.blend'
   if not backup.exists():shutil.copy2(master,backup)
   if len(sys.argv)>1:
    await call('execute_blender_code',code='import bpy\nassert bpy.data.filepath=='+repr(str(master))+'\n'+Path(sys.argv[1]).read_text())
asyncio.run(main())
