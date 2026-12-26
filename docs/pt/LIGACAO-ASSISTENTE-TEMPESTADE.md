# Ligar um segundo assistente (Tempestade) a um Visao PC

Este é o processo usado para ligar um segundo assistente de IA —
na nossa instalação, a Tempestade — a um PC que já tem o Visao PC,
e para os dois assistentes trabalharem juntos sem partilhar
segredos. Não contém endereços, chaves nem palavras-passe: todos
os valores são criados nas tuas máquinas e ficam lá.

## Papéis

- **Assistente principal (Visão):** trata do PC principal, do
  repositório e de aplicar as correções.
- **Segundo assistente (Tempestade):** testa num PC limpo / máquina
  virtual, reporta erros e dados de melhoria, e opera os outros
  PCs.
- **Dono:** aprova dispositivos, cola chaves públicas e decide o
  que é publicado. Nada é publicado nem apagado sem confirmação do
  dono.

Cada assunto fica na sua conversa. Os resultados dos testes são
reportados como **ESTADO / PROVA / FALTA / PRÓXIMO**, com registo,
para o assistente principal corrigir e voltar a testar.

## As duas aprovações do Tailscale (são separadas!)

Ligar um segundo assistente precisa de **duas aprovações
diferentes** no Tailscale. Confundi-las é a falha mais comum:

1. **O PC** faz login no Tailscale e é aprovado como dispositivo.
2. **O dispositivo do assistente** é aprovado na rede.

Aprovar um não aprova o outro. Se o assistente não vê o PC,
verifica os dois. Um dispositivo pendente aparece em **Machines**
na consola de administração do Tailscale
(`https://login.tailscale.com/admin/machines`); não há uma página
separada de "aprovar". Os links de aprovação são privados:
envia-os por canal seguro, nunca os publiques.

Ping/ICMP não prova nada aqui: o assistente chega ao PC por TCP
através do proxy do Tailscale. Só uma ligação TCP real (o SSH a
responder) prova que o caminho funciona.

## Módulo Ligação do assistente e código QR

O módulo **Ligação do assistente** do menu faz as verificações:

- confirma nome do PC, utilizador/administrador, estado do
  Tailscale, estado do SSH e se já há uma chave pública guardada;
- se o Tailscale estiver desligado, abre a página de
  login/aprovação no navegador (com limite de tempo, para o
  instalador nunca ficar preso);
- tem um campo para colar a chave pública SSH do assistente e um
  botão **Guardar chave** — valida o formato, guarda no ficheiro
  de chaves autorizadas certo para conta de administrador ou
  normal, nunca duplica e corrige as permissões;
- gera um **código QR** local e um resumo copiável com nome do PC,
  utilizador, estado/endereço Tailscale, estado do SSH e se a
  chave está guardada — **sem palavras-passe e sem chaves
  privadas, nunca**;
- tem um botão **Aprovar no Tailscale** que abre a página Machines.

A chave pública fica no PC; a chave privada nunca sai do
assistente. Não há janela de aprovação no SSH: a chave pública
guardada *é* a aprovação, e apagar essa linha revoga-a.

## SSH: chave completa vs chave só de túnel

- O **assistente principal** usa uma chave normal: comandos por
  shell e reencaminhamento de porta para o túnel VNC.
- Um **segundo assistente** que só precisa de ver o ecrã recebe uma
  **chave restrita**: só túnel para `127.0.0.1:5900`, sem shell.
  Se essa chave um dia vazar, não consegue correr comandos.

Confirma sempre o alvo antes de agir: `hostname` e `whoami` por
SSH, sem interação, com a chave. Testes de instalação fazem-se no
PC limpo de teste, nunca no PC de trabalho.

## VNC pelo túnel SSH

O UltraVNC escuta **só em localhost** (`127.0.0.1:5900`), a porta
do viewer web `5800` está fechada e não há palavra-passe VNC para
partilhar: o acesso é a chave SSH + túnel sobre o Tailscale. Nunca
exponhas a porta 5900 para fora de localhost nem cries regra de
firewall de entrada para ela.

Prova de que está certo: a lista de sockets mostra a `5900` só em
`127.0.0.1` (ou `::1`), a `5800` fechada, e o túnel responde com
o banner RFB. Uma sessão VNC que chega pelo túnel aparece
localmente como "este PC (túnel local)"; quem entrou mesmo vê-se
na linha do SSH.

## Ver quem está ligado

O monitor **Conexões do PC** mostra quem está ligado agora (SSH,
VNC, RDP e os serviços locais de IA), com o nome do aparelho
quando vem pela Tailscale. O som e o pop-up disparam **só em
ligações realmente novas**: quem já está ligado no arranque é a
linha de base (sem alerta), sessões novas do mesmo aparelho não
voltam a alertar, e um aparelho que sai e volta dentro de 10
minutos não alerta outra vez. Entradas e saídas ficam registadas
com a hora.

## UI-TARS e serviços de segundo plano

O UI-TARS corre escondido junto ao relógio, sem janela na barra de
tarefas, e mostra-se/esconde-se pelo ícone sem ser morto. Os
serviços de segundo plano (Unsloth, ComfyUI, Ollama, OpenJarvis)
arrancam sem janelas visíveis; o trabalho do assistente fica
visível no ecrã para o dono acompanhar e aprender.

## Regras de segurança

- Nunca publicar nem guardar no repositório: chaves privadas,
  palavras-passe, chaves API, links de aprovação do Tailscale nem
  os endereços reais das máquinas na rede. As chaves públicas
  colam-se pelo módulo do menu, não vão para o repositório.
- Revogar a qualquer momento: apagar a linha do assistente no
  ficheiro de chaves autorizadas, parar `sshd` / `uvnc_service`,
  usar a opção desligar acesso do menu, ou remover o dispositivo
  no Tailscale.
- O assistente nunca apaga sem lista aprovada, nunca envia
  mensagens e nunca gasta dinheiro sem autorização expressa.
- Se o dono estiver remoto, não mexer em Tailscale, SSH ou VNC de
  forma que possa cortar a ligação; verificar a ligação antes e
  depois de qualquer mudança.
