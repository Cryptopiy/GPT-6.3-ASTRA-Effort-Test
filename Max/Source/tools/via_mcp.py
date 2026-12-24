import os,asyncio,sys,shutil
from pathlib import Path
from mcp.client.stdio import stdio_client,StdioServerParameters
from mcp import ClientSession
root=Path(__file__).resolve().parents[1]
master=root/'Opus55ForzaUltracodeEffort.blend'
assert master.is_file()
async def main():
 server=StdioServerParameters(command='mcp-for-blender',env=dict(os.environ,BLENDER_HOST="localhost",BLENDER_PORT="9882",DISABLE_TELEMETRY="true"))
 async with stdio_client(server) as (rd,wr),ClientSession(rd,wr) as s:
  info=await s.initialize()
  print(info.serverInfo.name,"localhost:9882")
  ts=await s.list_tools()
  for t in ts.tools:
   if t.name in ['get_scene_info','execute_blender_code']:print(t.name,t.description.strip().splitlines()[0])
  async def call(n,**kw):
   r=await s.call_tool(n,kw);txt='\n'.join(c.text for c in r.content if c.type=='text')
   print(txt,flush=True)
   assert not r.isError
   return txt
  if len(sys.argv)==1:await call('get_scene_info')
  p=await call('execute_blender_code',code='import bpy\nprint("file=",bpy.data.filepath,"port=",bpy.context.scene.blendermcp_port,"count=",len(bpy.data.objects))')
  assert 'file= '+str(master)+' port= 9882 count=' in p
  dest=root/'backups'/'empty.blend'
  if not dest.exists():dest.parent.mkdir(exist_ok=True);shutil.copy2(master,dest)
  if len(sys.argv)>1:
   code='import bpy\nassert bpy.data.filepath=='+repr(str(master))+'\n'+'\n'.join(Path(f).read_text() for f in sys.argv[1:])
   answer=await call('execute_blender_code',code=code)
   if any(w in answer for w in ['Traceback','Error','Rejected by safe']):sys.exit(1)
asyncio.run(main())
