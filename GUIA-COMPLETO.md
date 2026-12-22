# Guia completo — replicar exatamente o que foi feito

Este guia reproduz, passo a passo, a configuração montada em
22 de dezembro de 2026: um assistente de IA a operar um PC Windows
como opera um navegador — ver o ecrã, clicar, escrever, correr
comandos — com acesso revogável e nada exposto à internet.

## 0. O que precisas

- PC Windows 11, conta de administrador.
- Conta Tailscale (grátis) e conta Google para o Gemini CLI.
- Node.js 20+ para o Gemini CLI.
- Opcional: Unsloth Studio local para modelos locais, UI-TARS Desktop.

## 1. Instalação de um clique

Dois cliques em `instalador/INSTALAR-VISAO-PC.bat`, aceita o
administrador. Instala e configura:

1. **Tailscale** e liga à tua rede privada (`tailscale up`).
2. **OpenSSH Server**, serviço automático, para comandos remotos.
3. **UltraVNC**, serviço automático, firewall do servidor restrita
   aos endereços Tailscale (`100.64.0.0/10`), regras do viewer
   desligadas.
4. **Gemini CLI** (`npm install -g @google/gemini-cli`).
5. Scripts `VISAO-LIGAR-ACESSO` e `VISAO-DESLIGAR-ACESSO` no ambiente
   de trabalho e o proxy Gemini local na pasta do utilizador.

## 2. Chave SSH do assistente

O assistente gera um par de chaves e a chave pública entra em
`C:\ProgramData\ssh\administrators_authorized_keys` e em
`%USERPROFILE%\.ssh\authorized_keys`, com permissões restritas.
Sem palavra-passe, só pela rede Tailscale. Revogar: apagar a linha
da chave e/ou parar o serviço `sshd`.

## 3. Palavra-passe VNC

Nas definições do UltraVNC Server, separador Security, define a
palavra-passe VNC (só os primeiros 8 caracteres contam). Quem opera
o PC precisa de a conhecer; nunca a ponhas em ficheiros do projeto
nem em chats. O cliente VNC lê-a da variável de ambiente
`VNC_PASSWORD`.

## 4. Operar o PC como no navegador

O cliente em `cliente/vnc.py` fala o protocolo RFB com o UltraVNC
dentro do Tailscale: autentica, recebe a imagem do ecrã, envia rato
e teclado. O ciclo de trabalho é sempre:

1. Captura do ecrã.
2. Confirmar a janela e a aba em primeiro plano.
3. Uma ação de cada vez: clicar, escrever, arrastar.
4. Nova captura para confirmar o resultado.

Regras aprendidas a sério:

- Confirmar o que já está aberto antes de abrir outra janela.
- Documento novo e vazio para testes; nunca escrever num ficheiro
  que já estava aberto.
- Desenhar significa desenhar com o rato na tela, não gerar imagem
  por código e colar.
- Dizer o método honesto: captura por script não é VNC.
- Apagar só com lista aprovada, confirmação e registo.
- Dois monitores: confirmar em qual a janela está e trazê-la para o
  monitor principal antes de clicar.
- Janela de administrador por cima não pode ser movida pela sessão
  normal; deslocar a janela alvo para área visível.

## 5. Gemini CLI como agente local

- Instalar: `npm install -g @google/gemini-cli`.
- Contexto global em `%USERPROFILE%\.gemini\GEMINI.md` com as regras
  do projeto: edição pontual, nunca reescrever ficheiros inteiros,
  verificar antes de dizer pronto, apagar só aprovado.
- `settings.json`: `general.defaultApprovalMode = auto_edit`
  (edições automáticas, comandos ainda pedem aprovação; sem yolo),
  modelo fixo de baixo custo para volume, autenticação por chave
  API do AI Studio colada diretamente no campo do Gemini CLI.
- Pedidos curtos e pesquisas pontuais: limites gratuitos de tokens
  por minuto estouram ao reler ficheiros grandes.

## 6. Modelo local no Unsloth

- Unsloth Studio em `http://127.0.0.1:8888`, API em `/v1`, backend
  CUDA, chave na variável de ambiente `UNSLOTH_API_KEY`.
- Troca automática de modelo por requisição e descarregamento
  automático **desligados**: a API usa o modelo carregado. O nome
  `fast-chat` significa “o modelo que estiver carregado”.
- Ferramentas em modo lean para modelos locais pequenos.
- Escolha de modelo: multimodal para fotos, modelo de código para
  programar, modelo rápido com boas ferramentas para tarefas.

## 7. Gemini CLI com modelo local

`cliente/proxy-gemini-unsloth.py` escuta em `127.0.0.1:4000`,
traduz pedidos no formato Gemini para OpenAI-compatível e chama o
Unsloth com `fast-chat`. Arranca com o script de ligar acesso.
Nota honesta: esta via ficou por provar de ponta a ponta; a via
sólida para modelo local são agentes com provider OpenAI-compatível
nativo, como OpenCode ou Hermes apontados ao Unsloth.

## 8. Treinar agentes de construção

Regras que evitam os danos vistos em construtores automáticos:

- Nunca reescrever um ficheiro existente inteiro; edição pontual.
- Reler depois de editar e confirmar linhas e tamanho; queda
  drástica é parar e reportar dano.
- Compilar não prova que abre; abrir a janela e ver conteúdo.
- Janela branca ou página base inalterada não é entrega.
- Pedido de construção sem edição de ficheiro é turno falhado.
- Enumerados exatos em minúsculas; chamada falhada nunca se repete
  igual.
- Parar acima de cerca de 200 mil tokens sem alterações.
- Confirmar modelo carregado e contexto suficiente antes de começar.

## 9. Ligar e desligar

- Ligar: dois cliques em `VISAO-LIGAR-ACESSO.bat` — Tailscale, SSH,
  UltraVNC, proxy local e UI-TARS.
- Desligar: dois cliques em `VISAO-DESLIGAR-ACESSO.bat` — para SSH e
  UltraVNC e desliga o Tailscale. Acesso cortado até ligares outra
  vez.

## 10. Segurança

- Tudo dentro da rede privada Tailscale; nada exposto à internet.
- Firewall VNC só aceita origem Tailscale.
- Chaves e palavras-passe nunca em ficheiros, logs ou chats; só
  variáveis de ambiente e campos próprios.
- Nunca apagar sem lista aprovada; nunca enviar mensagens, publicar
  ou gastar dinheiro sem autorização expressa.
- Revogável: script desligar, parar serviços, apagar a chave SSH ou
  remover o dispositivo no Tailscale.

## 11. Problemas comuns

- **Captura VNC preta**: o servidor mandou só retângulos alterados;
  abrir ligação nova para imagem completa.
- **Imagem VNC lenta**: vem sem compressão; usar SSH para comandos e
  VNC para ver e clicar.
- **Clique não acerta**: janela noutro monitor ou tapada por janela
  de administrador; trazer para área visível e confirmar por captura.
- **Gemini CLI sem quota**: modelo forte esgota o nível gratuito;
  fixar modelo leve e pedidos pequenos.
- **Agente diz pronto sem fazer**: exigir ficheiro alterado, linhas
  antes/depois e verificação visual.
