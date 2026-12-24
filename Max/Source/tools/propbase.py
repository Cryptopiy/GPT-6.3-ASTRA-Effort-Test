# compact vertex-colour kits, Y forward
def prop(group,tag):
 begin(group,tag)
 return Part()
def finish(p):
 p.end('Mesh')
 export()
