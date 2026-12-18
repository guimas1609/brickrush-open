"""Original stone garment mesh, using an implicit union and surface nets.

Only numpy is required. Regenerate with the bundled Python runtime.
No downloaded geometry, external model, or runtime Python dependency.
"""
from pathlib import Path
import numpy as np

STEP = .17
ORIGIN = np.array([-28., 77.5, -6.8], dtype=np.float32)
SHAPE = (331, 253, 81)


def smooth_union(a, b, radius):
    h = np.maximum(radius - np.abs(a-b), 0.) / radius
    return np.minimum(a, b) - h*h*radius*.25


def field(x, y, z):
    width = np.interp(y, [78.3, 88, 99, 107, 111.5, 113.5, 115.8, 117.0, 119.8],
                      [7.5, 7.05, 6.8, 7.5, 8.7, 8.5, 2.9, 1.72, 1.55])
    depth = np.interp(y, [78.3, 95, 107, 113, 116, 119.8],
                      [3.6, 3.45, 3.6, 3.7, 2.3, 1.43])
    upper_fade = np.clip((115-y)/9, 0, 1)
    front = np.clip(z/.8, 0, 1)
    # Pleats vary in depth and spacing, keeping a substantial stone silhouette.
    pleats = (.32*np.cos(x*2.05 + .07*(y-78))
              + .10*np.cos(x*3.85 - .035*y)) * upper_fade
    drape_line = 105.8 + .115*x*x
    drape = .48*np.exp(-((y-drape_line)/.85)**2)
    drape += .18*np.exp(-((y-drape_line-1.20)/.50)**2)
    drape *= np.clip((9-np.abs(x))/1.0, 0, 1)
    # Long mantle falling diagonally from the left shoulder towards the right hip.
    diagonal = 101.5 + 1.65*x
    mantle = .43*np.exp(-((y-diagonal)/.65)**2)*np.clip((108-y)/8, 0, 1)
    zz = z-front*(pleats+drape+mantle)
    torso = (np.sqrt((x/width)**2+(zz/depth)**2)-1)*np.minimum(width, depth)
    torso = np.maximum(torso, np.maximum(78.3-y, y-119.8))

    t = np.clip((np.abs(x)-5.6)/21.1, 0, 1)
    top = 114.6-.45*t
    bottom = 100.4+11.1*t**1.15
    cy, ry = (top+bottom)/2, (top-bottom)/2
    rz = 3.35*(1-t)+.90*t
    folds = (.19*np.cos((y-108)*1.1+np.abs(x)*.62)
             + .07*np.cos(y*2.3-np.abs(x)*.7)) * np.sin(t*np.pi)
    sz = z-front*folds
    # Slightly squared cuffs and softer, weighty inner sleeves.
    n = 2.65
    sleeve = ((np.abs((y-cy)/ry)**n+np.abs(sz/rz)**n)**(1/n)-1)*np.minimum(ry,rz)
    sleeve = np.maximum(sleeve, np.maximum(5.6-np.abs(x), np.abs(x)-26.7))
    return smooth_union(torso, sleeve, 1.35).astype(np.float32)


def build():
    axes = [ORIGIN[i]+np.arange(SHAPE[i], dtype=np.float32)*STEP for i in range(3)]
    volume = field(axes[0][:, None, None], axes[1][None, :, None], axes[2][None, None, :])
    dims = np.array(volume.shape)-1
    corners = np.array([[0,0,0],[0,0,1],[0,1,0],[0,1,1],
                        [1,0,0],[1,0,1],[1,1,0],[1,1,1]], dtype=np.int32)
    edges = [(a,b) for a in range(8) for b in range(a+1,8)
             if np.sum(np.abs(corners[a]-corners[b])) == 1]
    values = [volume[c[0]:c[0]+dims[0],c[1]:c[1]+dims[1],c[2]:c[2]+dims[2]] for c in corners]
    low = np.minimum.reduce(values)
    high = np.maximum.reduce(values)
    active = (low < 0) & (high >= 0)
    cells = np.stack(np.nonzero(active), axis=1)
    ids = np.full(tuple(dims), -1, dtype=np.int32)
    ids[active] = np.arange(len(cells), dtype=np.int32)
    samples = np.array([v[active] for v in values])
    positions = np.zeros((len(cells),3), dtype=np.float32)
    counts = np.zeros(len(cells), dtype=np.float32)
    for a,b in edges:
        crossing = (samples[a] < 0) != (samples[b] < 0)
        f = samples[a,crossing]/(samples[a,crossing]-samples[b,crossing])
        positions[crossing] += corners[a]+f[:,None]*(corners[b]-corners[a])
        counts[crossing] += 1
    positions = ORIGIN+(cells+positions/counts[:,None])*STEP

    normals = []
    for axis in range(3):
        delta = np.zeros(3); delta[axis] = .018
        plus,minus = positions+delta,positions-delta
        normals.append(field(*plus.T)-field(*minus.T))
    normals = np.stack(normals,axis=1)
    normals /= np.maximum(np.linalg.norm(normals,axis=1)[:,None],1e-9)

    faces=[]
    # A quad joins four active cells around every sign-changing primal edge.
    for axis in range(3):
        sa=[slice(None)]*3; sb=list(sa)
        sa[axis]=slice(0,-1); sb[axis]=slice(1,None)
        crossing=(volume[tuple(sa)]<0)!=(volume[tuple(sb)]<0)
        coords=np.stack(np.nonzero(crossing),axis=1)
        others=[i for i in range(3) if i!=axis]
        valid=np.ones(len(coords),dtype=bool)
        for other in others:
            valid &= (coords[:,other]>0)&(coords[:,other]<dims[other])
        valid &= coords[:,axis]<dims[axis]
        coords=coords[valid]
        around=[]
        for da,db in [(0,0),(-1,0),(-1,-1),(0,-1)]:
            cell=coords.copy();cell[:,others[0]]+=da;cell[:,others[1]]+=db
            around.append(ids[tuple(cell.T)])
        quads=np.stack(around,axis=1)
        quads=quads[np.all(quads>=0,axis=1)]
        triangles=np.concatenate([quads[:,[0,1,2]],quads[:,[0,2,3]]])
        a,b,c=positions[triangles[:,0]],positions[triangles[:,1]],positions[triangles[:,2]]
        reverse=np.sum(np.cross(b-a,c-a)*normals[triangles[:,0]],axis=1)<0
        triangles[reverse]=triangles[reverse][:,[0,2,1]]
        faces.append(triangles)
    faces=np.concatenate(faces)
    destination=Path(__file__).resolve().parents[2]/'assets/models/cristo/sculpted_garment.obj'
    with destination.open('w',newline='\n') as out:
        out.write('# Original implicit stone sculpture, generated by sculpt_cristo.py\no UnifiedStoneGarment\n')
        for p in positions: out.write('v %.6f %.6f %.6f\n'%tuple(p))
        for n in normals: out.write('vn %.6f %.6f %.6f\n'%tuple(n))
        for tri in faces+1: out.write('f %d//%d %d//%d %d//%d\n'%tuple(np.repeat(tri,2)))
    print(f'{destination}: {len(positions)} vertices, {len(faces)} triangles')


if __name__=='__main__': build()
