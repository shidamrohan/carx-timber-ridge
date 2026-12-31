import json,struct,math,pathlib,collections
root=pathlib.Path(__file__).parent
def check(level):
    data=(root/f'EvoV_LOD{level}.glb').read_bytes()
    length=struct.unpack_from('<I',data,12)[0]
    doc=json.loads(data[20:20+length])
    def access(idx):
        a=doc['accessors'][idx];b=doc['bufferViews'][a['bufferView']]
        fmt='<'+{5123:'H',5125:'I',5126:'f',5121:'B'}[a['componentType']]*{'VEC2':2,'VEC3':3,'SCALAR':1}[a['type']]
        offset=28+length+b.get('byteOffset',0)+a.get('byteOffset',0)
        return list(struct.iter_unpack(fmt,data[offset:offset+a['count']*struct.calcsize(fmt)]))
    half_width=0;pivots={};counts=collections.Counter();lo=[100]*3;hi=[-100]*3
    for node in doc['nodes']:
        if 'mesh' not in node:continue
        name=node['name'];p=node.get('translation',[0,0,0])
        pivots[name]=[round(x,5) for x in p]
        for prim in doc['meshes'][node['mesh']]['primitives']:
            attr=prim['attributes']
            pts=access(attr['POSITION']);uv=access(attr['TEXCOORD_0']);norm=access(attr['NORMAL'])
            assert len(pts)==len(uv)==len(norm)
            assert all(0<=x<=1 and 0<=y<=1 for x,y in uv)
            if name=='Shell':half_width=max(half_width,max(abs(q[0]) for q in pts))
            for q in pts:
                for i,x in enumerate(q):
                    assert math.isfinite(x)
                    lo[i]=min(lo[i],x+p[i]);hi[i]=max(hi[i],x+p[i])
            idx=[i[0] for i in access(prim['indices'])]
            counts['triangles']+=len(idx)//3
            for i in range(0,len(idx),3):
                a,b,c=idx[i:i+3]
                u,v=uv[a];x,y=uv[b];w,h=uv[c]
                if (x-u)*(h-v)==(w-u)*(y-v):counts['collapsed_uv']+=1
                if math.dist(pts[a],pts[b])<1e-8 or math.dist(pts[a],pts[c])<1e-8 or math.dist(pts[b],pts[c])<1e-8:counts['collapsed']+=1
    print(level,counts,pivots.keys())
    assert not counts['collapsed'] and not counts['collapsed_uv']
    return dict(level=level,shell_width=round(2*half_width,5),counts=counts,dimensions_including_mirrors_xyz=[round(b-a,5) for a,b in zip(lo,hi)],pivots=pivots,materials=[m['name'] for m in doc['materials']])
report=[check(i) for i in range(3)]
assert report[0]['pivots']==report[1]['pivots']==report[2]['pivots']
assert 100000<=report[0]['counts']['triangles']<=150000
(root/'inspection.json').write_text(json.dumps(report,indent=2))
print(report[0]['dimensions_including_mirrors_xyz'])

