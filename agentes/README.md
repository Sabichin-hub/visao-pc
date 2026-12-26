# Equipa local de agentes de vídeo local

Pedido do Wagner (2026-12-26): treinar uma IA local para editar vídeos,
como um agente meu, ou mais que um, para um computador simples sem gráfica.

## O que foi construído (protótipo funcional, tudo local, sem tokens de geração)

Coordenação: **local**. Cinco agentes locais em fila sequencial
(`equipa.py`), cada um com entrada, decisões, saída, tempo e registo visível
em `REGISTO-EQUIPA.txt` e `relatorio-equipa.json`:

| Agente | Função | Entrada | Saída |
|---|---|---|---|
| 1-Realizador | analisa clips (duração, cenas, brilho, detalhe, em uso), pontua com o modelo treinado, decide ordem e ritmo pela duração da voz | clips + voz | clips ordenados com notas e razões |
| 2-Montador | cortes a partir de cenas, durações iguais ao ritmo, zoom/pan, gera projeto editável | ordem do realizador | `anuncio-ia.mlt` (Shotcut) + `plano-ia.json` |
| 3-Áudio | voz nossa v1 em A1, música local em A2 a −18 dB | voz + música | volumes/durações verificados |
| 4-Texto/Arte | banda inferior sólida com nome/preço/desconto, sem #pub no vídeo | nome/preço | texto da banda |
| 5-Revisor | renderiza, verifica frames pretos, resolução, som, regras; aprova ou chumba | MLT | mp4 + veredito com provas |

Exemplo provado no PC limpo DESKTOP-N7Q161I (i5-9500T, 11,8 GB, UHD 630,
sem NVIDIA): anúncio Tapo C210, 6 segmentos escolhidos de 8 clips,
1080×1920, 13,8 s, voz + música, banda com 23,37 € −42%, revisor APROVADO
(frames sem preto, volume médio −18,4 dB). Projeto aberto visivelmente no
Shotcut com timeline V1/A1/A2; painel Olhos e Mãos só no tray, rato só
quando agir. Nada publicado, nada enviado ao Visão.

## Treino real vs regras (honesto)

- **Treino real que existe:** um modelo linear pequeno (regressão logística
  em Python puro, 6 características) treinado com exemplos aprovados/
  rejeitados dos nossos anúncios (`feedback-semente.json` -> `modelo.json`).
  Aprende pesos: produto em uso, detalhe, brilho, vertical, cenas, duração.
  Retreinar demora milissegundos e corre em qualquer CPU.
- **Regras do padrão aprovado:** banda inferior, sem #pub no vídeo, preço
  visível, voz nossa v1, música baixa, duração pela voz, cortes em cenas.
- **O que não é:** não é um LLM, não gera vídeo, não "vê" como uma pessoa.
  A análise visual é ffprobe/ffmpeg (cenas) + Pillow (brilho/detalhe em
  thumbnails de 160 px). "Em uso" ainda é heurística por nome/origem.
- **Fine-tune/LoRA de modelo grande nesse PC:** não compensa. Sem GPU,
  11,8 GB RAM e 21 GB livres, treinar mesmo um modelo de 1–3B em CPU são
  horas a dias por época, com risco de bloquear o PC, e o ganho para
  escolher cortes seria pequeno face ao modelo pequeno + regras. Inferência
  de um modelo local pequeno já existe (Ollama qwen3.5:2b, 2,7 GB), mas
  carregá-lo pesou e a ligação caiu no teste; usar só opcionalmente, em
  fila, nunca ao mesmo tempo que render.
- **Dataset para melhorar:** cada anúncio aprovado/rejeitado pelo Wagner
  vira exemplos (clip, características, aprovado 0/1, motivo). Com 50–100
  exemplos reais o modelo pequeno fica fiável a ordenar clips. Para o
  realizador "ver" melhor, o passo seguinte leve é um modelo de visão
  pequeno em CPU só sobre thumbnails, em fila curta, não sobre vídeo inteiro.

## Otimização para PC simples sem gráfica (medido)

- Fila sequencial, um agente de cada vez; nada em paralelo a competir por CPU.
- Cache de análise em disco: realizador 7,01 s na primeira corrida ->
  0,01 s com cache. Montador 0,02 s. Áudio/texto ~0,1 s.
- Render é o passo pesado: revisor ~12–28 s para 13,8 s de vídeo
  (veryfast, crf 23, 4 threads). Memória do Python da equipa: pico 2,7 MB
  (tracemalloc; ffmpeg/melt à parte, centenas de MB).
- Thumbnails de 160 px, deteção de cenas só em vídeo, sem render
  desnecessário: o MLT editável é a entrega principal, mp4 é prova.

## Como usar

```
cd C:\Users\Emily\ia-editor-local
python equipa.py anuncio-exemplo-pc.json exemplo-equipa
python editor_ia.py treinar feedback-semente.json modelo.json
python editor_ia.py analisar clip.mp4 imagem.jpg
```

Para um anúncio novo: copiar `anuncio-exemplo-pc.json`, trocar nome, preço,
voz, música e clips. O Wagner aprova/chumba, o feedback entra em
`feedback-semente.json` (ou ficheiro novo) e retreina-se em milissegundos.

## Hermes

Ver `GUIA-HERMES.md`: neste PC limpo não há Hermes instalado; o Hermes do
Wagner está noutro PC, com o Visão. Aqui há Ollama com qwen3.5:2b.

## Fila de agentes + rato unico (2026-12-26, "Da-lhe" do Wagner)

Plano: Coordenação local agentes locais em PC simples sem grafica;
Visao entra com poder grafico quando preciso. `fila_agentes.py` liga a
equipa existente a fila:

- Realizador, Audio e Texto/Arte pensam/preparam em paralelo (threads).
- Todos os pedidos ao Olhos e Maos passam por `RatoUnico` (1 worker):
  so um clica de cada vez no rato real; espera/execucao registadas.
- Painel so no tray (v2.5), rato so quando agir (idle desligado).
- Registo por agente em `logs/<agente>.txt`, geral em `REGISTO-FILA.txt`,
  tempos/prova em `relatorio-fila.json`.

Prova no PC limpo (anuncio Tapo C210, projeto MLT editavel aberto no
Shotcut, timeline V1/A1 visivel): total 33,04 s; preparacao paralela
0,11 s de parede; montador 0,007 s; revisor/render 25,99 s, APROVADO
(1080x1920, 13,8 s, audio, frames sem preto). Rato: 11 pedidos,
maximo simultaneo 1, sobreposicoes 0. Tres cliques reais pedidos ao
mesmo tempo na timeline foram serializados: Audio esperou 0 s,
Texto/Arte 1,40 s, Revisor 2,74 s; cada clique ~1,3 s com foreground
Shotcut verificado. Nada publicado, nada enviado ao Visao.

Uso: `python fila_agentes.py anuncio-exemplo-pc.json exemplo-fila`
