import numpy as np,struct,zlib
from pathlib import Path
rng=np.random.default_rng(1185)
N=1024
def noise(k):
 a=rng.normal(size=(k,k))
 p=np.arange(N)*k/N
 i=p.astype(int)
 j=(i+1)%k
 f=p-i;f=f*f*(3-2*f)
 b=a[:,i]*(1-f)+a[:,j]*f
 return b[i,:]*(1-f[:,None])+b[j,:]*f[:,None]
def chunk(t,d):
 return struct.pack('>I',len(d))+t+d+struct.pack('>I',zlib.crc32(t+d))
def save(n,v):
 raw=b''.join(b'\0'+row.tobytes() for row in np.clip(v,0,255).astype('uint8'))
 Path(__file__).with_name('T_Dig'+n+'.png').write_bytes(b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',N,N,8,2,0,0,0))+chunk(b'IDAT',zlib.compress(raw))+chunk(b'IEND',b''))
leaf=noise(196)
patch=noise(5)*6+noise(13)*6+noise(33)*4+noise(71)*3+leaf*4+noise(512)*4
fleck=np.maximum(0,noise(135)+noise(32)*.27-1.28)*45
save('Turf',[109,118,31]+patch[...,None]*[1.22,1,.45]+fleck[...,None]*[1.2,1,.65]+noise(28)[...,None]*[3,1,0])
dust=noise(7)*9+noise(17)*6+noise(39)*4+noise(110)*5+noise(512)*5
save('Loam',[164,94,54]+dust[...,None]*[1,.8,.6])
