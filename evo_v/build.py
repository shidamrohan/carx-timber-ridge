"""Blender 5.3 background generator. Coordinates: left, aft, up in metres."""
import bpy, bmesh, sys, os, json
from math import *
from mathutils import Vector as V, Matrix
from collections import defaultdict
root=os.path.dirname(os.path.abspath(__file__))
os.chdir(root)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
mats={}
def material(name,hexval,rough,metal=0,coat=0,alpha=1):
    m=bpy.data.materials.new(name);m.use_nodes=True
    b=m.node_tree.nodes.get("Principled BSDF")
    col=tuple((v/255)**2.2 for v in bytes.fromhex(hexval))
    for key,val in [('Base Color',(*col,1)),('Roughness',rough),('Metallic',metal),('Coat Weight',coat),('Coat Roughness',.09),('Alpha',alpha)]:
        b.inputs[key].default_value=val
    if alpha<1:m.surface_render_method='BLENDED'
    mats[name]=m
    return name
P=material('Rally red pearl','c20d20',.225,.46,1)
K=material('Satin ABS','17191e',.43)
B=material('Intake black','08090b',.69)
F=material('Charcoal fabric','383a41',.89)
T=material('Tread rubber','202124',.78)
S=material('Polished chrome','dbe3ed',.14,.95)
A=material('Cast alloy','b8bcc3',.32,.78)
W=material('Enamel white','eeeae4',.24,.23,.64)
R=material('Ruby reflector','b2091c',.19,.3,.88)
O=material('Amber','f5820d',.21,.24,.7)
G=material('Solar glass','344759',.08,.32,.95,.57)
L=material('Clear optics','7f959f',.09,.12,.6,.078)
D=material('Disc steel','686974',.41,.84)
X,Y,Z=V((1,0,0)),V((0,1,0)),V((0,0,1))
def sat(x):return max(0,min(1,x))
def ease(x):
    t=sat(x);return t*t*(3-2*t)
def mix(a,b,t):return a+(b-a)*t
def n(a,b,c):return (a,b,c)[lod]
def group(name='Shell',p=(0,0,0)):
    global part
    # After Y-up conversion the negative X side is vehicle left.
    if name.startswith(('Wheel_', 'Caliper_', 'Door_')):
        name=name[:-1]+('L' if name.endswith('R') else 'R')
    part=name
    pivots.setdefault(name,V(p))

def grid(mat,rows,out=None,wrap=False):
    # Parameterised quad patches. Each patch is one UV island, cut at the inner seam.
    rows=[[V(x) for x in r] for r in rows];h=len(rows);w=len(rows[0])
    if out is not None:
        i=(h-1)//2;j=(w-1)//2
        if (rows[i][j+1]-rows[i][j]).cross(rows[i+1][j]-rows[i][j]).dot(out)<0:
            rows=[r[::-1] for r in rows]
    vs,fs,ms,charts=parts[part]
    first=len(vs);width=w-int(wrap)
    u=[0.];v=[0.]
    for j in range(1,w):u.append(u[-1]+max(.00002,sum((r[j]-r[j-1]).length for r in rows)/h))
    for i in range(1,h):v.append(v[-1]+max(.00002,sum((a-b).length for a,b in zip(rows[i],rows[i-1]))/w))
    for r in rows:vs.extend(r[:width])
    coords=[]
    for i in range(h-1):
        for j in range(w-1):
            k=first+i*width+j;q=first+i*width+(j+1)%width
            fs.append((k,q,q+width,k+width));ms.append(mat)
            coords.extend(((u[j],v[i]),(u[j+1],v[i]),(u[j+1],v[i+1]),(u[j],v[i+1])))
    charts.append([u[-1],v[-1],coords])

def patch(mat,nu,nv,fn,out):
    grid(mat,[[fn(j/nu,i/nv) for j in range(nu+1)] for i in range(nv+1)],out)

def tube(mat,points,r,seg=None):
    if not seg:seg=n(8,6,4)
    pts=list(map(V,points));rings=[]
    up=(pts[1]-pts[0]).orthogonal().normalized()
    for i,p in enumerate(pts):
        d=(pts[min(i+1,len(pts)-1)]-pts[max(0,i-1)]).normalized()
        side=d.cross(up).normalized();up=side.cross(d)
        rings.append([p+r*(up*cos(t*tau/seg)+side*sin(t*tau/seg)) for t in range(seg+1)])
    grid(mat,rings,wrap=True)

def lathe(mat,p,axis,profile,seg=None):
    if not seg:seg=n(40,24,12)
    a=axis.normalized();b=a.orthogonal().normalized();c=a.cross(b)
    dirs=[b*cos(t*tau/seg)+c*sin(t*tau/seg) for t in range(seg+1)]
    grid(mat,[[V(p)+a*z+d*r for d in dirs] for z,r in profile],wrap=True)
def disc(mat,p,axis,r,depth,seg=None):
    lathe(mat,p,axis,[(-depth,r*.92),(-depth*.85,r),(0,r),(.0003,r*.82),(.0003,.0006)],seg)

def rounded(mat,p,size,r,rot=None,steps=None):
    # Six filleted patches with a common curvature radius.
    half=V(size)*.5;r=min(r,min(half)*.98)
    inner=half-V((r,)*3)
    axes=[X,Y,Z];rot=rot or Matrix.Identity(3)
    sub=steps or n(2,1,1)
    for i in range(3):
        a,b,c=axes[i],axes[(i+1)%3],axes[(i+2)%3]
        def ticks(v):
            m=inner.dot(v)
            return [-m-r*j/sub for j in range(sub,-1,-1)]+[m+r*j/sub for j in range(sub+1)]
        for s in (-1,1):
            rows=[]
            for v in ticks(c):
                row=[]
                for u in ticks(b):
                    q=a*(half[i]*s)+b*u+c*v
                    k=V(max(-l,min(l,t)) for t,l in zip(q,inner))
                    row.append(V(p)+rot@(k+(q-k).normalized()*r))
                rows.append(row)
            grid(mat,rows,rot@(a*s))
def rot(a,axis='X'):return Matrix.Rotation(a,3,axis)
def line(mat,p,q,r=.003):tube(mat,[p,q],r,n(6,5,4))
def seq(a,b,k):return [mix(a,b,i/k) for i in range(k+1)]

def edge(y):
    return .898+.054*ease((y+.78)/2.26)-.173*ease((-y-.86)/1.45)-.061*ease((y-1.81)/.42)
def base(y):
    d=abs(abs(y)-1.255)
    return .171 if d>.351 else .316+sqrt(max(0,.351**2-d*d))
def width(y,z):
    d=abs(abs(y)-1.255);rad=hypot(d,max(z-.316,0))
    shoulder=.017*exp(-((z-(edge(y)-.139))/.062)**2)
    sides=.804+.026*sin(sat((z-.16)/.86)*pi)
    arch=.025*(1-ease((d-.29)/.36))+.036*(1-ease((rad-.366)/.108))
    skirt=.046*(1-ease((z-.185)/.102))
    corner=.145*(1-sqrt(max(0,1-sat((abs(y)-1.893)/.202)**2)))
    return min(.885,sides+shoulder+arch+skirt-.069*ease((z-edge(y)+.09)/.09))-corner
def point(s,y,z):return V((s*width(y,z),y,z))
def cut(s,y,u):
    low=base(y)
    return point(s,y,mix(low,edge(y),u))
def deck(s,y,u):
    z=edge(y);w=width(y,z)
    return V((s*w*u,y,z+.034*(1-u*u)+.012*exp(-((u-.63)/.109)**2)*ease((-y-.9)/.34)))
def panels():
    group()
    rounded(B,(0,0,.249),(1.27,3.99,.164),.066)
    # Inner tubs and bulkheads keep the road hidden with the lids raised.
    for y in [-1.46,1.79]:
        rounded(K,(0,y,.472),(1.223,1.11 if y<0 else .581,.213),.048)
        for s in [-1,1]:
            rounded(K,(s*.591,y,.647),(.079,1.1 if y<0 else .551,.193),.038)
    rounded(B,(0,-.881,.696),(1.46,.064,.419),.03)
    rounded(K,(0,1.49,.712),(1.46,.095,.383),.036)
    if lod<2:
        rounded(D,(0,-1.45,.631),(.636,.44,.129),.058)
        rounded(P,(0,-1.441,.727),(.568,.281,.098),.04)
        for i in range(4):disc(K,(i*.125-.193,-1.44,.78),Z,.025,.012,12)
        for x in [-.45,.45]:
            rounded(K,(x,-1.3,.657),(.16,.345,.137),.042)
            tube(A,[(x,-1.417,.703),(x,-1.645,.718),(.61*x,-1.737,.694),(.34*x,-1.737,.633)],.035)
    for s in [-1,1]:
        rounded(K,(s*.74,0,.343),(.118,1.695,.301),.042)
        rounded(K,(s*.759,.147,.605),(.074,.07,.57),.029)
    for s,l in [(-1,'L'),(1,'R')]:
        sections=[(-2.095,-.813,'Shell'),(-.808,.129,'Door_F'+l),(.134,1.025,'Door_R'+l),(1.03,2.095,'Shell')]
        for a,b,name in sections:
            group(name,(s*.795,a,.668) if name!='Shell' else (0,0,0))
            ys=seq(a,b,n(34,17,8))
            for yc in [-1.255,1.255]:
                ys+=[yc+.351*cos(t) for t in seq(0,pi,n(32,19,10)) if a<yc+.351*cos(t)<b]
                ys+=[yc+v for v in [-.353,.353] if a<yc+v<b]
            ys=sorted(set(ys))
            levels=seq(0,1,n(23,12,6))
            grid(P,[[cut(s,y,t) for y in ys] for t in levels],X*s)
            for y in [a,b]:
                grid(P,[[cut(s,y,t)-X*s*d for t in levels] for d in (0,.018)],Y*(-1 if y==a else 1))
            grid(K,[[cut(s,y,0)-X*s*d for y in ys] for d in (0,.25)],-Z)
            if name=='Shell':
                if b<0:
                    patch(P,n(7,4,2),n(24,12,6),lambda u,t:deck(s,mix(a,b,t),mix(.826,1,u)),Z)
                else:
                    patch(P,n(7,4,2),n(24,12,6),lambda u,t:deck(s,mix(a,b,t),mix(.782,1,u)),Z)
            else:
                grid(P,[[cut(s,y,1)-X*s*d for y in ys] for d in (0,.057)],Z)
                z=edge(b-.13)-.094
                rounded(K,(s*.838,b-.128,z),(.024,.158,.045),.011)
                rounded(P,(s*.854,b-.128,z+.006),(.031,.144,.03),.014)
                rounded(F,(s*.764,(a+b)*.5,.665),(.055,b-a-.035,.418),.025)
                rounded(K,(s*.719,(a+b)*.5,.674),(.084,.396,.056),.026)
        group()
        for y in [-.81,.131,1.027]:
            tube(B,[point(s,y,z)-X*s*.006 for z in seq(base(y),edge(y),15)],.007,6)
        for yc in (-1.255,1.255):
            arc=seq(0,pi,n(40,24,12))
            grid(P,[[point(s,yc+r*cos(t),.316+r*sin(t))+s*X*offset for t in arc] for r,offset in [(.345,-.01),(.347,.001),(.355,.002),(.366,0)]],X*s)
        tube(K,[(s*.855,y,.165) for y in [-.894,-.843,.842,.894]],.016)
    for name,a,b,w in [('Bonnet',-2.095,-.85,.821),('Boot',1.554,2.095,.776)]:
        group(name,(0,b if a<0 else a,edge(b if a<0 else a)))
        patch(P,n(46,24,12),n(24,14,7),lambda u,v:deck(1,mix(a,b,v),(u*2-1)*w),Z)
        for s in (-1,1):
            grid(P,[[deck(s,y,w)-Z*h for y in seq(a,b,16)] for h in (0,.024)],s*X)
        grid(K,[[deck(1,y,u)-Z*.023 for u in seq(-w,w,16)] for y in seq(a,b,6)],-Z)
        for y in [a,b]:
            e=-1 if y==a else 1
            profile=[(0,0),(.009,.003),(.014,.011),(.014,.037),(.01,.043)] if abs(y)>2 else [(0,0),(0,.026)]
            grid(P,[[deck(1,y,u)-Z*h+Y*e*d for u in seq(-w,w,n(46,24,12))] for d,h in profile],Y*e)
        if a<0:
            for s in [-1,1]:
                rounded(B,(s*.173,-1.521,.853),(.277,.251,.028),.013,rot(.184))
                for i in range(5):
                    rounded(P,(s*.173,-1.622+i*.048,.849+i*.009),(.269,.016,.016),.007,rot(.32),1)


def cabin():
    group()
    def roof(u,v):
        return V((u*(.597+.034*sin(pi*v)),-.347+1.135*v,1.415-.033*u*u-.048*(2*v-1)**2))
    patch(P,n(28,14,8),n(22,12,6),lambda u,v:roof(2*u-1,v),Z)
    for end in [-1,1]:
        rear=end>0
        def screen(u,v):
            t=2*u-1
            k=roof(t,int(rear))
            a=V((.765*t,(1.452 if rear else -.887)+end*.104*(1-t*t),(.947 if rear else .898)+.023*(1-t*t)))
            return mix(a,k,v)+Y*end*.026*sin(pi*v)
        patch(G,n(30,16,9),n(13,7,4),screen,Y*end+Z)
        group()
        for v in (0,1):tube(K,[screen(u,v) for u in seq(0,1,n(22,12,7))],.012)
        for u in (0,1):tube(P,[screen(u,v) for v in seq(0,1,12)],.039)
        if not rear:
            for u in [.055,.477]:
                tube(K,[screen(x,.075)+Z*.008 for x in seq(u,u+.388,9)],.008)
                line(K,screen(u+.03,.025),screen(u+.221,.075)+Z*.008,.009)
        else:
            if lod==0:
                for i in range(9):tube(D,[screen(u,.1+i*.075)-Z*.004 for u in seq(.065,.935,13)],.001,4)
    for s,l in [(-1,'L'),(1,'R')]:
        def win(u,v):
            top=roof(s,u)
            y=mix(-.887,1.452,u)
            return mix(V((s*.765,y,edge(y))),top,v)+s*X*.017*sin(pi*v)
        group()
        tube(P,[roof(s,u) for u in seq(0,1,17)],.033)
        tube(K,[win(.445,v) for v in seq(0,1,8)],.039)
        for front,a,b in [(True,0,.441),(False,.452,.926)]:
            group('Door_'+('F' if front else 'R')+l)
            patch(G,n(16,9,4),n(10,6,3),lambda u,v:win(mix(a,b,u),v),s*X)
            for u in [a,b]:
                tube(K,[win(u,v) for v in seq(0,1,10)],.018)
            for v in [0,.974]:tube(K,[win(u,v) for u in seq(a,b,13)],.013)
            if front:
                line(K,win(.075,.082),V((s*.908,-.674,1.005)),.022)
                rounded(P,(s*.932,-.702,1.025),(.198,.112,.103),.049,rot(-s*.18,'Z'))
                rounded(S,(s*.934,-.652,1.026),(.168,.012,.076),.005,rot(-s*.18,'Z'))
            else:
                tube(K,[win(.822,v) for v in seq(0,1,9)],.009)
        group()
        patch(P,6,9,lambda u,v:win(mix(.925,1,u),v),s*X)
        rounded(F,(s*.369,.002,.509),(.502,.519,.147),.066,rot(-.08))
        rounded(F,(s*.369,.211,.846),(.455,.151,.672),.072,rot(-.214))
        rounded(K,(s*.369,.302,1.185),(.268,.136,.181),.06,rot(-.18))
        if lod<2:
            for j in [-1,1]:
                rounded(K,(s*.369+.196*j,.143,.824),(.103,.179,.538),.05,rot(-.214))
                rounded(K,(s*.369+.202*j,-.022,.561),(.095,.465,.126),.044)
            for h in [.68,.755,.83,.905]:
                line(K,(s*.369-.139,.059+.21*(h-.68),h),(s*.369+.139,.059+.21*(h-.68),h),.002)
            line(K,win(.444,.76)-s*X*.044,(s*.61,.183,.363),.015)
            rounded(K,(s*.369,.931,1.036),(.245,.148,.182),.059)
    group()
    rounded(K,(0,0,.316),(1.49,1.95,.095),.043)
    rounded(F,(0,.698,.498),(1.387,.436,.17),.08)
    rounded(F,(0,.951,.744),(1.441,.158,.468),.073,rot(-.19))
    rounded(K,(0,1.275,.889),(1.513,.656,.111),.042)
    rounded(K,(0,-.672,.788),(1.473,.481,.265),.112)
    rounded(K,(0,-.409,.676),(.329,.211,.394),.057)
    rounded(K,(0,.076,.526),(.21,.816,.214),.059)
    rounded(K,(-.36,-.519,.948),(.443,.227,.179),.084)
    rounded(K,(0,-.369,1.258),(.221,.041,.064),.02)
    rounded(S,(0,-.346,1.258),(.204,.008,.051),.003)
    line(K,(0,-.346,1.263),(0,-.276,1.365),.009)
    line(A,(0,-.141,.602),(0,-.124,.77),.012)
    rounded(K,(0,-.124,.783),(.053,.061,.068),.025)
    line(K,(-.078,.243,.573),(-.078,-.014,.668),.016)
    if lod<2:
        for x in [-.605,-.073,.073,.62]:
            rounded(B,(x,-.424,.853),(.125,.019,.065),.009,steps=1)
            for j in range(4):line(D,(x-.054,-.41,.832+j*.013),(x+.054,-.41,.832+j*.013),.003)
        for x in [-.092,0,.092]:disc(D,(x,-.289,.718),Y,.031,.019,18)
        rounded(B,(0,-.301,.62),(.251,.019,.08),.009)
        for x in [-.274,-.446]:
            disc(B,(x,-.394,.96),Y,.077,.022)
            for j in range(15):
                v=V((sin(j*.32-.67),0,cos(j*.32-.67)))
                line(W,V((x,-.39,.96))+v*.057,V((x,-.39,.96))+v*.065,.002)
            line(R,(x,-.38,.96),(x-.04,-.38,.982),.003)
        for x in [-.218,-.344,-.465]:
            line(D,(x,-.506,.518),(x,-.413,.408),.009)
            rounded(T,(x,-.402,.407),(.059,.021,.067),.01)
    p=V((-.36,-.226,.945));group('Steering',p)
    tube(K,[p+V((.162*cos(t),-.043*sin(t),.162*sin(t))) for t in seq(0,tau,n(48,28,16))],.017)
    disc(K,p,Y,.057,.093)
    for d in [X,-X,-Z]:line(K,p,p+d*.154,.017)
    group()

def plate(e,y,z):
    if lod==2:return
    paths={'T':['061626','1610'],'R':['00061625231303','1320'],'0':['0006262000'],'5':['260603232000'],'E':['26060020','0323'],'V':['061026'],'O':['0006262000']}
    for i,ch in enumerate('TR 05 EVO'):
        for path in paths.get(ch,[]):
            pts=[(-e*((i-4)*.043+(int(a)-1)*.013),y,z+(int(b)-3)*.011) for a,b in zip(path[::2],path[1::2])]
            for a,b in zip(pts,pts[1:]):line(B,a,b,.0046)

def ends():
    group()
    for e in [-1,1]:
        front=e<0
        y=e*2.095
        def skin(u,v):
            z=mix(.171,edge(y),v)
            d=(.077 if front else .069)*(1-ease((z-.466)/.081))
            if front:d-=.056*ease((z-.516)/.039)*(1-ease((z-.68)/.047))
            return ((u*2-1)*width(y,z),y+e*d*(1-abs(2*u-1)**15),z)
        patch(P,n(44,22,12),n(28,16,9),skin,e*Y)
        # Crown of the nose and tail, where the transverse skin meets the deck.
        w=.821 if front else .776
        for side in (-1,1):
            patch(P,6,2,lambda u,v:deck(side,y,mix(w,1,u))-Z*(1-v)*.036,Y*e)
        for s in [-1,1]:
            if front:
                rounded(K,(s*.533,-2.054,.616),(.343,.042,.138),.02)
                for j in [-1,1]:
                    p=(s*(.505+j*.067),-2.08,.619)
                    disc(S,p,-Y,.054,.019)
                    disc(A,V(p)-Y*.004,-Y,.038,.008)
                    disc(W,V(p)-Y*.009,-Y,.022,.008)
                rounded(O,(s*.664,-2.077,.616),(.057,.024,.102),.011)
                rounded(L,(s*.533,-2.094,.619),(.341,.009,.134),.004)
                fog=V((s*.528,-2.171,.335))
                lathe(K,fog,-Y,[(-.067,.105),(.002,.119),(.013,.113),(.014,.098),(.003,.094)])
                lathe(S,fog,-Y,[(.009,.099),(.011,.089),(.006,.076),(.003,.051),(.002,.018)])
                disc(W,fog-Y*.01,-Y,.022,.028)
                lathe(L,fog,-Y,[(.011,.096),(.014,.078),(.016,.047),(.017,.0006)])
                rounded(B,(s*.687,-2.107,.339),(.081,.024,.21),.011)
                tube(K,[(s*x,-2.172+.077*(x/.713)**15,.178) for x in seq(.413,.69,12)],.01)
                rounded(O,(s*.86,-.992,.76),(.021,.066,.032),.01)
            else:
                rounded(R,(s*.489,2.104,.679),(.414,.039,.214),.018)
                rounded(R,(s*.741,2.038,.675),(.088,.149,.197),.042,rot(s*.41,'Z'))
                rounded(O,(s*.599,2.127,.674),(.166,.012,.051),.005)
                rounded(W,(s*.411,2.127,.674),(.186,.01,.051),.004)
                rounded(L,(s*.489,2.135,.68),(.409,.007,.209),.003)
                if lod==0:
                    for j in range(18):line(R,(s*(.312+j*.021),2.132,.591),(s*(.312+j*.021),2.132,.768),.0013)
                rounded(R,(s*.55,2.163,.273),(.123,.011,.031),.005)
    rounded(B,(0,-2.047,.62),(.677,.023,.141),.011)
    rounded(B,(0,-2.165,.335),(.787,.019,.256),.009)
    for j in range(n(16,10,5)):line(D,(-.361,-2.175,.222+j*.213/n(16,10,5)),(.361,-2.175,.222+j*.213/n(16,10,5)),.004)
    if lod<2:
        for j in range(-15,16):
            for s in [-1,1]:line(D,(j*.018,-2.067,.565),(j*.018+s*.046,-2.067,.676),.0017)
    rounded(W,(0,-2.17,.485),(.439,.01,.099),.004)
    plate(-1,-2.176,.485)
    for j in range(3):
        v=V((sin(j*tau/3),0,cos(j*tau/3)))
        line(S,(0,-2.081,.619),V((0,-2.081,.619))+v*.045,.01)
    lathe(S,(-.544,2.175,.185),Y,[(-.295,.06),(-.009,.066),(0,.063),(0,.057),(-.079,.056)])
    disc(B,(-.544,2.123,.185),Y,.056,.01)
    rounded(K,(0,2.161,.214),(.922,.022,.041),.01)
    group('Boot')
    rounded(P,(0,2.097,.844),(1.072,.038,.132),.017)
    rounded(K,(0,2.104,.659),(.513,.026,.199),.012)
    rounded(O,(0,2.121,.658),(.431,.009,.12),.004)
    plate(1,2.127,.658)

    rounded(R,(0,2.127,.839),(.341,.012,.022),.005)
    for s in [-1,1]:
        rounded(P,(s*.664,1.957,.944),(.101,.308,.058),.026,rot(-.098))
        rounded(P,(s*.664,2.004,1.076),(.049,.143,.305),.024,rot(-.392))
        rounded(P,(s*.664,2.058,1.204),(.053,.149,.135),.026,rot(.227))
    patch(P,n(16,8,4),n(24,16,8),lambda u,v:((2*u-1)*.673,2.042-.091*cos(v*tau),1.226+.015*sin(v*tau)+.01*cos(v*tau)-.006*sin(u*pi)),Z)
    group()


def wheels():
    for s,l in [(-1,'L'),(1,'R')]:
        for axle,y in [('F',-1.255),('R',1.255)]:
            p=V((s*(.755 if y<0 else .7525),y,.317))
            a=X*s
            group('Wheel_'+axle+l,p)
            lathe(T,p,a,[(-.092,.216),(-.108,.228),(-.114,.254),(-.112,.288),(-.101,.309),(-.091,.315),(.091,.315),(.101,.309),(.112,.288),(.114,.254),(.108,.228),(.092,.216)],n(68,44,22))
            if lod==0:
                for i in range(64):
                    for sign in [-1,1]:
                        m=rot(i*tau/64)
                        def tread(u,v):
                            t=i*tau/64+u*.076+v*.073
                            return p+V((sign*(.004+.091*v),.317*cos(t),.317*sin(t)))
                        patch(B,1,2,tread,m@Y)
                        for u in [0,1]:
                            grid(T,[[p+(tread(u,v)-p)*scale for v in [0,.5,1]] for scale in [.987,1.]])
                for r in [.243,.277]:
                    lathe(B,p,a,[(.112,r-.002),(.115,r),(.112,r+.002)],60)
            lathe(W,p,a,[(-.094,.216),(.108,.219),(.114,.215),(.115,.204),(.101,.201),(-.094,.202)],n(56,32,16))
            disc(D,p+a*.078,a,.154,.021,n(56,32,16))
            disc(A,p+a*.081,a,.079,.02)
            if lod==0:
                for i in range(25):
                    d=rot(i*tau/25)@Z
                    disc(B,p+a*.079+d*.14,a,.004,.002,6)
            for i in range(10):
                r=rot(i*tau/10)
                rounded(W,p+a*.102+r@Z*.133,(.022,.029,.167),.009,r@rot(s*.061,'Y'),n(2,1,1))
                if i%2==0 and lod<2:disc(S,p+a*.118+r@Z*.041,a,.009,.015,6)
            disc(W,p+a*.111,a,.059,.025)
            disc(K,p+a*.116,a,.023,.008)
            group('Caliper_'+axle+l,p)
            rounded(P,p+a*.083+Y*.137,(.027,.059,.136),.012)
    group()

def output():
    # Lay out charts in proportion to surface lengths. No sharing between parts.
    charts=[c for vs,fs,ms,cs in parts.values() for c in cs]
    gap=.004
    side=sqrt(sum((w+gap)*(h+gap) for w,h,_ in charts))*1.05
    x=y=rh=0
    for c in sorted(charts,key=lambda it:-it[1]):
        w,h,uv=c
        if x+w+gap>side:x=0;y+=rh;rh=0
        c.extend([x+gap/2,y+gap/2])
        x+=w+gap;rh=max(rh,h+gap)
    size=max(side,y+rh)
    for name,(vs,fs,ms,cs) in parts.items():
        pivot=pivots[name]
        def blender(v):return (-v.x,-v.y,v.z)
        mesh=bpy.data.meshes.new(name)
        mesh.from_pydata([blender(v-pivot) for v in vs],[],fs)
        obj=bpy.data.objects.new(name,mesh);scene.collection.objects.link(obj)
        obj.location=blender(pivot)
        types=list(dict.fromkeys(ms))
        for mat in types:mesh.materials.append(mats[mat])
        mesh.polygons.foreach_set('material_index',[types.index(m) for m in ms])
        mesh.polygons.foreach_set('use_smooth',[True]*len(fs))
        layer=mesh.uv_layers.new()
        layer.data.foreach_set('uv',[val for w,h,uv,a,b in cs for u,v in uv for val in ((a+u)/size,(b+v)/size)])
        bm=bmesh.new()
        bm.from_mesh(mesh)
        bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=.000002)
        bm.to_mesh(mesh)
        bm.free()
        mesh.update()
        if mesh.validate():raise RuntimeError('Invalid mesh '+name)
    print('Geometry',lod,sum(len(t[1])*2 for t in parts.values()),{k:len(v[1])*2 for k,v in parts.items()},flush=True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(root,'EvoV_LOD%d.glb'%lod),export_format='GLB',export_texcoords=True,export_normals=True,export_yup=True,export_materials='EXPORT',export_cameras=False,export_lights=False)
for lod in (2,1,0):
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False)
    parts=defaultdict(lambda:([],[],[],[]));pivots={}
    panels();cabin();ends();wheels();output()
os.makedirs('source',exist_ok=True)
open('source/.gdignore','a').close()
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(root,'source','EvoV.blend'),check_existing=False)



