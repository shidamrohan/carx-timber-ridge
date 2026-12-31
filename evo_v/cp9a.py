"""Independent Blender revision of the existing GSR, +Y forward, +X driver's side."""
import bpy,bmesh,math
from math import *
from mathutils import Vector as V
from pathlib import Path
root=Path(__file__).resolve().parent
bpy.ops.wm.open_mainfile(filepath=str(root/'source/EvoV_GSR.blend'))
sc=bpy.context.scene
sc.name='Evo V | CP9A'
car=next(c for c in sc.collection.children if c.name.startswith('01'))
shell=sc.objects['Shell']
def material(name,color,metal=.0,rough=.35,coat=0):
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    b=m.node_tree.nodes.get('Principled BSDF')
    m.diffuse_color=(*color,1)
    for k,v in [('Base Color',m.diffuse_color),('Metallic',metal),('Roughness',rough),('Coat Weight',coat),('Coat Roughness',.1)]:
        b.inputs[k].default_value=v
    return m
def node(m):return m.node_tree.nodes.get('Principled BSDF')
P,K,B,S,A,W,G=[bpy.data.materials[k] for k in ['Rally red pearl','Satin ABS','Intake black','Polished chrome','Cast alloy','Enamel white','Solar glass']]
node(G).inputs['Alpha'].default_value=.46
red=material('Tail | ruby acrylic',(.35,.004,.008),.21,.195,.8)
garnet=material('Tail | garnet border',(.073,.001,.003),.2,.22,.8)
amber=material('Signal | amber prism',(.98,.225,.009),.2,.21,.7)
clear=material('Headlamp | pressed glass',(.62,.76,.83),.13,.09,.85)
node(clear).inputs['Alpha'].default_value= .048
clear.surface_render_method='BLENDED'
smoke=clear.copy()
smoke.name='Tail | sealed lens'
node(smoke).inputs['Base Color'].default_value=(.19,.006,.006,1)
node(smoke).inputs['Alpha'].default_value=.039
mirror=material('Headlamp | silver reflector',(.43,.47,.49),.9,.22)
seat=material('Suede | graphite',(.042,.046,.052),0,.71)
stitch=material('Seat | scarlet thread',(.55,.015,.009),0,.6)
ivory=material('Dial | cream',(.8,.78,.7),.05,.38)
# Remove only the original lamp inserts. Keep the surrounding front and rear skins.
bm=bmesh.new()
bm.from_mesh(shell.data)
todo=set(bm.verts)
discard=[]
while todo:
    one=todo.pop()
    island=[one]
    for v in island:
        for e in v.link_edges:
            w=e.other_vert(v)
            if w in todo:
                island.append(w);todo.remove(w)
    x,y,z=map(abs,sum((v.co for v in island),V())/len(island))
    if x>.35 and y>1.99 and .54<z<.802 and max(v.co.z for v in island)<.81 and min(v.co.z for v in island)>.53:
        discard.extend(island)
bmesh.ops.delete(bm,geom=discard,context='VERTS')
bm.to_mesh(shell.data);bm.free()
for o in list(car.objects):
    if o.name.startswith('Lens rib'):bpy.data.objects.remove(o,do_unlink=True)
def sat(t):return min(1,max(t,0))
def ease(t):
    t=sat(t);return t*t*(3-2*t)
def bell(t):return exp(-t*t)
# Reshape the sheet metal in world space so the doors, handles and front wings follow it.
for ob in list(car.objects):
    if ob.type!='MESH' or ob.name.startswith(('Wheel','Caliper','Steering')):continue
    mat=ob.matrix_world.copy();inv=mat.inverted()
    for v in ob.data.vertices:
        p=mat@v.co
        x,y,z=p
        a=abs(x);d=abs(y)
        side=1 if x>0 else -1
        f=ease((a-.69)/.12)*(1-ease((d-1.63)/.39))
        arch=hypot(d-1.255,max(z-.316,0))
        # Swept arch flare, bodyside crease and stamped rocker
        dz=z-(.495-.034*y)
        p.x+=side*f*(.007*bell(dz/.028)-.017*bell((dz+.096)/.11)+.014*bell((z-.212)/.038)+.012*bell((z-.79+.032*y)/.046)-.007*bell((arch-.459)/.054)+.005*bell((arch-.372)/.022))
        if y>1.88:
            p.y-=.053*ease((a-.44)/.37)*ease((y-1.88)/.19)
            if ob==shell and a>.58:
                p.y-=.025*ease((a-.58)/.08)*ease((y-1.93)/.11)*ease((z-.50)/.05)*(1-ease((z-.69)/.047))
        if y< -1.89:
            p.y+=.032*ease((a-.456)/.34)*ease((-y-1.89)/.19)
        if y>.95 and z>.655:
            p.z+=.018*bell((a-.407)/.061)*bell((y-1.55)/.53)*ease((z-.655)/.09)
        if z>.95 and d<1.48:
            p.x+=side*.018*ease((z-.95)/.39)*ease((a-.45)/.13)
            p.z+=.012*ease((z-1.03)/.34)
        v.co=inv@p
    ob.data.update()
# The UV grid follows each lens or trim strip.
def patch(name,fn,nu,nv,m,normal,parent=shell):
    verts=[V(fn(i/nu,j/nv)) for j in range(nv+1) for i in range(nu+1)]
    k=nu+1
    q=(nv//2)*k+nu//2
    flip=(verts[q+1]-verts[q]).cross(verts[q+k]-verts[q]).dot(V(normal))<0
    faces=[]
    for j in range(nv):
        for i in range(nu):
            a=i+j*k
            f=(a,a+1,a+k+1,a+k)
            faces.append(f[::-1] if flip else f)
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(verts,[],faces)
    uv=mesh.uv_layers.new()
    uv.data.foreach_set('uv',[r for f in faces for a in f for r in ((a%k)/nu,(a//k)/nv)])
    mesh.polygons.foreach_set('use_smooth',[True]*len(faces))
    mesh.materials.append(m);mesh.update()
    ob=bpy.data.objects.new(name,mesh);car.objects.link(ob)
    ob.parent=parent;ob.matrix_parent_inverse=parent.matrix_world.inverted()
    return ob
def cord(name,pts,r,m,parent=shell):
    curve=bpy.data.curves.new(name,'CURVE')
    curve.dimensions='3D';curve.bevel_depth=r;curve.bevel_resolution=1;curve.use_fill_caps=True
    sp=curve.splines.new('POLY');sp.points.add(len(pts)-1)
    for p,co in zip(sp.points,pts):p.co=(*co,1)
    ob=bpy.data.objects.new(name,curve);car.objects.link(ob)
    curve.materials.append(m);ob.parent=parent;ob.matrix_parent_inverse=parent.matrix_world.inverted()
    return ob
def seq(n):return [j/n for j in range(n+1)]
def border(name,fn,r,m):
    pts=[fn(u,0) for u in seq(28)]+[fn(1,v) for v in seq(14)[1:]]+[fn(1-u,1) for u in seq(28)[1:]]+[fn(0,1-v) for v in seq(14)[1:]]
    cord(name,pts,r,m)
for side in [-1,1]:
    # Trapezoidal fluted headlamp, offset edge of the corner indicator
    def head(u,v,dep=0):
        x=.355-.026*v+u*(.387+.009*v)-.013*abs(2*v-1)**6*u**6
        z=.543+.144*v+.017*u+.009*sin(u*pi)-.009*(1-v)*u**4
        y=2.083-.052*sat((x-.47)/.29)**3.8+.007*sin(v*pi)+dep
        return (side*x,y,z)
    patch('Headlamp | reflector tray',lambda u,v:head(u,v,-.019),28,9,mirror,(0,1,0))
    border('Headlamp | seal',lambda u,v:head(u,v,-.002),.005,K)
    border('Headlamp | bezel',head,.0035,S)
    for end in [0,1]:
        patch('Headlamp | return',lambda u,v:head(u,end,-.049*v),26,2,mirror,(0,0,1 if end else -1))
        patch('Headlamp | return',lambda u,v:head(end,u,-.052*v),10,2,K,(side if end else -side,0,0))
    def recess(u,v,edge):
        x,y,z=head(u,edge)
        return (x,y-.004-.069*v,z+(1 if edge else -1)*(.005+.024*sin(v*pi/2)))
    for edge in (0,1):
        patch('Wing | lamp opening',lambda u,v:recess(u,v,edge),32,6,P,(0,1,0))
    def corner(u,v):
        x,y,z=head(1,u)
        return (x+side*(.004+.071*sin(pi*v/2)),y-.004-.115*v,z)
    patch('Wing | corner radius',corner,14,12,P,(side,1,0))
    for c,r in [(.209,.191),(.541,.145)]:
        def bowl(u,v):
            t=tau*u
            d=.035+.965*v
            return head(c+r*cos(t)*d,.49+.412*sin(t)*d,-.014+.014*d*d+.002*cos(18*t)*d)
        patch('Headlamp | faceted bowl',bowl,72,6,S,(0,1,0))
        cord('Headlamp | bulb shield',[head(c-.032,.49,-.004),head(c+.032,.49,-.004)],.011,A)
    patch('Corner | amber reflector',lambda u,v:head(.71+.29*u,v,-.006),12,5,amber,(0,1,0))
    cord('Headlamp | divider',[head(.704,v) for v in seq(10)],.004,K)
    for i in range(48):
        u=(i+.5)/48
        cord('Glass | prism',[head(u,v,.001) for v in seq(5)],.0014 if u>.7 else .00068,mirror)
    patch('Headlamp | cover',lambda u,v:head(u,v,.004),32,9,clear,(0,1,0))
    # Wrap the rear lamps around the corners, narrowing to an offset peak.
    def tail(u,v,dep=0):
        t=v**1.65
        x=.273+.184*v+(.561-.403*t-.073*v)*u
        y=-2.119+.176*sat((x-.59)/.249)**3.6-.008*sin(v*pi)+.014*v*v-dep
        z=.551+.317*v+.013*u-.026*u**6*(1-v)-.022*(2*u-1)**4*v**3
        return (side*x,y,z)
    patch('Rear combination | ruby',tail,40,22,red,(0,-1,0))
    border('Rear combination | gasket',tail,.0075,K)
    border('Rear combination | lip',lambda u,v:tail(u,v,.004),.004,garnet)
    for end in (0,1):
        patch('Rear combination | edge',lambda u,v:tail(u,end,-.049*v),32,2,garnet,(0,0,1 if end else -1))
        patch('Rear combination | side',lambda u,v:tail(end,u,-.048*v),16,2,garnet,(side if end else -side,0,0))
    for a,b,m in [(.043,.264,ivory),(.274,.937,amber)]:
        patch('Rear combination | reverse and indicator',lambda u,v:tail(a+(b-a)*u,.277+.183*v,.004),26,4,m,(0,-1,0))
    for i in range(48):
        u=(i+1)/50
        cord('Tail | lens flutes',[tail(u,v,.005) for v in seq(14)],.00087,garnet)
    for v in [.104,.175,.257,.474,.536,.598,.66,.72,.78,.84,.9]:
        cord('Tail | fresnel',[tail(u,v,.005) for u in seq(32)],.00125,garnet)
    patch('Rear combination | lens',lambda u,v:tail(u,v,.008),40,18,smoke,(0,-1,0))

# Cockpit pieces in car coordinates. Dials face back toward the driver.
def block(name,p,size,rad,m,parent=shell):
    bpy.ops.mesh.primitive_cube_add(size=1,location=p)
    ob=bpy.context.object;ob.name=name
    for c in list(ob.users_collection):c.objects.unlink(ob)
    car.objects.link(ob)
    for v in ob.data.vertices:
        for j in range(3):v.co[j]*=size[j]
    ob.data.materials.append(m)
    bevel=ob.modifiers.new('Soft edges','BEVEL');bevel.width=rad;bevel.segments=7;bevel.harden_normals=True
    ob.parent=parent;ob.matrix_parent_inverse=parent.matrix_world.inverted()
    return ob
def text(label,p,h,m,parent=shell):
    data=bpy.data.curves.new('Lettering','FONT')
    data.body=label;data.size=h;data.align_x='CENTER';data.align_y='CENTER'
    data.materials.append(m)
    o=bpy.data.objects.new(label,data);car.objects.link(o)
    o.location=p;o.rotation_euler.x=pi/2
    o.parent=parent;o.matrix_parent_inverse=parent.matrix_world.inverted()
def circle(x,y,z,r,w,m,parent=shell):
    cord('Bezel',[(x+r*sin(t*tau),y,z+r*cos(t*tau)) for t in seq(56)],w,m,parent)
def face(x,y,z,r,m):
    patch('Dial',lambda u,v:(x+r*cos(u*tau)*(.001+.999*v),y,z+r*sin(u*tau)*(.001+.999*v)),56,1,m,(0,-1,0))
screen=material('VFD',(.12,.53,.38),.0,.24)
for m,energy in [(screen,1.0),(ivory,.26),(stitch,.12)]:
    node(m).inputs['Emission Color'].default_value=m.diffuse_color
    node(m).inputs['Emission Strength'].default_value=energy
for x,unit,step in [(.274,'km/h',20),(.446,'x1000 r/min',1)]:
    z=.96
    face(x,.374,z,.075,B)
    circle(x,.373,z,.075,.0035,A)
    circle(x,.372,z,.071,.002,K)
    for i in range(46):
        a=-2.32+4.64*i/45
        def mark(r,y):return (x+r*sin(a),y,z+r*cos(a))
        m=stitch if i>34 and step==1 else ivory
        cord('Scale',[mark(.06 if i%5==0 else .065,.37),mark(.069,.37)],.0011 if i%5==0 else .00046,m)
        if i%5==0:text(str(i//5*step),mark(.051,.369),.011,m)
    text(unit,(x,.369,z+.023),.007,ivory)
    text('000284' if step==20 else '4WD',(x,.368,z-.032),.009,screen)
    a=-2.32 if step==20 else -1.85
    cord('Needle',[mark(-.012,.366),mark(.059,.366)],.0016,stitch)
    face(x,.364,z,.0055,A)
steer=sc.objects['Steering']
block('Padded wheel centre',(.36,.201,.945),(.137,.047,.107),.022,K,steer)
circle(.36,.176,.945,.032,.002,steel:=bpy.data.materials['Disc steel'],steer)
for i in range(3):
    a=i*tau/3
    patch('Wheel badge',lambda u,v:(.36+(u-v)*.005*cos(a)+(u+v)*.009*sin(a),.175,.945+(u+v)*.009*cos(a)-(u-v)*.005*sin(a)),1,1,stitch,(0,-1,0),steer)
for side in [-1,1]:
    cord('Column stalk',[(.36+side*.046,.323,.947),(.36+side*.128,.329,.967),(.36+side*.175,.306,.974)],.009,K)
    cord('Stalk end',[(.36+side*.144,.32,.97),(.36+side*.178,.306,.975)],.014,seat)
    cord('Wheel thumb rest',[(.36+side*.119,.225,.945),(.36+side*.148,.216,.973)],.021,K,steer)
    x=.369*side
    for edge in [-1,1]:
        cord('Bolster piping',[(x+.152*edge,.22,.564),(x+.152*edge,.16,.586),(x+.152*edge,-.053,.592),(x+.152*edge,-.043,.696),(x+.152*edge,-.131,1.086)],.0021,stitch)
        cord('Headrest seam',[(x+.098*edge,-.232,1.139),(x+.098*edge,-.247,1.237)],.0018,stitch)
    block('Seat back insert',(x,-.135,.925),(.30,.026,.318),.012,seat).rotation_euler.x=-.214
    block('Harness opening',(x,-.169,1.105),(.172,.034,.059),.016,K)
    block('Harness slot',(x,-.149,1.105),(.137,.011,.034),.005,B)
    label=bpy.data.curves.new('Seat embroidery','FONT')
    label.body='RECARO';label.size=.025;label.align_x='CENTER';label.materials.append(ivory)
    logo=bpy.data.objects.new('Seat embroidery',label);car.objects.link(logo)
    logo.location=(x,-.144,1.038);logo.rotation_euler=(pi/2+.214,0,pi);logo.parent=shell
    block('Buckle',(side*.113,.001,.607),(.039,.058,.068),.009,K)
    block('Belt release',(side*.113,.001,.64),(.029,.046,.009),.004,stitch)
    door=sc.objects['Door_FR' if side>0 else 'Door_FL']
    block('Door insert',(side*.73,.332,.743),(.027,.61,.139),.013,seat,door)
    cord('Door release',[(side*.707,.439,.77),(side*.701,.518,.77),(side*.72,.535,.784)],.008,A,door)
    for i in range(2):
        block('Window switch',(side*.711,.29+i*.047,.706),(.034,.039,.009),.003,K,door)
block('Centre fascia',(0,.337,.75),(.311,.105,.304),.024,seat)
for x in [-.069,.069]:
    block('Adjustable vent',(x,.318,.851),(.128,.073,.066),.011,B)
    for i in range(5):
        block('Vent blade',(x,.278,.829+i*.011),(.117,.011,.004),.0019,K)
    block('Vent tab',(x,.269,.851),(.022,.012,.006),.002,A)
block('Stereo',(0,.28,.78),(.257,.018,.057),.006,B)
block('Stereo display',(0,.268,.784),(.142,.008,.033),.003,K)
text('FM1   87.5   MHz',(0,.262,.785),.015,screen)
for side in [-1,1]:
    circle(side*.099,.269,.78,.017,.003,A)
    face(side*.099,.267,.78,.015,K)
for x in [-.09,0,.09]:
    face(x,.265,.714,.033,K)
    circle(x,.263,.714,.03,.002,A)
    for j in range(9):
        a=-2.1+.525*j
        cord('Climate scale',[(x+r*sin(a),.26,.714+r*cos(a)) for r in [.034,.037]],.001,ivory)
    cord('Dial index',[(x,.259,.727),(x,.259,.74)],.0018,ivory)
block('Switch bank',(0,.264,.64),(.244,.021,.045),.007,K)
for j,label in enumerate(['A/C','FAN','AUTO','REAR']):
    x=(j-1.5)*.056
    block('Push switch',(x,.249,.64),(.05,.014,.031),.004,B)
    text(label,(x,.24,.64),.009,ivory)
block('Glove box',(-.424,.427,.756),(.435,.023,.147),.011,K)
block('Glove box pull',(-.41,.41,.799),(.108,.018,.024),.006,B)
cord('Dashboard seam',[(-.66,.433,.842),(-.26,.431,.842),(-.179,.425,.824)],.002,seat)
patch('Leather shift gaiter',lambda u,v:(.074*cos(u*tau)*(1-.85*v),.15+.079*sin(u*tau)*(1-.85*v)-.025*v,.632+.123*v+.005*sin(v*19+sin(u*8*pi))),32,16,K,(0,-1,0))
for j in range(3):
    x=(j-1)*.012
    cord('Shift gate',[(x,.092,.779),(x,.092,.794)],.00068,ivory)
cord('Shift gate',[(-.012,.092,.787),(.012,.092,.787)],.00068,ivory)
# Soft light for the interior camera.
bpy.ops.object.light_add(type='AREA',location=(0,-.16,1.31))
fill=bpy.context.object;fill.name='Cabin bounce'
fill.rotation_euler=(V((0,.45,.712))-fill.location).to_track_quat('-Z','Y').to_euler()
fill.data.energy=3;fill.data.size=.57
fill.hide_set(True)
boot=sc.objects['Boot']
for label,x in [('MITSUBISHI',-.271),('LANCER',.272)]:
    text(label,(x,-2.118,.815),.023,A,boot)
for side in [-1,1]:
    cord('Bumper | reveal',[(side*x,-2.097+.033*ease((x-.456)/.34),.524) for x in [u*.654 for u in seq(25)]],.0032,K)
    cord('Bumper | lower accent',[(side*x,-2.168+.057*ease((x-.46)/.21),.243) for x in [u*.655 for u in seq(25)]],.004,P)
for o in list(car.objects):
    if o.name.startswith('Bumper return'):o.hide_render=True;o.hide_set(True)
# Save dedicated camera angles for easy inspection.
for label,position,target,lens in [('Cockpit',(.08,-.096,1.202),(.105,.48,.796),14),('Rear three-quarter',(-5.32,-7.52,1.97),(0,0,.67),66)]:
    cam=sc.camera.copy();cam.data=sc.camera.data.copy()
    cam.name=label;sc.camera.users_collection[0].objects.link(cam)
    cam.location=position;cam.data.lens=lens;cam.data.clip_start=.012
    cam.rotation_euler=(V(target)-cam.location).to_track_quat('-Z','Y').to_euler()
    cam.hide_set(True)

def aim(pos,target,lens):
    cam=sc.camera
    cam.location=pos
    cam.rotation_euler=(V(target)-cam.location).to_track_quat('-Z','Y').to_euler()
    cam.data.lens=lens
    cam.data.clip_start=.012
aim((-5.85,7.25,1.87),(0,0,.672),67)
sc.cycles.samples=12
sc.render.resolution_x=1160
sc.render.resolution_y=690
bpy.context.preferences.filepaths.save_version=0
sc.render.filepath=str(root/'CP9A_front.png')
bpy.ops.wm.save_as_mainfile(filepath=str(root/'source/EvoV_CP9A.blend'))
for tag,pos,target,lens in [('rear',(-5.32,-7.52,1.97),(0,0,.67),66),('front',(-5.85,7.25,1.87),(0,0,.672),67),('cabin',(.08,-.096,1.202),(.105,.48,.796),14)]:
    if 'FRONT_ONLY' in __import__('sys').argv and tag!='front':continue
    aim(pos,target,lens)
    sc.render.filepath=str(root/('CP9A_'+tag+'.png'))
    bpy.ops.render.render(write_still=True)

