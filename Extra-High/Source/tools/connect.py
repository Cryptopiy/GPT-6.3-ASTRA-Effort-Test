import bpy,sys,pathlib
sys.path.insert(0,str(pathlib.Path(__file__).resolve().parents[2]))
import addon121
addon121.register()
s=addon121.BlenderMCPServer(host='localhost',port=9882)
s.start()
bpy.types.blendermcp_server=s
