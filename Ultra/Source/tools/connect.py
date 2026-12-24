"""Run from a project-local environment with blender-mcp==2.0.0."""
import asyncio, os, sys, shutil
from pathlib import Path
from mcp import ClientSession, StdioServerParameters
from mcp.client.stdio import stdio_client
ROOT=Path(__file__).resolve().parents[1]
MASTER=ROOT/'Opus55ForzaUltracodeEffort.blend'
async def run():
    assert MASTER.is_file()
    opts=StdioServerParameters(command=sys.executable,args=['-m','blender_mcp'],env={**os.environ,'BLENDER_HOST':'localhost','BLENDER_PORT':'9882','DISABLE_TELEMETRY':'1'})
    async with stdio_client(opts) as (r,w), ClientSession(r,w) as session:
        init=await session.initialize()
        tools={t.name:t.description for t in (await session.list_tools()).tools}
        print(init.serverInfo, 'localhost:9882', flush=True)
        for key in ['get_scene_info','execute_blender_code']:
            print(key,tools[key][:95])
        async def call(key,**args):
            result=await session.call_tool(key,args)
            value=result.content[0].text
            print(value,flush=True)
            assert not result.isError
            if key=='execute_blender_code': assert value.startswith('Code executed successfully:')
            return value
        await call('get_scene_info',limit=2)
        path=await call('execute_blender_code',code='print(bpy.data.filepath)')
        assert path.split('successfully: ')[1].strip()==str(MASTER)
        backup=ROOT/'backups'/MASTER.name
        if not backup.exists():
            backup.parent.mkdir(exist_ok=True)
            shutil.copy2(MASTER,backup)
        if len(sys.argv)>1:
            script=(ROOT/'tools'/sys.argv[1]).resolve()
            assert script.parent==ROOT/'tools' and script.suffix=='.py'
            code=f"assert bpy.data.filepath=={str(MASTER)!r}\nROOT={str(ROOT)!r}\n"
            if len(sys.argv)>2:code+=f'IDS={list(map(int,sys.argv[2:]))!r}\n'
            await call('execute_blender_code',code=code+script.read_text(encoding='utf-8'))
asyncio.run(run())
