# Como conectar a IA ao PC novo

Sim, mesmo sendo amador: o instalador faz a parte técnica. Só há
quatro coisas que nenhuma automação pode fazer por ti, porque são
as tuas contas e as tuas chaves.

## O que o instalador faz sozinho

Instala e configura Tailscale, OpenSSH Server, UltraVNC com
firewall restrita, Gemini CLI se houver Node.js, e põe os scripts
ligar/desligar no ambiente de trabalho.

## O que só tu podes fazer (5 minutos)

1. **Login no Tailscale** quando o navegador abrir, com a tua conta.
   O PC entra na tua rede privada.
2. **Convidar o assistente para a rede**: no painel do Tailscale,
   partilha o dispositivo ou convida o utilizador do assistente.
   Sem isto, ele não vê o PC.
3. **Chave SSH do assistente**: ele dá-te uma linha de chave pública.
   Cola-a em `C:\ProgramData\ssh\administrators_authorized_keys`
   (o instalador cria a pasta). É a “fechadura” que só a chave dele
   abre, sem palavra-passe.
4. **Palavra-passe VNC**: define-a nas definições do UltraVNC Server
   e diz-la ao assistente por um canal seguro. Nunca a ponhas em
   ficheiros do projeto.

## Depois disso

- Dois cliques em `VISAO-LIGAR-ACESSO-v1.0.0.bat`: o assistente
  entra por SSH para comandos e por VNC para ver o ecrã, clicar e
  escrever, como num navegador.
- Dois cliques em `VISAO-DESLIGAR-ACESSO-v1.0.0.bat`: acesso cortado.
- Gemini CLI local: `gemini` no terminal, autentica com a tua chave
  API do AI Studio colada no campo dele.

## Requisitos honestos

- Windows 11 e conta de administrador.
- Node.js 20+ só para o Gemini CLI; sem Node, o resto funciona.
- UI-TARS e Unsloth são opcionais e instalam-se à parte; o guia
  completo explica onde entram.
