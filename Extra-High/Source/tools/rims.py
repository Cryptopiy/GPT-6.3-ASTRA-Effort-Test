exec(open("tools/mesh.py").read())
begin("Vortex")
for j in range(12):
 a=j*tau/12
 poly("Rimc0cad6",[(.443,.12*cos(a),.12*sin(a)),(.43,.78*cos(a+.27),.78*sin(a+.27)),(.43,.78*cos(a+.48),.78*sin(a+.48)),(.443,.12*cos(a+.44),.12*sin(a+.44))])
tube("Rimc0cad6",(.42,0,0),(.52,0,0),.21,16)
tube(ink,(.52,0,0),(.54,0,0),.15,12)
finish((12,10,1))
save()
