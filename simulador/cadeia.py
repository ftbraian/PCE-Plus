import sys,struct
f=open(sys.argv[1],'rb'); m=f.read(512); p=struct.unpack('<I',m[454:458])[0] if m[510:]==b'\x55\xaa' and m[450] in(11,12) else 0
f.seek(p*512); b=f.read(512); spc=b[13]; res,=struct.unpack('<H',b[14:16]); nf=b[16]; fz,=struct.unpack('<I',b[36:40]); root,=struct.unpack('<I',b[44:48]); f.seek((p+res)*512); fat=f.read(fz*512); D=p+res+nf*fz; print('setores por bloco',spc)
def ch(c):
    r=[]
    while 2<=c<0x0ffffff7: r.append(c); c=struct.unpack('<I',fat[c*4:c*4+4])[0]&0x0fffffff
    return r
def le(c): return b''.join((f.seek((D+(k-2)*spc)*512),f.read(spc*512))[1] for k in ch(c))
def ls(c):
    d=le(c)
    for i in range(0,len(d),32):
        e=d[i:i+32]
        if e[0]==0: break
        if e[0]!=0xe5 and e[11]&0xf!=0xf: yield e[:11].decode('latin1'),e[11],struct.unpack('<H',e[26:28])[0]|struct.unpack('<H',e[20:22])[0]<<16,struct.unpack('<I',e[28:])[0]
for n,a,c,t in ls(root):
    print(n,hex(a),t,ch(c)[:3])
    if n.startswith('PCEPLUS'):
        for n,a,c,t in ls(c): print('   ',n,hex(a),t,ch(c) if 'SALVO' in n else ch(c)[:3])
