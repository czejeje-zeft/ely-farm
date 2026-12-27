from pathlib import Path
import numpy as np,json,hashlib
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
p=Path.home()/'ely-farm-tools/pasture-a22/jacaranda_tree';g=json.loads((p/'masked.gltf').read_text());raw=np.memmap(p/g['buffers'][0]['uri'],dtype='uint8',mode='r')
def access(i):
 a=g['accessors'][i];v=g['bufferViews'][a['bufferView']];dtype={5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1'}[a['componentType']];k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']];width=np.dtype(dtype).itemsize
 return np.ndarray((a['count'],k),dtype=dtype,buffer=raw,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',k*width),width)),a
out=open(p/'precompact.bin','wb');views=[];accessors=[];offset=0
def add(a,typ,ctype,target,limits=False):
 global offset
 b=np.ascontiguousarray(a).tobytes();pad=(-len(b))%4;out.write(b);out.write(b'\0'*pad);views.append({'buffer':0,'byteOffset':offset,'byteLength':len(b),'target':target});offset+=len(b)+pad
 q={'bufferView':len(views)-1,'componentType':ctype,'type':typ,'count':len(a)}
 if limits:q.update(min=a.min(0).reshape(-1).tolist(),max=a.max(0).reshape(-1).tolist())
 accessors.append(q);return len(accessors)-1
report={}
for pr in g['meshes'][0]['primitives']:
 attrs=pr['attributes'];tri,_=access(pr['indices']);tri=tri.reshape(-1,3);P,_=access(attrs['POSITION']);original=len(tri)
 if pr['material']==2:
  # Whole connected leaf components, sampled across the full crown in 1m spatial bins.
  u=np.repeat(tri[:,0],2);v=tri[:,1:].reshape(-1);graph=coo_matrix((np.ones(len(u),dtype=np.uint8),(u,v)),shape=(len(P),len(P))).tocsr();del u,v
  count,labels=connected_components(graph,directed=False,return_labels=True);del graph
  tri_labels=labels[tri[:,0]];counts=np.bincount(tri_labels,minlength=count);population=np.bincount(labels,minlength=count);centers=np.stack([np.bincount(labels,weights=P[:,i],minlength=count)/np.maximum(population,1) for i in range(3)],1)
  rng=np.random.default_rng(202722);active=np.flatnonzero(counts>0);keep=np.zeros(count,dtype=bool)
  selected=active[rng.random(len(active))<.095];keep[selected]=True
  cells=np.floor(centers[active]/1.2).astype(int);_,first=np.unique(cells,axis=0,return_index=True);keep[active[first]]=True
  tri=tri[keep[tri_labels]];vertices=np.unique(tri);remap=np.full(len(P),-1,np.int32);remap[vertices]=np.arange(len(vertices));tri=remap[tri]
  report={'leaf_components_total':int(count),'leaf_components_retained':int(keep.sum()),'original_leaf_triangles':original,'retained_leaf_triangles':len(tri),'seed':202722};print('LEAF_COMPONENTS',report,flush=True)
 else:vertices=None
 new={}
 for key,i in attrs.items():
  ar,a=access(i);ar=ar if vertices is None else ar[vertices]
  new[key]=add(ar,a['type'],a['componentType'],34962,key=='POSITION')
 pr['attributes']=new;pr['indices']=add(tri.reshape(-1).astype('<u4'),'SCALAR',5125,34963);print('PRECOMPACT material',pr['material'],original,len(tri),flush=True)
out.close();g['accessors']=accessors;g['bufferViews']=views;g['buffers']=[{'uri':'precompact.bin','byteLength':offset}];(p/'precompact.gltf').write_text(json.dumps(g,separators=(',',':')),encoding='utf-8');(p/'precompact-report.json').write_text(json.dumps(report,indent=2),encoding='utf-8')
