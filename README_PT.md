# Visao PC

Portugues | [English](README.md)

Dar a um assistente de IA acesso completo e revogável a um PC Windows,
replicável com um único instalador.

## O que faz

Com dois cliques num instalador, o PC fica preparado para ser operado
remotamente por um assistente:

- **Tailscale** — rede privada entre o assistente e o PC, sem expor
  portas à internet.
- **OpenSSH Server** — comandos remotos com chave, sem palavra-passe.
- **UltraVNC** — ver o ecrã, mover o rato e escrever. Só localhost
  (`127.0.0.1:5900`, viewer web `5800` fechado); o assistente entra
  por túnel SSH sobre o Tailscale.
- **Gemini CLI** — agente de código local no PC.
- **Proxy Gemini local** — traduz o formato da API do Google para um
  modelo local compatível com OpenAI (ex.: Unsloth), para o Gemini CLI
  trabalhar offline com o teu modelo.
- **Scripts ligar/desligar** — dois cliques para dar acesso, dois
  cliques para o cortar.

## Capturas e demonstração

Capturas reais da versão local instalada (26 de dezembro de 2026), sem segredos:

![Menu compacto, separador Principal](docs/images/visao-pc-menu.jpg)

![Separador Instalar: 18 componentes com estados reais](docs/images/visao-pc-instalar.jpg)

![Separador Definições: modelos locais e Olhos e Mãos (UI-TARS)](docs/images/visao-pc-definicoes.jpg)

![Botão flutuante vermelho Parar Agente](docs/images/parar-agente.jpg)

Olhos e Mãos a fazer uma tarefa real (Calculadora 12 x 34 = 408):

![Tarefa Calculadora do Olhos e Mãos](docs/images/olhos-maos-task.gif)

Menu compacto em ação (Principal, Instalar, Definições):

![Menu compacto em ação](docs/images/visao-pc-menu.gif)

Trava de paragem: premir **Parar Agente** grava uma trava persistente antes de
terminar o agente; depois ele recusa arrancar ou operar até o utilizador premir
explicitamente o botão verde **Ligar Agente** (cliques/teclas sintéticos são
ignorados), por isso nunca retoma sozinho.

![Botão vermelho Parar Agente](docs/images/botao-vermelho-x-recorte.png)

![Botão verde Ligar Agente](docs/images/botao-verde-recorte.png)

Tipo de conexão (Tailscale privado, túnel SSH com chave, VNC/Olhos e Mãos só loopback):

![Tipo de conexão](docs/images/09-tipo-de-conexao.png)

Edição de vídeo local, agentes em fila e voz local:

![Timeline FilmCraft](docs/images/04-filmcraft-timeline.png)

![Timeline Shotcut](docs/images/05-shotcut-timeline.png)

![Agentes locais em fila](docs/images/07-agentes-locais-fila.png)

![Voz local](docs/images/08-voz-local.png)

## Instalação

1. Descarrega este repositório (Code → Download ZIP).
2. Dois cliques em `INSTALL-VISAO-PC.bat` e aceita o
   administrador.
3. Faz login no Tailscale quando o navegador abrir.
4. Sem palavra-passe VNC: o UltraVNC escuta só em 127.0.0.1 (password vazia, driver desligado) e o assistente entra por túnel SSH com chave.

O registo da instalação fica em `install-visao-pc.log`.

## Uso diário

- `VISAO-ENABLE-ACCESS-v1.0.0.bat` no ambiente de trabalho: liga Tailscale,
  SSH, UltraVNC, proxy local e UI-TARS.
- `VISAO-DISABLE-ACCESS-v1.0.0.bat`: para SSH e UltraVNC e desliga o
  Tailscale. O assistente deixa de ter acesso até ligares outra vez.
- Menu compacto (`MENU-VISAO-PC-COMPACTO.ps1`, também aberto como
  `MENU-VISAO-PC-v1.1.0.ps1` pelo ícone junto ao relógio): abas
  **Principal / Instalar / Definições**, modelos locais nas
  Definições, registo maior junto aos botões, pontos verdes nos
  serviços locais de IA e botões **Ligar/Fechar UI-TARS relógio**.
  O UI-TARS fica escondido junto ao relógio, sem janela na barra de
  tarefas; `UITARS-TRAY.ps1` mostra/esconde sem o matar. Um só ícone:
  `VISAO-PC-TRAY.vbs` arranca `VISAO-PC-TRAY.ps1`. O módulo Ligação
  do assistente / QR não foi alterado.

## Cliente VNC

`vnc.py` é um cliente VNC mínimo em Python (autenticação,
captura de ecrã, rato e teclado) usado pelo assistente para operar a
interface gráfica como num navegador: ver, clicar, escrever, confirmar.

## Segurança

- Nada fica exposto à internet: tudo dentro da rede privada Tailscale.
- VNC restrito a localhost, só por túnel SSH; porta 5800 fechada.
- Palavra-passe VNC vazia só em localhost; o acesso é a chave SSH + túnel. Nunca expor a porta 5900 para fora de localhost.
- Revogável a qualquer momento: script desligar, parar os serviços
  `sshd`/`uvnc_service`, ou remover o dispositivo no Tailscale.
- Regras do assistente: nunca apagar sem lista aprovada, nunca enviar
  mensagens nem gastar dinheiro sem autorização expressa.

## Licença

MIT. Ver [LICENSE](LICENSE).

## Guia completo

[COMPLETE-GUIDE_PT.md](docs/pt/COMPLETE-GUIDE_PT.md) reproduz passo a
passo toda a configuração: instalação, chave SSH, palavra-passe
VNC, operar o PC como no navegador, Gemini CLI, modelo local no
Unsloth, proxy local, treino de agentes, segurança e problemas
comuns.

## English

English version: [README.md](README.md).

Copyright (c) 2026 Wagner Guimarães Cilento Junior
(GitHub: Sabichin-hub).

## Criado e publicado pelo agente

Todo este repositório foi criado, documentado e publicado de forma
automatizada pelo agente Visão, a pedido do Wagner, na noite de
22 de dezembro de 2026: o agente operou o PC dele por SSH e VNC,
criou o repositório na conta dele, carregou os ficheiros, escreveu
a descrição, os tópicos e este guia, e confirmou o resultado. É a
prova viva do processo descrito aqui.

## UI-TARS

O UI-TARS Desktop faz parte do processo: é o agente local de
interface gráfica, lançado pelo script de ligar acesso, para tarefas
de visão e clique dentro do próprio PC com modelo local. O guia
completo explica onde entra e os limites: a visão e o clique do
assistente remoto são feitos pelo cliente VNC e por capturas, e o
UI-TARS fica como agente gráfico local complementar.

## Para amadores: começar aqui

Não precisas de saber nada técnico. Descarrega o projeto, abre a
pasta e faz dois cliques em **START-HERE.bat**. O assistente de
instalação mostra opções simples, instala o que marcares e explica
cada passo. Depois, o ícone do olho junto ao relógio liga e desliga
o acesso. Se algo faltar, corre **CHECK-REQUIREMENTS-v1.0.0.bat**
e ele diz o que falta, em linguagem simples.

## Próxima release

Preparada, não publicada: menu compacto com abas e registo maior,
botões UI-TARS relógio provados no PC principal em 26 de dezembro
de 2026 (fechar: 0 processos; ligar outra vez: lançador junto ao
relógio + 4 processos UI-TARS, sem janela), iniciar todos os
serviços com o Windows, tarefas de arranque existentes preservadas
ao guardar, VNC localhost nas secções certas com prova dos sockets,
OpenSSH oficial Win32 e instalador idempotente com log de
verificação. Publicar só depois de o Wagner confirmar e de o teste
na máquina virtual Windows limpa passar. Ver RELEASE-NOTES-NEXT.md.
