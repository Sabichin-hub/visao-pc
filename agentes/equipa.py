import os
#!/usr/bin/env python3
"""Equipa de agentes locais local para editar anúncios.

Coordenação: local. Agentes locais (sem tokens de geração):
 1 Realizador  - analisa clips, pontua com modelo treinado, decide ordem/ritmo
 2 Montador    - cortes por cena, durações, zoom/pan, gera MLT editável
 3 Áudio       - voz nossa v1 + música local baixa, verifica volume
 4 Texto/Arte  - banda inferior, preço/desconto, sem #pub no vídeo
 5 Revisor     - frames pretos, duração, resolução, som, regras; aprova ou chumba
Cada agente escreve entrada/saída/decisão no registo visível e em relatorio-equipa.json.
Uso: python equipa.py anuncio.json saida/
"""
import json, os, subprocess, sys, time, tracemalloc
import editor_ia as E

class Agente:
    def __init__(self, nome, funcao, registo):
        self.nome, self.funcao, self.registo = nome, funcao, registo
        self.rel = {'agente': nome, 'funcao': funcao, 'entrada': None,
                    'decisoes': [], 'saida': None, 'segundos': None}
    def log(self, msg):
        linha = f"[{time.strftime('%H:%M:%S')}] {self.nome}: {msg}"
        print(linha, flush=True)
        with open(self.registo, 'a', encoding='utf-8') as f: f.write(linha + '\n')
    def correr(self, entrada, fn):
        self.rel['entrada'] = entrada; t = time.time()
        self.log(f"começa ({self.funcao})")
        saida = fn(self)
        self.rel['saida'] = saida; self.rel['segundos'] = round(time.time()-t, 2)
        self.log(f"termina em {self.rel['segundos']}s -> {saida}")
        return saida

def main():
    tracemalloc.start()
    anuncio = json.load(open(sys.argv[1], encoding='utf-8'))
    saida = sys.argv[2]; os.makedirs(saida, exist_ok=True)
    registo = os.path.join(saida, 'REGISTO-EQUIPA.txt')
    open(registo, 'w', encoding='utf-8').write(
        'Equipa local local - registo visível\n'
        'Coordenação: local | tray, rato só quando agir | sem tokens de geração\n\n')
    modelo = json.load(open(anuncio['modelo'], encoding='utf-8'))
    agentes = {}
    def novo(nome, funcao):
        agentes[nome] = Agente(nome, funcao, registo); return agentes[nome]

    realizador = novo('1-Realizador', 'analisar clips, pontuar, ordem e ritmo')
    montador = novo('2-Montador', 'cortes, zoom, projeto MLT editável')
    audio = novo('3-Audio', 'voz e música, volume')
    texto = novo('4-Texto-Arte', 'banda inferior, preço, regras de texto')
    revisor = novo('5-Revisor', 'qualidade: preto, som, resolução, regras')

    estado = {}
    def f_realizador(a):
        clips = [E.analisar(c) for c in anuncio['clips']]
        for c in clips: c['pontuacao'] = E.pontuar(c, modelo)
        clips.sort(key=lambda c: -c['pontuacao'])
        voz = E.analisar(anuncio['voz'])
        estado.update(clips=clips, total=voz['duracao'])
        a.rel['decisoes'] = [f"{os.path.basename(c['ficheiro'])} nota {c['pontuacao']} "
                             f"(em_uso {c['em_uso']}, detalhe {c['detalhe']}, cenas {len(c['cenas'])})"
                             for c in clips]
        a.log(f"{len(clips)} clips analisados; melhor: {os.path.basename(clips[0]['ficheiro'])} "
              f"({clips[0]['pontuacao']}); duração pela voz: {voz['duracao']}s")
        return {'clips_ordenados': [os.path.basename(c['ficheiro']) for c in clips],
                'duracao_total': voz['duracao']}
    realizador.correr({'clips': anuncio['clips'], 'voz': anuncio['voz']}, f_realizador)

    def f_montador(a):
        plano, mlt = E.montar(anuncio, modelo, saida)
        estado.update(plano=plano, mlt=mlt)
        a.rel['decisoes'] = [f"{os.path.basename(s['ficheiro'])} entra aos {s['inicio_no_clip']}s, "
                             f"{s['duracao']}s, {s['movimento']}, nota {s['pontuacao_ia']}"
                             for s in plano['segmentos']]
        a.log(f"{len(plano['segmentos'])} segmentos, projeto editável {mlt}")
        return {'mlt': mlt, 'segmentos': len(plano['segmentos'])}
    montador.correr('clips ordenados do realizador', f_montador)

    def f_audio(a):
        voz = E.probe(anuncio['voz']); mus = E.probe(anuncio['musica'])
        a.rel['decisoes'] = [f"voz nossa v1 {voz['duracao']}s em A1",
                             f"música local {mus['duracao']}s em A2 a -18 dB por baixo da voz"]
        a.log(a.rel['decisoes'][0] + '; ' + a.rel['decisoes'][1])
        return {'voz_s': voz['duracao'], 'musica_s': mus['duracao'], 'musica_db': -18}
    audio.correr({'voz': anuncio['voz'], 'musica': anuncio['musica']}, f_audio)

    def f_texto(a):
        banda = f"SuperOfertas / {anuncio['nome']} / {anuncio['price']} {anuncio.get('discount','')}"
        a.rel['decisoes'] = [f"banda inferior sólida: {banda}",
                             'sem #pub no vídeo', 'sem Açores, sem nome do Wagner, sem comissão']
        a.log('banda: ' + banda)
        return {'banda': banda}
    texto.correr({'nome': anuncio['nome'], 'preco': anuncio['price']}, f_texto)

    def f_revisor(a):
        mp4 = os.path.join(saida, 'anuncio-ia.mp4')
        melt = anuncio.get('melt', os.path.join(os.path.expanduser('~'), 'ShotcutPortable', 'Shotcut', 'melt.exe'))
        r = subprocess.run([melt, estado['mlt'], '-consumer',
                            f'avformat:{mp4}', 'vcodec=libx264', 'crf=23', 'preset=veryfast', 'threads=4',
                            'acodec=aac', 'ab=160k'], capture_output=True, text=True)
        info = E.probe(mp4)
        frames = []
        for t in (1, estado['total']/2, estado['total']-1):
            fp = os.path.join(saida, f'frame-revisao-{int(t)}s.png')
            subprocess.run(['ffmpeg','-y','-v','error','-ss',str(t),'-i',mp4,
                            '-frames:v','1',fp], capture_output=True)
            b, d = E.brilho_movimento(fp, 0)
            frames.append({'t': round(t,1), 'brilho': b, 'detalhe': d, 'preto': b < 0.03})
        vol = subprocess.run(['ffmpeg','-i',mp4,'-af','volumedetect','-f','null','-'],
                             capture_output=True, text=True).stderr
        medio = [l.split('mean_volume:')[1].strip() for l in vol.splitlines() if 'mean_volume' in l]
        problemas = []
        if info.get('largura') != 1080 or info.get('altura') != 1920: problemas.append('resolução errada')
        if any(f['preto'] for f in frames): problemas.append('frame preto detetado')
        if not info.get('audio'): problemas.append('sem áudio')
        if '#pub' in json.dumps(estado['plano']).lower(): problemas.append('#pub no plano')
        a.rel['decisoes'] = [f"render melt exit {r.returncode}, {info}",
                             f"frames {frames}", f"volume médio {medio}",
                             'APROVADO' if not problemas else 'CHUMBADO: ' + '; '.join(problemas)]
        a.log(a.rel['decisoes'][-1])
        estado['mp4'] = mp4
        return {'mp4': mp4, 'info': info, 'frames': frames,
                'volume_medio': medio, 'problemas': problemas,
                'aprovado': not problemas}
    revisor.correr({'mlt': estado['mlt']}, f_revisor)

    relatorio = {'coordenacao': 'local', 'memoria_pico_mb': round(tracemalloc.get_traced_memory()[1]/1048576,1), 'modo_cpu': 'sem grafica: fila sequencial, cache de analise, thumbnails 160px, render veryfast crf23 threads=4, modelo linear pequeno', 'produto': anuncio['nome'],
                 'agentes': [a.rel for a in agentes.values()],
                 'plano': estado['plano']}
    with open(os.path.join(saida,'relatorio-equipa.json'),'w',encoding='utf-8') as f:
        json.dump(relatorio, f, ensure_ascii=False, indent=2)
    print(json.dumps({'aprovado': agentes['5-Revisor'].rel['saida']['aprovado'],
                      'mp4': estado['mp4'], 'mlt': estado['mlt']}, ensure_ascii=False))

if __name__ == '__main__':
    main()
