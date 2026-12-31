import bpy,os,math
from mathutils import Vector
root=os.path.dirname(os.path.abspath(__file__))
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.join(root,'EvoV_LOD0.glb'))
s=bpy.context.scene
s.render.engine='CYCLES'
s.cycles.samples=7
s.cycles.use_denoising=True
s.cycles.max_bounces=5
s.render.resolution_percentage=100
s.render.resolution_x=1220
s.render.resolution_y=714
s.view_settings.view_transform='AgX'
s.view_settings.look='AgX - Medium High Contrast'
s.world=bpy.data.worlds.new('Studio')
s.world.color=(.19,.21,.26)
bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,-.002))
mat=bpy.data.materials.new("Slate")
mat.use_nodes=True
bs=mat.node_tree.nodes.get('Principled BSDF')
bs.inputs['Base Color'].default_value=(.055,.064,.079,1)
bs.inputs['Roughness'].default_value=.38
bpy.context.object.data.materials.append(mat)
def aim(o,p):
    o.rotation_euler=(Vector(p)-o.location).to_track_quat('-Z','Y').to_euler()
for pos,power,sx,sy in [((3,1,5),340,5,1.6),((-3,-1,3.5),420,6,.84),((1,-4,2),190,4,.6),((0,5,3),245,4,2)]:
    bpy.ops.object.light_add(type='AREA',location=pos)
    o=bpy.context.object
    o.data.energy=power;o.data.shape='RECTANGLE';o.data.size=sx;o.data.size_y=sy
    aim(o,(0,0,.63))
bpy.ops.object.camera_add()
s.camera=bpy.context.object
s.camera.data.lens=55
for tag,pos in [('front',(-5.1,6.06,2.27)),('rear',(5.31,-5.92,2.05)),('profile',(-8.15,0,1.29)),('top',(0,.001,8.2)),('open',(-6.2,7.2,4.4))]:
    if tag=='open':
        for obj in s.objects:
            if obj.type=='MESH':obj.rotation_mode='XYZ'
            if obj.name.startswith('Door_'):obj.rotation_euler.z=math.radians(48 if obj.name.endswith('R') else -48)
            if obj.name=='Bonnet':obj.rotation_euler.x=.9
            if obj.name=='Boot':obj.rotation_euler.x=-.88
    s.camera.location=pos;aim(s.camera,(0,0,.68))
    if tag=='top':s.camera.rotation_euler=(0,0,math.pi/2)
    s.render.filepath=os.path.join(root,tag+'.png')
    bpy.ops.render.render(write_still=True)



