# Visão PC v1.2.0

Português | [English](README.md)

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

![Separador Instalar: 18 componentes com estados reais](docs/images/visao-pc-install.jpg)

![Separador Definições: modelos locais e Olhos e Mãos (UI-TARS)](docs/images/visao-pc-settings.jpg)

![Botão flutuante vermelho Parar Agente](docs/images/stop-agent.jpg)

Olhos e Mãos a fazer uma tarefa real (Calculadora 12 x 34 = 408):

![Tarefa Calculadora do Olhos e Mãos](docs/images/eyes-hands-task.gif)

Menu compacto em ação (Principal, Instalar, Definições):

![Menu compacto em ação](docs/images/visao-pc-menu.gif)

Trava de paragem: premir **Parar Agente** grava uma trava persistente antes de
terminar o agente; depois ele recusa arrancar ou operar até o utilizador premir
explicitamente o botão verde **Ligar Agente** (cliques/teclas sintéticos são
ignorados), por isso nunca retoma sozinho.

![Botão vermelho Parar Agente](docs/images/red-button.png)

![Botão verde Ligar Agente](docs/images/green-button.png)

Tipo de conexão (Tailscale privado, túnel SSH com chave, VNC/Olhos e Mãos só loopback):

![Tipo de conexão](docs/images/09-connection-type.png)

Edição de vídeo local, agentes em fila e voz local:

![Timeline FilmCraft](docs/images/04-filmcraft-timeline.png)

![Timeline Shotcut](docs/images/05-shotcut-timeline.png)

![Agentes locais em fila](docs/images/07-local-agents-queue.png)

![Voz local](docs/images/08-local-voice.png)

## Instalação

1. Descarrega o ZIP da release **v1.2.0** (ou Code → Download ZIP da `main`) e extrai.
2. Dois cliques em `START-HERE.bat` para abrir o menu **Visão PC v1.2.0**, ou em `INSTALL-VISAO-PC.bat` para o instalador direto. Aceita o administrador.
3. Faz login no Tailscale quando o navegador abrir.
4. Sem palavra-passe VNC: o UltraVNC escuta só em 127.0.0.1 (password vazia, driver desligado) e o assistente entra por túnel SSH com chave.

O registo da instalação fica em `install-visao-pc.log`.

## Estrutura das pastas

A raiz fica pequena: `START-HERE.bat`, `INSTALL-VISAO-PC.bat`,
`README.md`, `README_PT.md` e `LICENSE`, mais quatro pastas —
`app/` (menu, ícone junto ao relógio, instalador e scripts
internos), `modules/` (eyes-hands, connections, agents, editing,
voice), `docs/` (guias em inglês, imagens e guias completos em
português em `docs/pt/`) e `assets/` (ícone). Sem lançadores
duplicados em português/inglês.

## Uso diário

- Atalho `VISAO-ENABLE-ACCESS` no ambiente de trabalho: liga Tailscale,
  SSH, UltraVNC, proxy local e UI-TARS.
- Atalho `VISAO-DISABLE-ACCESS`: para SSH e UltraVNC e desliga o
  Tailscale. O assistente deixa de ter acesso até ligares outra vez.
- Menu compacto (`MENU-VISAO-PC.ps1`, aberto por `START-HERE.bat`,
  `MENU-VISAO-PC.vbs` ou pelo ícone junto ao relógio), título
  **Visão PC v1.2.0**: abas
  **Principal / Instalar / Definições**, modelos locais nas
  Definições, registo maior junto aos botões, pontos verdes nos
  serviços locais de IA e botões **Ligar/Fechar UI-TARS relógio**.
  O UI-TARS fica escondido junto ao relógio, sem janela na barra de
  tarefas; `UITARS-TRAY.ps1` mostra/esconde sem o matar. Um só ícone:
  `VISAO-PC-TRAY.vbs` arranca `VISAO-PC-TRAY.ps1`. O módulo Ligação
  do assistente / QR não foi alterado.

## Cliente VNC

`app/vnc-client.py` é um cliente VNC mínimo em Python (autenticação,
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
passo toda a configuração: instalação, chave SSH, VNC só em
localhost por túnel SSH, operar o PC como no navegador, Gemini CLI,
modelo local no Unsloth, proxy local, segurança e problemas comuns.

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
pasta e faz dois cliques em **START-HERE.bat**. O menu Visão PC
v1.2.0 mostra opções simples, instala o que marcares e explica
cada passo. Depois, o ícone junto ao relógio abre o menu. Se algo
faltar, corre **app/check-requirements.ps1** e ele diz o que falta,
em linguagem simples.

## Release v1.2.0

Este é o pacote coerente v1.2.0: um só menu compacto
(`app/MENU-VISAO-PC.ps1`), um só ícone junto ao relógio, um só
lançador e um só instalador na raiz, lançadores
atuais sem sufixos de versões antigas, acentos corrigidos, deteção
FilmCraft/Shotcut, serviços destacados que não morrem ao fechar um
prompt e trava persistente **Parar Agente** que nunca fecha o menu
nem as Definições. Ver `docs/RELEASE-NOTES-v1.2.0.md`.
