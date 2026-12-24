from pathlib import Path
def edit(path,*pairs):
 p=Path(path)
 a=p.read_text()
 for old,new in pairs:
  assert old in a,old
  a=a.replace(old,new)
 p.write_text(a)
edit("Source/scripts/main.gd",(' environment.ambient_light_source=', ''' environment.sky.sky_material.set_shader_parameter("clear_map",load("res://art/kloofendal_48d_partly_cloudy_puresky.hdr"))
 environment.sky.sky_material.set_shader_parameter("mist_map",load("res://art/overcast_soil_puresky.hdr"))
 environment.ambient_light_source='''),('environment.sky.sky_material.set_shader_parameter("clock",elapsed)','environment.sky.sky_material.set_shader_parameter("clock",floorf(elapsed*.25)*4.)'))
p=Path("Source/scripts/clouds.gdshader")
p.write_text(p.read_text().split("float hash")[0]+'''uniform sampler2D clear_map:filter_linear_mipmap,repeat_enable;
uniform sampler2D mist_map:filter_linear_mipmap,repeat_enable;
void sky(){
 vec2 uv=SKY_COORDS;
 uv.x+=.22+clock*.0001;
 uv.y=min(.495,uv.y);
 vec3 sun=texture(clear_map,uv).rgb*2.15;
 vec3 dim=texture(mist_map,uv).rgb*vec3(.69,.78,.9);
 vec3 scene=mix(sun,dim,smoothstep(.03,.54,overcast));
 float elev=max(EYEDIR.y,0.);
 vec3 skycol=mix(horizon,scene*max(.12,lightness),smoothstep(.0,.105,elev));
 vec3 noct=mix(horizon,zenith,smoothstep(.0,.35,elev))*.57;
 COLOR=mix(noct,skycol,smoothstep(.0,.42,lightness));
}
''')
