#!/usr/bin/env python3
"""Sessao VNC persistente unica (RFB via tunel SSH, VNC so loopback).
Primeiro pedido completo, depois incrementais, aplicar todos, um pendente.
Comandos por socket local JSON-lines; keepalive sem mover rato."""
import json,socket,struct,threading,time
class VncPersist:
    def __init__(self,host='127.0.0.1',port=5900):
        self.s=socket.create_connection((host,port),timeout=15);self.lock=threading.Lock()
        self.width=self.height=0;self.frame=bytearray();self.updates=0;self._handshake()
    def _recv(self,n):
        d=b''
        while len(d)<n:
            c=self.s.recv(n-len(d))
            if not c:raise ConnectionError('vnc closed')
            d+=c
        return d
    def _handshake(self):
        ver=self._recv(12);self.s.sendall(b'RFB 003.008\n')
        n=self._recv(1)[0];types=list(self._recv(n))
        if 1 not in types:raise RuntimeError(f'no None security type: {types}')
        self.s.sendall(bytes([1]));res=struct.unpack('>I',self._recv(4))[0]
        if res:raise RuntimeError('vnc security failed')
        self.s.sendall(bytes([1]))  # shared
        init=self._recv(24);self.width,self.height=struct.unpack('>HH',init[:4])
        name_len=struct.unpack('>I',init[20:24])[0];self._recv(name_len)
        self.frame=bytearray(self.width*self.height*4)
        # pixel format 32bpp BGRA + encodings Raw
        pf=struct.pack('>BBBBHHHBBBxxx',32,24,0,1,255,255,255,16,8,0)
        self.s.sendall(struct.pack('>Bxxx',0)+pf)
        self.s.sendall(struct.pack('>BBH i',2,0,1,0))
        self.request(incremental=False)
    def request(self,incremental=True):
        self.s.sendall(struct.pack('>BBHHHH',3,1 if incremental else 0,0,0,self.width,self.height))
    def poll_update(self,timeout=5):
        """Apply one FramebufferUpdate (Raw rects), then request next incremental."""
        self.s.settimeout(timeout);msg=self._recv(1)[0]
        if msg!=0:raise RuntimeError(f'unexpected server msg {msg}')
        self._recv(1);rects=struct.unpack('>H',self._recv(2))[0]
        for _ in range(rects):
            x,y,w,h,enc=struct.unpack('>HHHH i',self._recv(12))
            if enc!=0:raise RuntimeError(f'unsupported encoding {enc}')
            data=self._recv(w*h*4)
            for row in range(h):
                dst=((y+row)*self.width+x)*4;self.frame[dst:dst+w*4]=data[row*w*4:(row+1)*w*4]
        self.updates+=1;self.request(incremental=True);return {'updates':self.updates,'size':[self.width,self.height]}
    def save_png(self,path):
        from PIL import Image
        Image.frombytes('RGB',(self.width,self.height),bytes(self.frame),'raw','BGRX').save(path);return path
    def close(self):self.s.close()
if __name__=='__main__':
    v=VncPersist();print(v.poll_update());v.close()
