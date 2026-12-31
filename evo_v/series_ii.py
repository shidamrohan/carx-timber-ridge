import bpy,bmesh
from math import *
from mathutils import Vector as V
from mathutils.bvhtree import BVHTree
from pathlib import Path
root=Path(__file__).resolve().parent
bpy.ops.wm.open_mainfile(filepath=str(root/'source/EvoV_CP9A.blend'))
s=bpy.context.scene
s.name='Evo V | Series II'
shell=s.objects['Shell']
car=shell.users_collection[0]
P,K,B,T=[bpy.data.materials[n] for n in ('Rally red pearl','Satin ABS','Intake black','Tread rubber')]
bs=P.node_tree.nodes.get('Principled BSDF')
P.diffuse_color=(.425,.0042,.009,1)
for key,value in [('Base Color',P.diffuse_color),('Metallic',.5),('Roughness',.35),('Coat Weight',1.),('Coat Roughness',.03)]:
    bs.inputs[key].default_value=value
def smooth(t):
    t=min(1,max(0,t));return t*t*(3-2*t)
def islands(bm):
    left=set(bm.verts)
    while left:
        vs=[left.pop()]
        for v in vs:
            for e in v.link_edges:
                w=e.other_vert(v)
                if w in left:vs.append(w);left.remove(w)
        yield vs
def surface(name,rows,mat,parent=shell,flip=False):
    me=bpy.data.meshes.new(name)
    n=len(rows[0]);h=len(rows)
    faces=[]
    for j in range(h-1):
        for i in range(n-1):
            k=j*n+i
            face=(k,k+1,k+n+1,k+n)
            faces.append(face[::-1] if flip else face)
    me.from_pydata([v for row in rows for v in row],[],faces)
    uv=me.uv_layers.new()
    uv.data.foreach_set('uv',[f for face in faces for idx in face for f in ((idx%n)/(n-1),(idx//n)/(h-1))])
    me.polygons.foreach_set('use_smooth',[True]*len(faces))
    me.materials.append(mat);me.update()
    ob=bpy.data.objects.new(name,me);car.objects.link(ob)
    ob.parent=parent
    return ob
def seq(n):return [i/n for i in range(n+1)]
def sharpen(bm):
    bm.normal_update()
    for e in bm.edges:
        if e.is_manifold and e.calc_face_angle(0)>.56:e.smooth=False
def finish(ob,bm):
    sharpen(bm)
    bm.to_mesh(ob.data);bm.free();ob.data.update()
# Tuck the trim into the plane of the glass. The original tube cross-sections
# consist of 8-vertex rings. Preserve width in the glass plane, flatten depth.
for ob in [shell,s.objects['Boot'],s.objects['Bonnet']]+[o for o in s.objects if o.name.startswith('Door_')]:
    bm=bmesh.new();bm.from_mesh(ob.data)
    loc=ob.location
    for vs in list(islands(bm)):
        points=[v.co+loc for v in vs]
        lo=V(map(min,zip(*points)));hi=V(map(max,zip(*points)))
        size=hi-lo;center=(hi+lo)*.5
        x,y,z=center;sign=1 if x>0 else -1
        mat=ob.data.materials[vs[0].link_faces[0].material_index] if vs[0].link_faces else None
        if ob.name=='Boot' and hi.z>1.1 and lo.z>.88:
            if size.x>1:
                for v in vs:
                    p=v.co+loc
                    p.z=1.22+.56*(p.z-1.22)+.004*(1-(p.x/.68)**2)
                    v.co=p-loc
            else:
                for v in vs:
                    p=v.co+loc
                    p.x=x+.62*(p.x-x)
                    p.y=y+.72*(p.y-y)
                    v.co=p-loc
            continue
        if ob.name=='Boot' and size.x>1 and .82<z<.87:
            for v in vs:
                v.co.x*=.70
        if ob==shell and y<-2.09 and .28<abs(x)<.35 and size.x<.01 and .6<z<.75:
            bmesh.ops.delete(bm,geom=vs,context='VERTS')
            continue
        if len(vs)==144 and mat==P and lo.z>1.30:
            for v in vs:
                p=v.co+loc
                t=max(0,min(1,(.347-p.y)/1.135))
                cz=1.382-.048*(2*t-1)**2+.012
                cx=.615+.034*sin(pi*t)
                p.z=cz+.29*(p.z-cz)
                p.x=sign*(cx+.54*(abs(p.x)-cx))
                v.co=p-loc
            continue
        if ob.name.startswith('Door_') and mat.name=='Charcoal fabric':
            for v in vs:v.co.x-=sign*.024
        if lo.z>.858 and hi.z>1.23 and mat in (P,K) and len(vs)%8==0 and size.x<.38 and len(vs) in (72,80,88,104,136):
            print('Frame',ob.name,len(vs),tuple(round(t,2) for t in center))
            ordered=sorted(vs,key=lambda v:v.index)
            for i in range(0,len(vs),8):
                ring=ordered[i:i+8]
                middle=sum((v.co for v in ring),V())/8
                if max((v.co-middle).length for v in ring)>.05:continue
                for v in ring:
                    d=v.co-middle
                    if mat==P:
                        if size.y>1:
                            d.x*=.29;d.z*=.37
                        else:
                            d.x*=.33;d.y*=.32;d.z*=.33
                    else:
                        d.x*=.18;d.y*=.68;d.z*=.55
                    v.co=middle+d
        if mat==K and lo.z>.86 and size.y>.41 and size.z<.2 and size.x<.32:
            for v in vs:
                v.co.x=(v.co.x+loc.x-x)*.37+x-loc.x
                v.co.z=(v.co.z+loc.z-z)*.69+z-loc.z
        if mat==K and size.x>1.1 and lo.z>.87 and size.z<.1:
            for v in vs:
                v.co.z=(v.co.z+loc.z-z)*.65+z-loc.z
        if mat==B and .28<size.z<.82 and size.y<.02 and abs(x)>.78:
            for v in vs:
                v.co.y=y-loc.y+(v.co.y+loc.y-y)*.29
                v.co.x-=sign*.012
        if mat!=P:continue
        if size.y<.45 and size.x<.39:continue
        if size.x<.22 and size.y<.9 and size.z<.39:continue
        # Pressed panel, straight belt and distinct rolled wheel lip.
        for v in vs:
            p=v.co+loc
            a=abs(p.x);d=abs(p.y);h=p.z;side=1 if p.x>0 else -1
            if a>.76 and .15<h<.93 and d<1.88:
                rad=hypot(d-1.255,max(0,h-.316))
                strength=smooth((a-.76)/.048)*smooth((1.88-d)/.24)*smooth((.916-h)/.079)
                belt=.773+.028*(-p.y)
                w=.822+.009*(h-.28)+.011*smooth((h-belt+.035)/.034)-.011*smooth((h-belt)/.056)
                w+=.004*smooth((h-.478+.033*p.y)/.017)
                w+=.031*(1-smooth((h-.196)/.060))
                w+=.023*(1-smooth((rad-.398)/.157))+.034*(1-smooth((rad-.365)/.046))
                if rad<.352: w-=min(.014,max(0,.352-rad)*1.6)
                p.x=side*(a+(min(.886,w)-a)*strength*.79)
            if d>2.09 and .20<h<.533 and size.x>1.1 and a>.56:
                p.y-=copysign(.004*smooth((a-.56)/.1)*(1-smooth((h-.455)/.012)),p.y)
            v.co=p-loc
    finish(ob,bm)
# Narrow gasket strips between windscreen and side glass with a flush painted cap.
for side in [-1,1]:
    for back in [False,True]:
        def edge(t,k):
            y=(-1.452*(1-t)-.788*t) if back else (.887*(1-t)+.347*t)
            z=(.947 if back else .898)*(1-t)+1.334*t
            dx=.018*smooth((z-.95)/.39)
            x=.765*(1-t)+.597*t+dx
            return V((side*(x+k*.013+.004),y+(-1 if back else 1)*(.018*k+.002)-(-1 if back else 1)*.019*sin(pi*t),z+.012*smooth((z-1.03)/.34)))
        for a,b,m in [(-1.38,-1,P),(-1,1,P),(1,1.26,K),(-1.64,-1.38,K)]:
            surface('Pillar trim',[[edge(t,k) for k in [a,b]] for t in seq(20)],m,flip=(side>0)!=back)
# Sidewall mouldings and staggered shoulder blocks on the original tread.
for ob in s.objects[:]:
    if not ob.name.startswith(('Wheel_','Caliper_')):continue
    ob.scale=(1,1.05,1.05)
    if not ob.name.startswith('Wheel_'):continue
    side=1 if ob.location.x>0 else -1
    # Moulded raised ribs on the outer sidewall
    rows=[]
    for i in range(120):
        for offset,x in [(0,.112),(.002,.1147),(.006,.1147),(.008,.112)]:
            t=i*tau/120+offset
            rows.append([(side*x,r*cos(t+r*.52),r*sin(t+r*.52)) for r in [.256,.267,.276]])
    surface('Radial mould ribs',rows+[rows[0]],T,ob,side<0)
    for r in [.235,.252,.290]:
        surface('Mould line', [[(side*x,(r+dr)*cos(t*tau),(r+dr)*sin(t*tau)) for t in seq(80)] for x,dr in [(.109,-.002),(.114,-.001),(.115,0),(.113,.001),(.109,.002)]],T,ob,side<0)
    for k in range(2):
        rows=[]
        for i in range(72):
            t=i*tau/72+k*.043
            for dt,rise in [(0,-.002),(.008,.001),(.058,.001),(.068,-.002)]:
                outward=side if k==0 else -side
                rows.append([(outward*x,(r+rise)*cos(t+dt+shift),(r+rise)*sin(t+dt+shift)) for x,r,shift in [(.048,.315,.003),(.092,.314,.017),(.102,.309,.025),(.11,.297,.042)]])
        surface('Shoulder blocks',rows+[rows[0]],T,ob,(side<0)!=bool(k))
for o in s.objects:
    if o.name.startswith('Graphite floor'):o.location.z=-.017

# Project a convex opening onto the quarter and rear skin, cut each perimeter
# plane, then bridge the cut edge to a recessed inner flange.
for ob in list(car.objects):
    if ob.name.startswith(('Rear combination','Tail |')):bpy.data.objects.remove(ob,do_unlink=True)
bm=bmesh.new();bm.from_mesh(shell.data);bm.normal_update()
skin=BVHTree.FromBMesh(bm)
outline=[(.275,.554),(.768,.554),(.790,.573),(.788,.653),(.762,.701),(.564,.852),(.483,.858),(.45,.84)]
for side in [-1,1]:
    def section(a,b,t):return (a[0]+(b[0]-a[0])*t,a[1]+(b[1]-a[1])*t)
    def pos(x,z,depth=0):
        hit=skin.ray_cast(V((side*x,-2.32,z)),V((0,1,0)),.58)[0]
        y=hit.y if hit else -2.095
        if x<.63:y=-2.095+.032*smooth((x-.456)/.34)
        y=max(-2.096,y)
        return V((side*x,y+depth,z))
    planes=[]
    for i,a in enumerate(outline):
        b=outline[(i+1)%len(outline)]
        normal=V((side*(a[1]-b[1]),0,b[0]-a[0])).normalized()
        origin=V((side*a[0],0,a[1]))
        planes.append((origin,normal))
        fs=[f for f in bm.faces if f.calc_center_median().y<-1.79 and side*f.calc_center_median().x>.15 and .45<f.calc_center_median().z<.94 and any((v.co-origin).dot(normal)<0 for v in f.verts) and any((v.co-origin).dot(normal)>0 for v in f.verts)]
        geom=set(fs)
        for f in fs:geom.update(f.edges);geom.update(f.verts)
        bmesh.ops.bisect_plane(bm,geom=list(geom),plane_co=origin,plane_no=normal,dist=.000001)
    def inside(p):return p.y<-1.82 and all((p-o).dot(n)>-.00001 for o,n in planes)
    drop=[f for f in bm.faces if inside(f.calc_center_median())]
    rim={e for f in drop for e in f.edges if any(g not in drop for g in e.link_faces)}
    print('Pocket',side,len(drop),len(rim))
    bmesh.ops.delete(bm,geom=drop,context='FACES')
    ext=bmesh.ops.extrude_edge_only(bm,edges=[e for e in rim if e.is_valid])
    for el in ext['geom']:
        if isinstance(el,bmesh.types.BMVert):el.co.y+=.035
        if isinstance(el,bmesh.types.BMFace):el.material_index=shell.data.materials.find(K.name)
    # Lamp perimeter, bottom across to side and the interpolated upper arc.
    def lamp(u,v,dep):

        z=.554+.304*v
        edges=[]
        for j,p in enumerate(outline):
            q=outline[(j+1)%len(outline)]
            if p[1]!=q[1] and min(p[1],q[1])<=z<=max(p[1],q[1]):
                edges.append(section(p,q,(z-p[1])/(q[1]-p[1]))[0])
        x=min(edges)+(max(edges)-min(edges))*u
        return pos(x,z,dep)
    lines=sorted(set(seq(32)+[(p[1]-.554)/.304 for p in outline]+[.268,.46]))
    lines=[v for v in lines if v<.999]+[.9998]
    us=seq(44)
    ruby=bpy.data.materials['Tail | ruby acrylic']
    lens=bpy.data.materials['Tail | sealed lens']
    lens.node_tree.nodes.get('Principled BSDF').inputs['Base Color'].default_value=(.14,.16,.17,1)
    lens.node_tree.nodes.get('Principled BSDF').inputs['Alpha'].default_value=.031
    for name,m,d in [('Housing',B,.029),('Reflector',ruby,.018),('Clear lens',lens,.0018)]:
        surface('Rear | '+name,[[lamp(u,v,d) for u in us] for v in lines],m,flip=side<0)
    for a,b,m in [(.03,.26,bpy.data.materials['Dial | cream']),(.27,.966,bpy.data.materials['Signal | amber prism'])]:
        surface('Rear | indicator',[[lamp(a+u*(b-a),.268+.192*v,.014) for u in seq(32)] for v in seq(8)],m,flip=side<0)
    for v in [.08,.16,.24,.474,.56,.64,.72,.8,.88]:
        surface('Lens flute',[[lamp(u,v+delta,d) for u in us] for delta,d in [(-.006,.017),(0,.012),(.006,.017)]],ruby,flip=side<0)
    for i,a in enumerate(outline):
        b=outline[(i+1)%len(outline)]
        surface('Lens gasket',[[pos(.532+(x-.532)*scale,.69+(z-.69)*scale,d) for x,z in [section(a,b,t) for t in seq(28)]] for scale,d in [(1.006,0),(.998,-.001),(.979,0),(.978,.021)]],K,flip=side<0)
finish(shell,bm)
# Thin seam backing, sampled along the actual shut lines of the non-planar panels.
for side in [-1,1]:
    for y,z0,z1 in [(.8105,.18,.895),(-.1315,.18,.91),(-1.0275,.591,.93)]:
        strips=[]
        for t in seq(64):
            z=z0+(z1-z0)*t
            p=skin.ray_cast(V((side*1.04,y+.006,z)),V((-side,0,0)),.34)[0]
            if p is None:continue
            strips.append([(p.x+side*.0003,y+dy,z) for dy in [-.0019,.0019]])
        if len(strips)>1:surface('Door reveal',strips,B,flip=side<0)
    def rail(t,d):
        z=1.394-.048*(2*t-1)**2
        return (side*(.615+.034*sin(pi*t)+.012+d*.002),.347-1.135*t,z-.01-d*.009)
    surface('Roof weatherstrip',[[rail(t,d) for d in (0,1)] for t in seq(44)],K,flip=side<0)

s.cycles.samples=6
s.render.resolution_x=1080;s.render.resolution_y=640
bpy.context.preferences.filepaths.save_version=0
s.render.filepath=str(root/'II_front.png')
bpy.ops.wm.save_as_mainfile(filepath=str(root/'source/EvoV_Series_II.blend'))
for tag,eye,target,lens in [('rear',(-4.2,-6.4,1.83),(0,-.48,.69),58),('side',(-8,0,.7),(0,0,.7),55),('front',(-5.85,7.25,1.87),(0,0,.672),67),('lamp',(-1.6,-3.6,.99),(-.51,-2,.69),80)]:
    cam=s.camera
    cam.location=eye;cam.rotation_euler=(V(target)-cam.location).to_track_quat('-Z','Y').to_euler()
    cam.data.lens=lens
    cam.data.type='ORTHO' if tag=='side' else 'PERSP'
    cam.data.ortho_scale=4.95
    s.render.filepath=str(root/('II_'+tag+'.png'))
    bpy.ops.render.render(write_still=True)

