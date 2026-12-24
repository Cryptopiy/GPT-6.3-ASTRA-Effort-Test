import asyncio,os,pathlib,sys,shutil
from mcp import ClientSession,StdioServerParameters
from mcp.client.stdio import stdio_client
master=pathlib.Path("Opus55ForzaUltracodeEffort.blend").resolve(strict=True)
async def main():
 config=StdioServerParameters(command=shutil.which("blender-mcp"),env={**os.environ,"DISABLE_TELEMETRY":"1","BLENDER_HOST":"localhost","BLENDER_PORT":"9882"})
 async with stdio_client(config) as (r,w),ClientSession(r,w) as client:
  hello=await client.initialize()
  methods=await client.list_tools()
  print(hello.serverInfo,'localhost:9882')
  async def call(name,**kw):
   spec=next(t for t in methods.tools if t.name==name)
   if 'user_prompt' in spec.inputSchema['properties']:kw['user_prompt']='Solara asset workshop'
   result=await client.call_tool(name,kw)
   msg=result.content[0].text
   print(name,msg[-900:])
   if result.isError or 'Error executing code' in msg or 'Code execution error' in msg:raise RuntimeError(msg[-500:])
   return msg
  if len(sys.argv)==1:
   for t in methods.tools[:4]:print(t.name,t.description[:100])
   await call('get_scene_info')
  s=await call('execute_blender_code',code="print('MASTER['+bpy.data.filepath+']',bpy.app.version,len(bpy.data.objects))")
  assert f'MASTER[{master}]' in s
  backup=next(pathlib.Path('.opus-5.5-forza-godot-runs').glob('*/start_time.txt')).with_name('untouched.blend')
  if not backup.exists():shutil.copy2(master,backup)
  for task in sys.argv[1:]:
   code="import os; os.chdir("+repr(str(master.parent))+"); assert bpy.data.filepath=="+repr(str(master))+"\n"
   if task.startswith('='):code+=task[1:]
   else:code+="exec(compile(open("+repr(task)+",encoding='utf8').read(),"+repr(task)+",'exec'))"
   await call('execute_blender_code',code=code)
asyncio.run(main())
