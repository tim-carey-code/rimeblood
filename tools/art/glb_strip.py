"""Removes named animations from a binary glTF (.glb) and the binary data only they used, so none of their keys stay
in the file. Plain Python (no Blender): the art pipeline splits the Mixamo clips off a model with it
(artlib.split_mixamo; assets/art/mixamo.json), and it runs alone too:
    python3 tools/art/glb_strip.py <in.glb> <out.glb> <clip> [<clip> ...]"""
import json, struct

def strip(data: bytes, drop: set) -> bytes:
    assert data[:4] == b'glTF'
    jl = struct.unpack('<I', data[12:16])[0]
    j = json.loads(data[20:20 + jl])
    off = 20 + jl
    bl, btype = struct.unpack('<II', data[off:off + 8])
    assert btype == 0x004E4942
    bin_ = data[off + 8: off + 8 + bl]
    anims = j.get('animations', [])
    keep = [a for a in anims if a.get('name') not in drop]
    if len(keep) == len(anims):
        return data
    if keep: j['animations'] = keep
    else: j.pop('animations', None)
    # accessors still used
    used_acc = set()
    for m in j.get('meshes', []):
        for p in m['primitives']:
            used_acc.update(p['attributes'].values())
            if 'indices' in p: used_acc.add(p['indices'])
            for t in p.get('targets', []): used_acc.update(t.values())
    for s in j.get('skins', []):
        if 'inverseBindMatrices' in s: used_acc.add(s['inverseBindMatrices'])
    for a in j.get('animations', []):
        for s in a['samplers']: used_acc.update((s['input'], s['output']))
    acc_map = {old: new for new, old in enumerate(sorted(used_acc))}
    accessors = [j['accessors'][i] for i in sorted(used_acc)]
    used_bv = set()
    for a in accessors:
        if 'bufferView' in a: used_bv.add(a['bufferView'])
        sp = a.get('sparse')
        if sp: used_bv.update((sp['indices']['bufferView'], sp['values']['bufferView']))
    for im in j.get('images', []):
        if 'bufferView' in im: used_bv.add(im['bufferView'])
    bv_map, views, out = {}, [], bytearray()
    for new, old in enumerate(sorted(used_bv)):
        bv = dict(j['bufferViews'][old]); assert bv['buffer'] == 0
        while len(out) % 4: out.append(0)
        chunk = bin_[bv.get('byteOffset', 0): bv.get('byteOffset', 0) + bv['byteLength']]
        bv['byteOffset'] = len(out); out += chunk
        bv_map[old] = new; views.append(bv)
    for a in accessors:
        if 'bufferView' in a: a['bufferView'] = bv_map[a['bufferView']]
        sp = a.get('sparse')
        if sp:
            sp['indices']['bufferView'] = bv_map[sp['indices']['bufferView']]
            sp['values']['bufferView'] = bv_map[sp['values']['bufferView']]
    for im in j.get('images', []):
        if 'bufferView' in im: im['bufferView'] = bv_map[im['bufferView']]
    for m in j.get('meshes', []):
        for p in m['primitives']:
            p['attributes'] = {k: acc_map[v] for k, v in p['attributes'].items()}
            if 'indices' in p: p['indices'] = acc_map[p['indices']]
            if 'targets' in p: p['targets'] = [{k: acc_map[v] for k, v in t.items()} for t in p['targets']]
    for s in j.get('skins', []):
        if 'inverseBindMatrices' in s: s['inverseBindMatrices'] = acc_map[s['inverseBindMatrices']]
    for a in j.get('animations', []):
        for s in a['samplers']: s['input'] = acc_map[s['input']]; s['output'] = acc_map[s['output']]
    j['accessors'] = accessors; j['bufferViews'] = views
    while len(out) % 4: out.append(0)
    j['buffers'][0]['byteLength'] = len(out)
    js = json.dumps(j, separators=(',', ':')).encode()
    while len(js) % 4: js += b' '
    total = 12 + 8 + len(js) + 8 + len(out)
    return (b'glTF' + struct.pack('<II', 2, total) + struct.pack('<II', len(js), 0x4E4F534A) + js
            + struct.pack('<II', len(out), 0x004E4942) + bytes(out))


if __name__ == "__main__":
    import sys
    if len(sys.argv) < 4:
        raise SystemExit(__doc__)
    with open(sys.argv[1], "rb") as f:
        d = f.read()
    o = strip(d, set(sys.argv[3:]))
    with open(sys.argv[2], "wb") as f:
        f.write(o)
    print("%s: %d -> %d bytes" % (sys.argv[2], len(d), len(o)))
