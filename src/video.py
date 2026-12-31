"""Encode the console's own JPEG capture buffer as a silent MJPEG AVI."""
import struct
def chunk(kind,value):
    return kind+struct.pack('<I',len(value))+value+b'\0'*(len(value)%2)
def movie(dest,frames,fps=5):
    w,h=640,360
    images=[p.read_bytes() for p in frames]
    if not images or any(len(x)>1000000 or not x.startswith(b'\xff\xd8') for x in images):raise ValueError
    size=max(map(len,images))
    main=struct.pack('<14I',1000000//fps,size*fps,0,16,len(images),0,1,size,w,h,0,0,0,0)
    stream=struct.pack('<4s4sIHH8I4h',b'vids',b'MJPG',0,0,0,0,1,fps,0,len(images),size,0xffffffff,0,0,0,w,h)
    fmt=struct.pack('<IiiHH4sIiiII',40,w,h,1,24,b'MJPG',w*h*3,0,0,0,0)
    header=chunk(b'LIST',b'hdrl'+chunk(b'avih',main)+chunk(b'LIST',b'strl'+chunk(b'strh',stream)+chunk(b'strf',fmt)))
    payload=bytearray(b'movi')
    index=bytearray()
    for buf in images:
        index+=struct.pack('<4sIII',b'00dc',16,len(payload),len(buf))
        payload+=chunk(b'00dc',buf)
    dest.write_bytes(chunk(b'RIFF',b'AVI '+header+chunk(b'LIST',payload)+chunk(b'idx1',index)))
