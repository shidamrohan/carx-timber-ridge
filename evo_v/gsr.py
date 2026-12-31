"""Run with Blender in background. Edit an independent copy of the Evo V."""
import bpy, math
from pathlib import Path
from mathutils import Vector
from math import sin,cos,pi,tau
folder=Path(__file__).resolve().parent
bpy.ops.wm.open_mainfile(filepath=str(folder/'source/EvoV.blend'))
s=bpy.context.scene
s.name='Evolution V GSR'
def collection(name):
    c=bpy.data.collections.new(name)
    s.collection.children.link(c)
    return c
car=collection('01  |  Mitsubishi Lancer Evolution V')
for o in list(s.objects):
    car.objects.link(o)
    s.collection.objects.unlink(o)
studio=collection('02  |  Studio')
def mat(name,col,metal,rough):
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    b=m.node_tree.nodes.get('Principled BSDF')
    b.inputs['Base Color'].default_value=(*col,1)
    b.inputs['Metallic'].default_value=metal
    b.inputs['Roughness'].default_value=rough
    return m
paint=bpy.data.materials['Rally red pearl']
black=bpy.data.materials['Satin ABS']
dark=bpy.data.materials['Intake black']
chrome=bpy.data.materials['Polished chrome']
steel=bpy.data.materials['Disc steel']
silver=mat('Machined aluminium',(.46,.51,.55),.77,.24)
optics=mat('Reflector',(.58,.68,.78),.68,.16)
for name,scale,depth in [('Rally red pearl',680,.00009),('Tread rubber',360,.00075),('Charcoal fabric',850,.00045),('Satin ABS',400,.00022)]:
    m=bpy.data.materials[name]
    t=m.node_tree
    bs=t.nodes.get('Principled BSDF')
    tex=t.nodes.new('ShaderNodeTexCoord');tex.location=(-850,20)
    noise=t.nodes.new('ShaderNodeTexNoise');noise.location=(-630,20)
    noise.inputs['Scale'].default_value=scale
    bump=t.nodes.new('ShaderNodeBump');bump.location=(-320,20)
    bump.inputs['Distance'].default_value=depth
    bump.inputs['Strength'].default_value=.24
    t.links.new(tex.outputs['Object'],noise.inputs['Vector'])
    t.links.new(noise.outputs['Fac'],bump.inputs['Height'])
    t.links.new(bump.outputs['Normal'],bs.inputs['Normal'])
def surface(name,rows,m,bevel=0):
    mesh=bpy.data.meshes.new(name)
    k=len(rows[0])
    faces=[(i,i+1,i+k+1,i+k) for i in range(k*(len(rows)-1)) if (i+1)%k]
    mesh.from_pydata([v for row in rows for v in row],[],faces)
    mesh.update()
    uv=mesh.uv_layers.new()
    for poly in mesh.polygons:
        poly.use_smooth=True
        for j in poly.loop_indices:
            v=mesh.loops[j].vertex_index
            uv.data[j].uv=(v%k/(k-1),v//k/(len(rows)-1))
    ob=bpy.data.objects.new(name,mesh)
    car.objects.link(ob)
    mesh.materials.append(m)
    ob.parent=bpy.data.objects['Shell']
    if bevel:
        mod=ob.modifiers.new('Thickness','SOLIDIFY');mod.thickness=bevel
    return ob
def ring(name,x,z,profile,m):
    return surface(name,[[(x+r*cos(i*tau/48),y,z+r*sin(i*tau/48)) for i in range(49)] for r,y in profile],m)
def trim(name,points,r,m):
    ob=surface(name,[[(x,y+cos(i*tau/8)*r,z+sin(i*tau/8)*r) for i in range(9)] for x,y,z in points],m)
    return ob
for side in (-1,1):
    x=side*.528
    ring('Fog lamp surround',x,.335,[(.146,2.148),(.137,2.176),(.126,2.187),(.117,2.189),(.109,2.182),(.104,2.173)],paint)
    ring('Fog seal',x,.335,[(.111,2.183),(.107,2.189),(.099,2.188),(.095,2.184)],black)
    ring('Reflector flutes',x,.335,[(.097,2.189),(.091,2.192),(.081,2.190),(.065,2.187),(.036,2.183),(.017,2.182)],optics)
    ring('Bulb cap',x,.335,[(.019,2.182),(.018,2.192),(.011,2.197),(.0002,2.198)],chrome)
    for j in range(-8,9):
        u=j*.0105
        h=math.sqrt(.091**2-u*u)
        surface('Lens prism', [[(x+u+dx,2.194+dy,.335+t*h) for dx,dy in [(-.001,0),(0,.001),(.001,0)]] for t in (-1,1)],silver)
    for j in range(5):
        trim('Corner duct vane',[(side*.652,2.13,.27+j*.032),(side*.722,2.128,.27+j*.032)],.004,steel)
    for j in range(9):
        x=side*(.398+.030*j)
        trim('Lens rib',[(x,2.10,.562),(x+.002,2.102,.672)],.001,chrome)
    # Wheel arch to nose return
    surface('Bumper return', [[(side*(.62+.209*sin(t*pi/2)+offset),2.16-.24*t,z+.059*t*t) for t in [i/20 for i in range(21)]] for z,offset in [(.16,0),(.17,.008),(.193,.007),(.206,0)]],paint,.004)
for name,m,profile in [('Chin spoiler',paint,[(.156,2.158),(.16,2.189),(.17,2.194),(.19,2.187),(.207,2.162)]),('Splitter edge',black,[(.147,2.155),(.15,2.191),(.155,2.197),(.16,2.183)])]:
    surface(name,[[(u*.739,y-.117*abs(u)**9,z+.009*u*u) for u in [i/32 for i in range(-32,33)]] for z,y in profile],m,.004)
for j in range(-8,9):
    x=j*.041
    surface('Intercooler fin', [[(x+u,2.18,z) for u in (-.001,.001)] for z in (.216,.437)],steel)
# Diamond grille emblem
for i in range(3):
    a=tau*i/3
    surface('Diamond', [[((u-v)*.012*cos(a)+(u+v)*.021*sin(a),2.105,(u+v)*.021*cos(a)-(u-v)*.012*sin(a)+.62) for u in (0,1)] for v in (0,1)],paint,.003)
for m in bpy.data.materials:
    if m.use_nodes and (b:=m.node_tree.nodes.get('Principled BSDF')):
        m.diffuse_color=b.inputs['Base Color'].default_value
s.render.engine='CYCLES'
s.cycles.samples=14
s.cycles.use_denoising=True
s.render.resolution_x=1440
s.render.resolution_y=860
s.render.resolution_percentage=100
s.view_settings.view_transform='AgX'
s.view_settings.look='AgX - Medium High Contrast'
s.world=bpy.data.worlds.new('Softbox')
s.world.color=(.26,.29,.34)
bpy.ops.mesh.primitive_plane_add(size=160,location=(0,0,-.002))
o=bpy.context.object
o.name='Graphite floor'
o.data.materials.append(mat('Graphite',(.046,.053,.063),.16,.36))
def place(o):
    for c in list(o.users_collection):c.objects.unlink(o)
    studio.objects.link(o)
    o.hide_set(True)
place(o)
def aim(o):
    o.rotation_euler=(Vector((0,0,.655))-o.location).to_track_quat('-Z','Y').to_euler()
for pos,power,w,h in [((3,1,5),415,6,1.2),((-4,-2,3.9),550,5,.64),((1,-4,2),230,4,.48),((0,5,3),260,4,1.2),((-3,2,1.6),65,3,.35)]:
    bpy.ops.object.light_add(type='AREA',location=pos)
    o=bpy.context.object
    o.data.energy=power;o.data.shape='RECTANGLE';o.data.size=w;o.data.size_y=h
    aim(o);place(o)
bpy.ops.object.camera_add(location=(-5.7,7.5,1.93))
s.camera=bpy.context.object
aim(s.camera);s.camera.data.lens=68
place(s.camera)
for a in bpy.context.screen.areas:
    if a.type=='VIEW_3D':
        v=a.spaces.active
        v.region_3d.view_location=(0,0,.66)
        v.region_3d.view_distance=6.2
        v.region_3d.view_rotation=s.camera.rotation_euler.to_quaternion()
        v.overlay.show_overlays=False
        v.shading.type='MATERIAL'
        v.shading.studiolight_background_alpha=0
bpy.context.view_layer.objects.active=bpy.data.objects['Shell']
bpy.context.preferences.filepaths.save_version=0
s.render.filepath=str(folder/'GSR.png')
bpy.ops.wm.save_as_mainfile(filepath=str(folder/'source/EvoV_GSR.blend'))
bpy.ops.render.render(write_still=True)
