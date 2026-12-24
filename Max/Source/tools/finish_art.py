p=prop('Roadside','Drain')
for j in range(7):
 a=pi*j/7;b=pi*(j+1)/7
 def pt(t,r,y):return(r*cos(t),y,-.41+r*sin(t))
 p.loft([[pt(a,.56,y),pt(b,.56,y),pt(b,.76,y),pt(a,.76,y)] for y in [-.32,.32]],'9e9487')
p.box('211e20',(0,0,-.13),(1.09,.021,.548))
for j in range(7):p.box('494740',((j-3)*.144,0,-.126),(.032,.28,.536))
finish(p)
flush()
