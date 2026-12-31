"""Blender background export. Bake the Series II trim into its moving parent."""
import bpy
from pathlib import Path
from mathutils import Vector
root=Path(__file__).resolve().parent
bpy.ops.wm.open_mainfile(filepath=str(root/'source/EvoV_Series_II.blend'))
s=bpy.context.scene
car=next(c for c in s.collection.children if c.name.startswith('01'))
parts=[o for o in car.objects if not o.parent and o.type=='MESH' and not o.hide_render]
print('roots',[o.name for o in parts])
# Preserve separate animated gauge needles, and isolate the three lamp materials.
targets={}
for o in list(car.objects):
    if o.hide_render:continue
    if o.name.startswith('Needle'):
        world=o.matrix_world.copy()
        o.parent=None
        o.matrix_world=world
        s.cursor.location=(.274 if o.data.splines[0].points[0].co.x<.36 else .446,.366,.96)
        bpy.ops.object.select_all(action='DESELECT')
        o.select_set(True);bpy.context.view_layer.objects.active=o
        bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
        o.name='SpeedPointer' if s.cursor.location.x<.36 else 'TachPointer'
        parts.append(o)
    if o.name.startswith('Rear | indicator') and 'cream' in o.data.materials[0].name:
        m=o.data.materials[0].copy();m.name='Reverse lamp';o.data.materials[0]=m
    if o.type=='CURVE':o.data.bevel_resolution=0
    if o.type=='FONT':o.data.resolution_u=2
    p=o
    while p.parent:p=p.parent
    targets[o.name]=p.name
bpy.ops.object.select_all(action='DESELECT')
for name in targets:bpy.data.objects[name].select_set(True)
bpy.context.view_layer.objects.active=s.objects['Shell']
bpy.ops.object.convert(target='MESH')
groups=set(targets.values())
for name in groups:
    bpy.ops.object.select_all(action='DESELECT')
    pivot=s.objects[name]
    for child,key in targets.items():
        if key==name:s.objects[child].select_set(True)
    bpy.context.view_layer.objects.active=pivot
    if len(bpy.context.selected_objects)>1:bpy.ops.object.join()
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    if name.startswith(('Wheel_','Caliper_')):pivot.location.z=.33285
    else:pivot.location.z+=.01585
    pivot.data.name=name
    # Collapse low-error edges on the heavy assemblies. Keep the moving panels intact.
    if name=='Shell' or name.startswith('Wheel_'):
        lod=pivot.modifiers.new('Game mesh','DECIMATE')
        lod.ratio=.49 if name=='Shell' else .54
        lod.use_collapse_triangulate=True
        bpy.ops.object.modifier_apply(modifier=lod.name)
bpy.ops.object.select_all(action='DESELECT')
for n in groups:s.objects[n].select_set(True)
print('parts',groups)
bpy.ops.export_scene.gltf(filepath=str(root/'SeriesII.glb'),use_selection=True,export_format='GLB',export_texcoords=True,export_normals=True,export_yup=True,export_materials='EXPORT',export_animations=False)
