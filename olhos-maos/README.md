# Olhos e Maos (Visao PC) v2.5-minimizar-tray

Agente local de visao/controlo: janelas, captura, controlos UIA, clique por nome/coordenadas, texto Unicode, teclas, abrir programa, painel visivel e log com hora.

- Escuta so `127.0.0.1:18765`, token local em `token.txt` exigido. Varios pedidos JSON-lines na mesma ligacao reutilizada.
- Corre na sessao interativa (tarefa `OlhosEMaos`, LogonType Interactive, Limited, 12h) — por SSH (sessao 0) captura/UIA falham.
- Tray sem janela: `OLHOS-MAOS-TRAY.vbs`. O menu fala JSON direto ao agente (ping/stats), sem CLI. Painel so quando atua.
- VNC: `vnc_persist.py` sessao RFB unica via tunel SSH, VNC so loopback 5900, primeiro frame completo depois incrementais.
- Instalar: `INSTALAR-OLHOS-MAOS.ps1` (Pillow; ffmpeg Gyan + yt-dlp via winget).

## Eficiencia v2

- `batch ping windows log` ou `batch --stdin` (array/JSON-lines com args): uma so ligacao, `ms` por comando + `total_ms`.
- Worker PowerShell UIA persistente (`uia-worker.ps1`, arranca com o servico, timeout 25s, um reinicio automatico): `controls`/`value` repetidos sem arrancar PowerShell novo.
- Cache curta: janelas 0.4s, controlos 2s, texto 0.8s; clique/tecla/escrita/foco/abrir limpa. Resposta marca `cached`.
- Captura: `shot [--window T|--region x0,y0,x1,y1] [--scale 0.5] [--format jpg] [--quality small] [saida]`; PNG nivel 1 por omissao.
- Foco verificado por polling ate 0.8s; clique devolve cursor + janela em primeiro plano.
- `--fast` opcional (omissao visivel/acompanhavel), `--timeout N` com erro claro, CLI UTF-8, `stats` (pedidos, cache hits, chamadas/reinicios UIA, pid do worker).

## Rato humano v2.1 (padrao)

- Trajetoria curva Bezier com ease-in-out e duracao por distancia; hover/pausa (0,28-0,48 s) antes de clicar; trajetoria registada na resposta/log.
- v2.5: sem idle/movimento constante; rato so desliza com proposito, hover breve, clica e para. Painel recolhido no system tray, estado/porta no menu.
- Cede ao utilizador: se mexeres no rato durante a trajetoria, hover ou movimento continuo, para, nao clica e regista `user_yields`.
- Escrita com ritmo humano: SendInput Unicode carater a carater, pausas variadas (maiores em espacos/pontuacao).
- `mouse human` e o padrao; `mouse fast`/`--fast` so quando expresso. `mouse status`/`stats`/`ping` mostram modo, tarefa, idle, cedencias, cliques.
- Tray: Estado do rato/tarefa + Ligar/Desligar movimento continuo (JSON direto).

CLI: `[--timeout N] [--fast] ping|stats|windows|shot|controls T|value T|focus T|click-name T Nome|click-xy X Y|move-xy X Y|mouse human|fast|status|task start|stop|status|idle on|off|status|type texto|key enter|open prog|log|batch ...`

Sem rede externa, sem passwords, sem apagar/alterar config sem utilizador. Nao atua em ecra de bloqueio/UAC.

## Parar Agente (botao flutuante + tecla)

- `parar_agente.py`: pillula flutuante no canto inferior direito, circulo
  vermelho com X + "Parar Agente" (como a pillula "A pensar"). Clique para
  ja as acoes (termina o processo do agente, mesmo a meio de clique/escrita);
  parado, fica verde "Ligar Agente" e clique rearranca pela tarefa OlhosEMaos.
  Arrastar move a pillula; botao direito fecha o botao. Nao rouba o foco.
- Tecla global **Ctrl+Alt+P** e atalho "Parar Agente" no ambiente de trabalho
  alternam parar/ligar mesmo sem a pillula aberta.
- Instalar: `INSTALAR-PARAR-AGENTE.ps1` (tarefa OlhosEMaosParar no logon +
  atalho com tecla). Nao altera o `olhos_maos.py`.
