#!/usr/bin/env python3
"""IA local de edição SuperOfertas (protótipo honesto).

O que é: análise local com ffprobe/ffmpeg + Pillow, um modelo linear
pequeno (regressão logística em Python puro) treinado com feedback, e
regras do padrão aprovado pelo Wagner. Gera plano JSON + projeto Shotcut
MLT editável. Não é um LLM nem um modelo de vídeo grande.
Uso:
  python editor_ia.py analisar clip1.mp4 img.jpg ...
  python editor_ia.py treinar feedback.json modelo.json
  python editor_ia.py montar anuncio.json saida/   (gera plano+MLT)
"""
import json, math, os, subprocess, sys, xml.etree.ElementTree as ET
from xml.dom import minidom

def run(cmd):
    return subprocess.run(cmd, capture_output=True, text=True, encoding='utf-8', errors='replace')

def probe(path):
    r = run(['ffprobe','-v','error','-show_entries',
             'format=duration:stream=codec_type,width,height,r_frame_rate',
             '-of','json', path])
    try: d = json.loads(r.stdout)
    except Exception: return {'ficheiro': path, 'erro': 'ffprobe falhou'}
    v = next((s for s in d.get('streams',[]) if s['codec_type']=='video'), {})
    dur = float(d.get('format',{}).get('duration') or 0)
    return {'ficheiro': path, 'duracao': round(dur,2),
            'largura': v.get('width'), 'altura': v.get('height'),
            'audio': any(s['codec_type']=='audio' for s in d.get('streams',[])),
            'imagem': dur == 0}

def cenas(path, limiar=0.35):
    """Tempos de corte de cena via ffmpeg (só vídeo)."""
    r = run(['ffmpeg','-i',path,'-filter:v',
             f"select='gt(scene,{limiar})',metadata=print",'-f','null','-'])
    tempos=[]
    for linha in r.stderr.splitlines():
        if 'pts_time:' in linha:
            try: tempos.append(round(float(linha.split('pts_time:')[1].split()[0]),2))
            except Exception: pass
    return tempos

def brilho_movimento(path, t=1.0):
    """Brilho médio e detalhe de um frame (Pillow), proxy de qualidade."""
    tmp = os.path.join(os.path.dirname(os.path.abspath(__file__)), '_frame.png')
    if os.path.exists(tmp): os.remove(tmp)
    seek = [] if path.lower().endswith(('.jpg','.jpeg','.png','.webp')) else ['-ss',str(t)]
    run(['ffmpeg','-y']+seek+['-i',path,'-frames:v','1','-vf','scale=160:-1',tmp])
    try:
        from PIL import Image
        im = Image.open(tmp).convert('L'); px = list(im.getdata())
        media = sum(px)/len(px)
        var = sum((p-media)**2 for p in px)/len(px)
        return round(media/255,3), round(min(1.0, math.sqrt(var)/80),3)
    except Exception:
        return 0.5, 0.5

_CACHE = {}
def analisar(path):
    # cache CPU simples: mesma análise reutilizada na mesma corrida e em disco
    try:
        st = os.stat(path); chave = f"{os.path.abspath(path)}|{st.st_size}|{int(st.st_mtime)}"
    except OSError:
        chave = path
    if chave in _CACHE: return dict(_CACHE[chave])
    cache_f = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'cache-analise.json')
    try:
        disco = json.load(open(cache_f, encoding='utf-8'))
        if chave in disco:
            _CACHE[chave] = disco[chave]; return dict(disco[chave])
    except Exception:
        disco = {}
    a = _analisar_sem_cache(path)
    _CACHE[chave] = a; disco[chave] = a
    try: json.dump(disco, open(cache_f,'w',encoding='utf-8'), ensure_ascii=False)
    except Exception: pass
    return dict(a)

def _analisar_sem_cache(path):
    a = probe(path)
    if a.get('erro'): return a
    t = min(1.0, (a['duracao'] or 2)/2)
    a['brilho'], a['detalhe'] = brilho_movimento(path, t)
    a['cenas'] = [] if a['imagem'] else cenas(path)
    a['vertical'] = bool(a['altura'] and a['largura'] and a['altura'] > a['largura'])
    a['em_uso'] = 1.0 if any(k in os.path.basename(path).lower()
                              for k in ('uso','sala','mulher','selfie','app','noite','estar')) else 0.4
    return a

# --- modelo pequeno treinável: regressão logística em Python puro ---
FEATURES = ['em_uso','detalhe','brilho_ok','vertical','tem_cenas','duracao_ok']
def features(a):
    return [a.get('em_uso',0.4), a.get('detalhe',0.5),
            1-abs(a.get('brilho',0.5)-0.55)*2, 1.0 if a.get('vertical') else 0.0,
            1.0 if a.get('cenas') else 0.0,
            1.0 if a.get('imagem') or 3 <= a.get('duracao',0) <= 60 else 0.3]

def sigmoid(z): return 1/(1+math.exp(-max(-30,min(30,z))))

def pontuar(a, modelo):
    w, b = modelo['pesos'], modelo['bias']
    return round(sigmoid(sum(wi*xi for wi,xi in zip(w, features(a))) + b), 3)

def treinar(exemplos, epocas=300, lr=0.5):
    """exemplos: [{features:[...], aprovado:0/1}]. Devolve modelo."""
    w = [0.0]*len(FEATURES); b = 0.0
    for _ in range(epocas):
        for e in exemplos:
            x, y = e['features'], e['aprovado']
            p = sigmoid(sum(wi*xi for wi,xi in zip(w,x))+b)
            for i in range(len(w)): w[i] -= lr*(p-y)*x[i]/len(exemplos)
            b -= lr*(p-y)/len(exemplos)
    acertos = sum(1 for e in exemplos
                  if (sigmoid(sum(wi*xi for wi,xi in zip(w,e['features']))+b) > .5) == bool(e['aprovado']))
    return {'pesos':[round(v,4) for v in w],'bias':round(b,4),
            'features':FEATURES,'exemplos':len(exemplos),
            'precisao_treino': round(acertos/max(1,len(exemplos)),3)}

# --- montar plano + MLT editável ---
def tc(s):
    m, sec = divmod(s, 60); return f"00:{int(m):02d}:{sec:06.3f}"

def montar(anuncio, modelo, saida):
    voz = analisar(anuncio['voz']) if anuncio.get('voz') else {'duracao': 14}
    total = voz['duracao'] or anuncio.get('duracao', 14)
    clips = [analisar(c) for c in anuncio['clips']]
    for c in clips: c['pontuacao'] = pontuar(c, modelo)
    clips.sort(key=lambda c: -c['pontuacao'])
    # ordem aprendida: gancho em uso -> detalhe -> benefício -> preço (arte)
    n = max(3, min(6, round(total/2.4)))
    escolhidos = clips[:n]
    dur_seg = round(total/n, 2)
    movimentos = ['zoom_in','zoom_in','pan_r','zoom_out','pan_up','zoom_out']
    plano = {'produto': anuncio['nome'], 'preco': anuncio['price'],
             'preco_antigo': anuncio.get('old'), 'desconto': anuncio.get('discount'),
             'beneficios': anuncio.get('benefit',[]), 'duracao_total': total,
             'voz': anuncio.get('voz'), 'musica': anuncio.get('musica'),
             'musica_volume_db': -18, 'banda_inferior': True, 'sem_pub_no_video': True,
             'segmentos': []}
    t = 0.0
    for i, c in enumerate(escolhidos):
        ini = 0.0
        if c['cenas']: ini = c['cenas'][0]  # começar numa cena nova, sem transição morta
        plano['segmentos'].append({'ficheiro': c['ficheiro'], 'inicio_no_clip': ini,
            'duracao': dur_seg, 'movimento': movimentos[i % len(movimentos)],
            'pontuacao_ia': c['pontuacao'], 'razoes': {
                'em_uso': c['em_uso'], 'detalhe': c['detalhe'], 'cenas': c['cenas'][:5]}})
        t += dur_seg
    os.makedirs(saida, exist_ok=True)
    with open(os.path.join(saida,'plano-ia.json'),'w',encoding='utf-8') as f:
        json.dump(plano, f, ensure_ascii=False, indent=2)
    mlt = gerar_mlt(plano, anuncio)
    caminho = os.path.join(saida,'anuncio-ia.mlt')
    with open(caminho,'w',encoding='utf-8') as f: f.write(mlt)
    return plano, caminho

def gerar_mlt(plano, anuncio):
    total = plano['duracao_total']
    root = ET.Element('mlt', {'LC_NUMERIC':'C','version':'7.43.0',
                              'title':'IA Editor Local','producer':'main_bin'})
    ET.SubElement(root,'profile',{'description':'automatic','width':'1080','height':'1920',
        'progressive':'1','sample_aspect_num':'1','sample_aspect_den':'1',
        'display_aspect_num':'9','display_aspect_den':'16',
        'frame_rate_num':'30','frame_rate_den':'1','colorspace':'709'})
    def prop(parent, nome, valor):
        p = ET.SubElement(parent,'property',{'name':nome}); p.text = str(valor)
    binp = ET.SubElement(root,'playlist',{'id':'main_bin'}); prop(binp,'xml_retain','1')
    black = ET.SubElement(root,'producer',{'id':'black','in':tc(0),'out':tc(total)})
    prop(black,'length',tc(total)); prop(black,'resource','0'); prop(black,'mlt_service','color')
    bg = ET.SubElement(root,'playlist',{'id':'background'})
    ET.SubElement(bg,'entry',{'producer':'black','in':tc(0),'out':tc(total)})
    # V1
    entradas = []
    for i, s in enumerate(plano['segmentos']):
        ch = ET.SubElement(root,'chain',{'id':f'chain{i}','out':tc(s['inicio_no_clip']+s['duracao'])})
        prop(ch,'length',tc(s['inicio_no_clip']+s['duracao']+1)); prop(ch,'eof','pause')
        prop(ch,'resource',os.path.abspath(s['ficheiro'])); prop(ch,'mlt_service','avformat-novalidate')
        # zoom suave aprendido: affine com keyframes de escala
        if s['movimento'].startswith('zoom'):
            f = ET.SubElement(ch,'filter',{'id':f'zoom{i}'})
            prop(f,'mlt_service','affine'); prop(f,'shotcut:filter','affineSizePosition')
            prop(f,'transition.fill','1'); prop(f,'transition.distort','0')
            prop(f,'transition.valign','middle'); prop(f,'transition.halign','centre')
            z0, z1 = (100,118) if s['movimento']=='zoom_in' else (118,100)
            prop(f,'transition.rect', f"0=0 0 1080 1920 {z0/100};{int(s['duracao']*30)}=0 0 1080 1920 {z1/100}")
            prop(f,'shotcut:animIn',tc(0)); prop(f,'shotcut:animOut',tc(0))
        entradas.append({'producer':f'chain{i}',
            'in':tc(s['inicio_no_clip']),'out':tc(s['inicio_no_clip']+s['duracao'])})
    v1 = ET.SubElement(root,'playlist',{'id':'playlist0'}); prop(v1,'shotcut:video','1'); prop(v1,'shotcut:name','V1')
    for e in entradas: ET.SubElement(v1,'entry',e)
    # banda inferior com texto/preço (editável no Shotcut)
    txt = ET.SubElement(root,'filter',{'id':'banda'})
    prop(txt,'mlt_service','dynamictext'); prop(txt,'shotcut:filter','dynamicText')
    prop(txt,'argument', f"SuperOfertas\n{anuncio['nome']}\n{anuncio['price']}  {anuncio.get('discount','')}")
    prop(txt,'geometry','40 1450 1000 420 1'); prop(txt,'family','Arial')
    prop(txt,'size','72'); prop(txt,'weight','700'); prop(txt,'fgcolour','#ffffff')
    prop(txt,'bgcolour','#0a1e46cc'); prop(txt,'pad','24'); prop(txt,'halign','center'); prop(txt,'valign','middle')
    v1.append(txt)
    # A1 voz, A2 música baixa
    playlists = ['background','playlist0']
    for j, (chave, vol) in enumerate([('voz',0),('musica',plano['musica_volume_db'])]):
        if not anuncio.get(chave): continue
        pid = f'playlist{j+1}'
        ch = ET.SubElement(root,'chain',{'id':f'audio{j}','out':tc(total)})
        prop(ch,'length',tc(total+1)); prop(ch,'resource',os.path.abspath(anuncio[chave]))
        prop(ch,'mlt_service','avformat-novalidate')
        if vol:
            f = ET.SubElement(ch,'filter',{'id':f'vol{j}'})
            prop(f,'mlt_service','volume'); prop(f,'level',f'{vol}dB'); prop(f,'shotcut:filter','audioGain')
        pl = ET.SubElement(root,'playlist',{'id':pid}); prop(pl,'shotcut:audio','1')
        prop(pl,'shotcut:name',f'A{j+1}')
        ET.SubElement(pl,'entry',{'producer':f'audio{j}','in':tc(0),'out':tc(total)})
        playlists.append(pid)
    tr = ET.SubElement(root,'tractor',{'id':'tractor0','title':'Shotcut version 26.11.15',
                                       'in':tc(0),'out':tc(total)})
    prop(tr,'shotcut','1'); prop(tr,'shotcut:projectAudioChannels','2')
    for idx, pid in enumerate(playlists):
        attrs = {'producer':pid}
        if idx >= 2: attrs['hide'] = 'video'
        ET.SubElement(tr,'track',attrs)
    comp = ET.SubElement(tr,'transition',{'id':'transition0'})
    prop(comp,'a_track','0'); prop(comp,'b_track','1')
    prop(comp,'compositing','0'); prop(comp,'distort','0')
    prop(comp,'mlt_service','qtblend'); prop(comp,'threads','0'); prop(comp,'disable','1')
    for i in range(1,len(playlists)):
        comp = ET.SubElement(tr,'transition',{'id':f'transition{i}'})
        prop(comp,'a_track','0'); prop(comp,'b_track',str(i))
        prop(comp,'mlt_service','mix'); prop(comp,'always_active','1'); prop(comp,'sum','1')
    return minidom.parseString(ET.tostring(root,'utf-8')).toprettyxml(indent='  ')

if __name__ == '__main__':
    cmd = sys.argv[1] if len(sys.argv)>1 else 'ajuda'
    if cmd == 'analisar':
        print(json.dumps([analisar(p) for p in sys.argv[2:]], ensure_ascii=False, indent=2))
    elif cmd == 'treinar':
        dados = json.load(open(sys.argv[2],encoding='utf-8'))
        modelo = treinar(dados['exemplos'])
        json.dump(modelo, open(sys.argv[3],'w',encoding='utf-8'), ensure_ascii=False, indent=2)
        print(json.dumps(modelo, ensure_ascii=False))
    elif cmd == 'montar':
        anuncio = json.load(open(sys.argv[2],encoding='utf-8'))
        modelo = json.load(open(anuncio.get('modelo','modelo.json'),encoding='utf-8')) \
            if os.path.exists(anuncio.get('modelo','modelo.json')) else \
            {'pesos':[1.2,0.8,0.5,0.3,0.6,0.4],'bias':-1.5}
        plano, mlt = montar(anuncio, modelo, sys.argv[3])
        print(json.dumps({'plano':plano,'mlt':mlt}, ensure_ascii=False, indent=2))
    else:
        print(__doc__)
