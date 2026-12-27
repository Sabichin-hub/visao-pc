import os, socket, struct, subprocess, sys
from cryptography.hazmat.primitives.ciphers import Cipher, algorithms, modes
from PIL import Image

class VNC:
    def __init__(self, host=None, port=5900, password=''):
        host = host or os.environ.get('VNC_HOST', '127.0.0.1')
        proxy = os.environ.get('VISAO_PROXY_CONNECT')
        if proxy:
            self.p = subprocess.Popen(['python3', proxy, host, str(port)],
                                      stdin=subprocess.PIPE, stdout=subprocess.PIPE)
            self._sock = None
        else:
            self.p = None
            self._sock = socket.create_connection((host, port), timeout=15)
        self.password = password
        self._handshake()
    def _recv(self,n):
        data=b''
        while len(data)<n:
            chunk=(self.p.stdout.read(n-len(data)) if self.p else self._sock.recv(n-len(data)))
            if not chunk: raise ConnectionError('ligacao fechada')
            data+=chunk
        return data
    def _send(self,data):
        (self.p.stdin.write(data), self.p.stdin.flush()) if self.p else self._sock.sendall(data)
    def _handshake(self):
        banner=self._recv(12)
        assert banner.startswith(b'RFB'), banner
        self._send(b'RFB 003.008\n')
        n=self._recv(1)[0]
        tipos=list(self._recv(n))
        assert 2 in tipos, tipos
        self._send(bytes([2]))
        desafio=self._recv(16)
        chave=bytes(int('{:08b}'.format(b)[::-1],2) for b in self.password.encode().ljust(8,b'\0')[:8])
        enc=Cipher(algorithms.TripleDES(chave*3), modes.ECB()).encryptor()
        self._send(enc.update(desafio)+enc.finalize())
        resultado=struct.unpack('>I',self._recv(4))[0]
        if resultado!=0:
            raise ConnectionError(f'autenticacao VNC falhou ({resultado})')
        self._send(bytes([1]))  # shared
        init=self._recv(24)
        self.w,self.h=struct.unpack('>HH',init[:4])
        nome_len=struct.unpack('>I',init[20:24])[0]
        self.nome=self._recv(nome_len).decode(errors='replace')
        # pixel format 32bpp BGRA
        pf=struct.pack('>BBBBHHHBBBxxx',32,24,0,1,255,255,255,16,8,0)
        self._send(struct.pack('>Bxxx',0)+pf)
        # encodings: raw
        self._send(struct.pack('>BxH',2,1)+struct.pack('>i',0))
    def captura(self, caminho):
        self._send(struct.pack('>BBHHHH',3,0,0,0,self.w,self.h))
        img=Image.new('RGB',(self.w,self.h))
        while True:
            tipo=self._recv(1)[0]
            if tipo==0:
                self._recv(1)
                nrect=struct.unpack('>H',self._recv(2))[0]
                for _ in range(nrect):
                    x,y,w,h,enc=struct.unpack('>HHHHi',self._recv(12))
                    if enc==0:
                        dados=self._recv(w*h*4)
                        parte=Image.frombytes('RGBX',(w,h),dados,'raw','BGRX').convert('RGB')
                        img.paste(parte,(x,y))
                    else:
                        raise ValueError(f'encoding {enc}')
                break
            elif tipo==1:
                self._recv(3)
                n=struct.unpack('>H',self._recv(2))[0]
                self._recv(n*6)
            elif tipo==2:
                pass
            elif tipo==3:
                self._recv(3)
                n=struct.unpack('>I',self._recv(4))[0]
                self._recv(n)
            else:
                raise ValueError(f'mensagem servidor {tipo}')
        img.save(caminho)
        return self.w,self.h
    def rato(self,x,y,botao=0):
        self._send(struct.pack('>BBHH',5,botao,x,y))
    def clicar(self,x,y):
        self.rato(x,y,0); self.rato(x,y,1); self.rato(x,y,0)
    def tecla(self,keysym,baixo=True):
        self._send(struct.pack('>BBHI',4,1 if baixo else 0,0,keysym))
    def escrever(self,texto):
        for ch in texto:
            ks=ord(ch)
            self.tecla(ks,True); self.tecla(ks,False)
    def fechar(self):
        if self.p: self.p.kill()
        if self._sock: self._sock.close()

if __name__=='__main__':
    import os; pw=os.environ['VNC_PASSWORD']
    v=VNC(password=pw)
    print('ligado:',v.nome,v.w,'x',v.h)
    print('captura:',v.captura('captura-vnc.png'))
    v.fechar()
