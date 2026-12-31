# Makes the exe's icon, version and manifest resources: make-resources.py <version> <out.res>
import struct,io,sys
from PIL import Image,ImageDraw
def draw(n):
  S=1024;im=Image.new('RGBA',(S,S),(0,0,0,0));d=ImageDraw.Draw(im)
  d.rounded_rectangle((20,20,S-20,S-20),200,fill=(24,28,36,255))
  # light bar on a plain shield, own design
  d.polygon([(512,170),(800,270),(780,600),(512,870),(244,600),(224,270)],fill=(230,234,240,255))
  d.polygon([(512,235),(742,316),(724,572),(512,790),(300,572),(282,316)],fill=(34,40,51,255))
  d.rounded_rectangle((330,430,505,560),36,fill=(240,80,76,255));d.rounded_rectangle((519,430,694,560),36,fill=(58,124,240,255))
  return im.resize((n,n),Image.LANCZOS)
sizes=[16,24,32,48,64,256];pngs=[]
for n in sizes:
  b=io.BytesIO();draw(n).save(b,'PNG');pngs.append(b.getvalue())
def ordn(n):return struct.pack('<HH',0xFFFF,n)
def res(t,name,data,lang=1033):
  h=ordn(t)+ordn(name);h+=struct.pack('<IHHII',0,0x1030,lang,0,0)
  hs=8+len(h);return struct.pack('<II',len(data),hs)+h+data+b'\0'*(-len(data)%4)
def pad(b):return b+b'\0'*(-len(b)%4)
def node(key,val=b'',kids=b'',text=True,vlen=None):
  head=(key+'\0').encode('utf-16le');body=pad(b'\0'*6+head)+val;body=pad(body)+kids if kids else body
  return struct.pack('<HHH',len(body),(vlen if vlen is not None else (len(val)//2 if text else len(val))),1 if text else 0)+body[6:]
def st(k,v):return pad(node(k,(v+'\0').encode('utf-16le')))
V=sys.argv[1]+'.0';ver=tuple(int(x) for x in V.split('.'))
ff=struct.pack('<13I',0xFEEF04BD,0x10000,(ver[0]<<16)|ver[1],(ver[2]<<16)|ver[3],(ver[0]<<16)|ver[1],(ver[2]<<16)|ver[3],0x3f,0,4,1,0,0,0)
strs=b''.join(st(k,v) for k,v in[('FileDescription','LSPDFR Setup Kit'),('FileVersion',V),('InternalName','LSPDFR Setup Kit'),('OriginalFilename','LSPDFR Setup Kit.exe'),('ProductName','LSPDFR Setup Kit'),('ProductVersion',V)])
sfi=pad(node('StringFileInfo',kids=node('040904b0',kids=strs)))
vfi=node('VarFileInfo',kids=node('Translation',struct.pack('<HH',0x409,0x4b0),text=False))
vi=node('VS_VERSION_INFO',ff,sfi+vfi,text=False)
man=b'''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<assembly xmlns="urn:schemas-microsoft-com:asm.v1" manifestVersion="1.0">
  <assemblyIdentity version="1.0.0.0" name="LspdfrSetupKit" type="win32"/>
  <trustInfo xmlns="urn:schemas-microsoft-com:asm.v3"><security><requestedPrivileges><requestedExecutionLevel level="asInvoker" uiAccess="false"/></requestedPrivileges></security></trustInfo>
  <compatibility xmlns="urn:schemas-microsoft-com:compatibility.v1"><application><supportedOS Id="{8e0f7a12-bfb3-4fe8-b9a5-48fd50a15a9a}"/></application></compatibility>
  <dependency><dependentAssembly><assemblyIdentity type="win32" name="Microsoft.Windows.Common-Controls" version="6.0.0.0" processorArchitecture="*" publicKeyToken="6595b64144ccf1df" language="*"/></dependentAssembly></dependency>
</assembly>'''
out=struct.pack('<II',0,32)+ordn(0)+ordn(0)+b'\0'*16
grp=struct.pack('<HHH',0,1,len(sizes))
for i,(n,p) in enumerate(zip(sizes,pngs),1):
  out+=res(3,i,p);grp+=struct.pack('<BBBBHHIH',n&255,n&255,0,0,1,32,len(p),i)
out+=res(14,32512,grp)+res(16,1,vi)+res(24,1,man)
open(sys.argv[2],'wb').write(out)
