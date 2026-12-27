import hashlib, json, os, subprocess, time, urllib.request, urllib.error, uuid
ROOT=os.environ.get("VISAO_VOZ_ROOT", os.path.join(os.path.expanduser("~"), "reels-so")); OUT=os.path.join(ROOT,"voz-nossa"); AM=os.path.join(OUT,"amostras")
os.makedirs(AM,exist_ok=True)
VIS=os.path.join(OUT,"TRABALHO-VOZ-NOSSA.txt")
VIS2=os.path.join(ROOT,"amostras-voz","TRABALHO-VISIVEL.txt")
LOG=open(os.path.join(OUT,"voz-nossa-resultados.txt"),"w",encoding="utf-8")
def log(*a):
    s=" ".join(str(x) for x in a); print(s,flush=True); LOG.write(s+"\n"); LOG.flush()
    for p in (VIS,VIS2):
        try:
            with open(p,"a",encoding="utf-8") as f: f.write(s+"\n")
        except Exception: pass
log("")
log("=== VOZ NOSSA v1 - treino local visivel ===")
log("Mistura Kokoro pm_santa+pm_alex local, dicionario nosso, amostras + Whisper local.")
EXE=os.path.join(os.path.expanduser("~"), ".unsloth", "audio.cpp", "audiocpp_server.exe")
MODEL=os.path.join(ROOT,"kokoro","kokoro-82m-q8_0.gguf")
proc=subprocess.Popen([EXE,"--model",MODEL,"--family","kokoro_tts","--model-id","kokoro","--task","tts","--backend","cpu","--host","127.0.0.1","--port","18080","--voice-id","pm_santa"],stdout=open(os.path.join(ROOT,"kokoro-voz-nossa.log"),"w"),stderr=subprocess.STDOUT,cwd=os.path.dirname(EXE))
def gen(text,voice="pm_santa+pm_alex",speed=0.98,extra=None):
    opts={"voice_id":voice,"language":"pt-br","speed":speed}
    if extra: opts.update(extra)
    payload={"model":"kokoro","input":text,"voice":voice,"response_format":"wav","language":"pt-br","options":opts}
    req=urllib.request.Request("http://127.0.0.1:18080/v1/audio/speech",data=json.dumps(payload).encode(),headers={"Content-Type":"application/json"})
    with urllib.request.urlopen(req,timeout=300) as r: return r.read()
jobs=[
 ("voz-nossa-tapo","Vê a tua casa a qualquer hora! A tápo cê duzentos e dez roda trezentos e sessenta graus, grava em dois cá e detecta movimento e chóru do bebê. Só vinte e três euros e trinta e sete séntimos. Linque na descrição, faz já o tchécáute!"),
 ("voz-nossa-soundcore","Música sem ruído à volta! Os sáundicór pê trinta e um i têm cancelamento de ruído e cinquenta horas de bateria. Só trinta e sete euros e sessenta séntimos. Linque na descrição, faz já o tchécáute!"),
 ("voz-nossa-philips","Roupa como nova em minutos! O tira-borbotos fílips remove borbotos de camisolas sem as danificar. Só dezanove euros e noventa e seis séntimos. Linque na descrição, faz já o tchécáute!"),
 ("voz-nossa-teste-dificil","Detecta movimento e chóru do bebê. O tápo, o sáundicór e o fílips, só dezanove euros e noventa e seis séntimos. Linque na descrição, faz já o tchécáute!"),
]
files=[]
try:
    for i in range(60):
        time.sleep(2)
        try:
            with urllib.request.urlopen("http://127.0.0.1:18080/health",timeout=3) as r: log("servidor Kokoro local pronto"); break
        except Exception: pass
    # teste de mistura de vozes (blend) - frase curta
    curto="Detecta movimento e chóru do bebê. Faz já o tchécáute!"
    try:
        base=gen(curto,voice="pm_santa"); log("BLEND base pm_santa",len(base),hashlib.md5(base).hexdigest()[:10])
        for nome,voz,extra in [("mais","pm_santa+pm_alex",None),("virgula","pm_santa,pm_alex",None),("opcao","pm_santa",{"voice_blend":"pm_santa:0.7,pm_alex:0.3"})]:
            try:
                d=gen(curto,voice=voz,extra=extra); log("BLEND",nome,voz,len(d),hashlib.md5(d).hexdigest()[:10],"difere_da_base",hashlib.md5(d).hexdigest()!=hashlib.md5(base).hexdigest())
            except Exception as e: log("BLEND",nome,"ERRO",repr(e)[:200])
    except Exception as e: log("BLEND base ERRO",repr(e))
    for name,text in jobs:
        log("A gerar",name)
        data=gen(text); raw=os.path.join(AM,name+"-base.wav"); open(raw,"wb").write(data)
        out=os.path.join(AM,name+".wav")
        # voz nossa v1: pitch ligeiramente mais grave + graves + loudnorm, tudo ffmpeg local
        r=subprocess.run(["ffmpeg","-y","-v","error","-i",raw,"-af","rubberband=pitch=0.97,bass=g=2:f=110,loudnorm=I=-16:TP=-1.5:LRA=11","-ar","24000","-ac","1",out],capture_output=True,text=True)
        if r.returncode!=0:
            log("POS-PROCESSO ERRO, uso base",r.stderr[:200]); out=raw
        log("GERADO",os.path.basename(out),os.path.getsize(out),"bytes"); files.append((name,out))
finally:
    proc.terminate()
    try: proc.wait(timeout=10)
    except Exception: proc.kill()
for name,path in files:
    subprocess.run(["ffmpeg","-y","-v","error","-i",path,"-ar","16000","-ac","1",path.replace(".wav","16.wav")],check=True)
    d=subprocess.run(["ffprobe","-v","error","-show_entries","format=duration","-of","csv=p=0",path],capture_output=True,text=True)
    log("DURACAO",name,d.stdout.strip())
wmodel=os.path.join(ROOT,"ggml-base.bin")
WEXE=os.path.join(os.path.expanduser("~"), ".unsloth", "whisper.cpp", "build", "bin", "Release", "whisper-server.exe")
wproc=subprocess.Popen([WEXE,"-m",wmodel,"--host","127.0.0.1","--port","18081","-l","pt"],stdout=open(os.path.join(ROOT,"whisper-voz-nossa.log"),"w"),stderr=subprocess.STDOUT,cwd=os.path.dirname(WEXE))
def transc(path):
    boundary="----"+uuid.uuid4().hex; body=b""
    def field(n,v): return f"--{boundary}\r\nContent-Disposition: form-data; name=\"{n}\"\r\n\r\n{v}\r\n".encode()
    body+=field("language","pt")+field("response_format","json")
    body+=f"--{boundary}\r\nContent-Disposition: form-data; name=\"file\"; filename=\"a.wav\"\r\nContent-Type: audio/wav\r\n\r\n".encode()+open(path,"rb").read()+f"\r\n--{boundary}--\r\n".encode()
    req=urllib.request.Request("http://127.0.0.1:18081/inference",data=body,headers={"Content-Type":f"multipart/form-data; boundary={boundary}"})
    with urllib.request.urlopen(req,timeout=300) as r: return r.read().decode(errors="replace")
try:
    time.sleep(6); log("A transcrever localmente com Whisper...")
    for name,path in files:
        try: log("TRANSCRICAO",name,transc(path.replace(".wav","16.wav")))
        except Exception as e: log("TRANSCRICAO ERRO",name,repr(e))
finally:
    wproc.terminate()
    try: wproc.wait(timeout=10)
    except Exception: wproc.kill()
log("FIM voz nossa v1 - amostras prontas para o Wagner ouvir.")
LOG.close()
