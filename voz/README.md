# Voz nossa v1 — SuperOfertas (local, PC limpo)

Decisão do Wagner (2026-12-26): criar uma voz nossa treinada
localmente, adulta masculina rouca e grave tipo Santa, pronúncia
portuguesa correta. Tudo local no PC limpo DESKTOP-N7Q161I, sem
tokens de geração; tokens só para operar rato/teclado, janela de
trabalho visível à frente com Olhos e Mãos.

## O que é a v1
- Base: Kokoro-82M Q8_0 GGUF local via audiocpp/Unsloth (CPU),
  mistura de vozes `pm_santa+pm_alex` (blend suportado pelo servidor local, provado: audio difere da base pm_santa), idioma do modelo pt-br, velocidade 0.98.
- Dicionário de pronúncia nosso (`dicionario-pronuncia.json`):
  checkout = `tchécáute` (aprovado perfeito, não alterar),
  link = `linque`, cêntimos = `séntimos`,
  choro do bebê = `chóru do bebê`, Tapo C210 = `tápo cê duzentos e dez`,
  soundcore P31i = `sáundicór pê trinta e um i`, Philips = `fílips`.
- Pós-processo local ffmpeg: pitch 0.97 (rubberband, tom mais
  grave), graves +2 dB a 110 Hz, loudnorm -16 LUFS. É isto que
  torna a v1 distinta da Santa pura, mantendo o tom rouco/grave.
- Mistura de vozes (blend): `pm_santa+pm_alex` funciona no servidor
  local e difere da base; formas com virgula/opcao foram recusadas
  (500/400). Registo em `voz-nossa-resultados.txt`.
- Verificação: transcrição Whisper local (ggml-base, pt) de cada
  amostra, registada no mesmo ficheiro de resultados.

## Como gerar com ela (local, nesse PC)
1. Janela visível: abrir `TRABALHO-VOZ-NOSSA.txt` no Bloco de
   Notas e trazê-la para a frente com Olhos e Mãos.
2. Correr `python C:\Users\Emily\reels-so\voz-nossa\gerar_voz_nossa.py`
   — gera amostras em `voz-nossa\amostras\`, regista cada passo na
   janela visível e em `voz-nossa-resultados.txt`, transcreve com
   Whisper local.
3. Para texto novo: aplicar o dicionário, gerar pm_santa+pm_alex a 0.98 e
   o mesmo pós-processo ffmpeg. Preços sempre por extenso.

## Plano de treino fino real (honesto, este hardware)
Hardware: i5-9500T, ~12 GB RAM, sem NVIDIA. Treino fino completo
de um modelo TTS aqui é lento e arriscado; caminho realista:
1. **Agora (v1)**: base + dicionário + pós-processo (feito).
   Melhoria contínua = crescer o dicionário com cada palavra que
   o Wagner apanhar mal pronunciada e retestar com Whisper local.
2. **Dataset nosso**: gravar/gerar 30–60 min de frases portuguesas
   no tom pretendido (frases de reels + palavras difíceis),
   transcritas e limpas localmente. Sem dataset limpo, treino
   fino só piora a pronúncia.
3. **Ferramenta viável em CPU**: Piper (treino VITS pequeno) ou
   fine-tune leve Kokoro/StyleTTS2 em CPU por sessões curtas
   (horas a dias neste i5, não minutos); avaliar cada checkpoint
   com Whisper local + ouvido do Wagner antes de substituir a v1.
4. **Não prometer**: voz clonada perfeita nem treino rápido neste
   PC. Se um dia houver GPU, o mesmo dataset serve para treino
   fino a sério sem recomeçar.

## Limites
- O modelo fala pt-br; o dicionário corrige os casos conhecidos,
  palavras novas podem tropeçar — testar antes de publicar.
- A janela visível disputa o ecrã com o Chrome Amazon de outro
  trabalho; coordenar em fila, nunca escrever ao mesmo tempo.
