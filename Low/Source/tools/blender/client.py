import asyncio,sys,json
from mcp import ClientSession
from mcp.client.streamable_http import streamable_http_client
async def main():
    async with streamable_http_client("http://127.0.0.1:9882/mcp") as (r,w,_):
        async with ClientSession(r,w) as client:
            identity=(await client.initialize()).serverInfo
            print(identity)
            if identity.name!='Sierra Blender':raise RuntimeError(identity)
            print([t.name for t in (await client.list_tools()).tools])
            result=await client.call_tool(sys.argv[1] if len(sys.argv)>1 else 'scene_info',json.loads(sys.argv[2]) if len(sys.argv)>2 else {})
            print(result.content[0].text)
            if result.isError:sys.exit(1)
asyncio.run(main())
