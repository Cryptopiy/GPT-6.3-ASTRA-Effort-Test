import asyncio,sys,os
from pathlib import Path
from mcp import ClientSession,StdioServerParameters
from mcp.client.stdio import stdio_client
root=Path(__file__).resolve().parents[1]
master=str(root/'Opus55ForzaUltracodeEffort.blend')
async def main():
 p=StdioServerParameters(command=str(Path(sys.executable).parent/'mcp-for-blender'),env={**os.environ,'BLENDER_PORT':'9882','BLENDER_HOST':'127.0.0.1','DISABLE_TELEMETRY':'true'})
 async with stdio_client(p) as (r,w),ClientSession(r,w) as c:
  info=await c.initialize()
  print(info.serverInfo, [t.name for t in (await c.list_tools()).tools][:10])
  async def run(code):
   res=await c.call_tool('execute_blender_code',{'code':code})
   s=res.content[0].text
   print(s[-900:])
   return s
  s=await run('print(bpy.data.filepath, bpy.context.scene.name,len(bpy.data.objects))')
  assert master in s
  for f in sys.argv[1:]:
   await run('assert bpy.data.filepath == '+repr(master)+'\n'+Path(f).read_text())
asyncio.run(main())
