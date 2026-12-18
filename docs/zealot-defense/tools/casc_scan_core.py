"""Scan SC2's local CASC storage and dump every XML catalog / GameStrings file.
No filenames (SC2 uses MNDX root); files are identified by content."""
import os, struct, zlib, sys, glob, re, json

D = r'C:/Program Files (x86)/StarCraft II/SC2Data/data'

def read_idx(path):
    b = open(path, 'rb').read()
    hlen = struct.unpack_from('<I', b, 0)[0]
    _, _, ver, bucket, extra, szb, offb, keyb, offbits = struct.unpack_from('<IIHBBBBBB', b, 0)
    pos = (8 + hlen + 0xF) & ~0xF
    elen = struct.unpack_from('<I', b, pos)[0]
    pos += 8
    esz = keyb + offb + szb
    out = []
    for i in range(elen // esz):
        e = b[pos + i*esz: pos + (i+1)*esz]
        key = e[:keyb]
        off = int.from_bytes(e[keyb:keyb+offb], 'big')
        size = int.from_bytes(e[keyb+offb:], 'little')
        out.append((key, off >> offbits, off & ((1 << offbits) - 1), size))
    return out

def blte_chunks(buf):
    assert buf[:4] == b'BLTE', buf[:4]
    hs = struct.unpack_from('>I', buf, 4)[0]
    if hs == 0:
        yield buf[8:]; return
    n = int.from_bytes(buf[9:12], 'big')
    p = 12; d = hs
    for i in range(n):
        cs = struct.unpack_from('>I', buf, p)[0]; p += 24
        yield buf[d:d+cs]; d += cs

def decode_chunk(c, limit=0):
    m = c[:1]
    if m == b'N': return c[1:1+limit] if limit else c[1:]
    if m == b'Z':
        z = zlib.decompressobj()
        return z.decompress(c[1:], limit) if limit else z.decompress(c[1:])
    return b''  # encrypted / frame: skip


def load_entries():
    idx={}
    for p in glob.glob(D+'/*.idx'):
        n=os.path.basename(p); idx[n[:2]]=max(idx.get(n[:2],''),n)
    E={}
    for b,n in idx.items():
        for key,arch,off,size in read_idx(os.path.join(D,n)): E[key]=(arch,off,size)
    return E
_files={}
def read_ekey(E,ekey):
    arch,off,size=E[bytes.fromhex(ekey)[:9] if isinstance(ekey,str) else ekey[:9]]
    f=_files.get(arch) or _files.setdefault(arch,open(f'{D}/data.{arch:03d}','rb'))
    f.seek(off+30); buf=f.read(size-30)
    return b''.join(decode_chunk(c) for c in blte_chunks(buf))
