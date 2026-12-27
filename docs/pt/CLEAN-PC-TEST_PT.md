# Teste em PC limpo — lista de verificação

Para testar amanhã num PC sem nada instalado. Marca cada passo.

## Antes
- [ ] PC Windows 11, conta de administrador, internet ligada.
- [ ] Conta Tailscale pronta para login.
- [ ] Descarregar o repositório: Code → Download ZIP e extrair.

## Instalação
- [ ] Dois cliques em INSTALL-VISAO-PC.bat, aceitar administrador.
- [ ] Login no Tailscale quando o navegador abrir.
- [ ] Esperar o fim: registo em install-visao-pc.log sem erros.
- [ ] Confirmar serviços a correr: sshd e uvnc_service.
- [ ] Confirmar UltraVNC só em 127.0.0.1:5900 e porta 5800 fechada.
- [ ] Scripts ligar/desligar no ambiente de trabalho.

## Verificação
- [ ] Dois cliques em VISAO-ENABLE-ACCESS.bat: tudo ligado.
- [ ] Assistente entra por SSH com chave, sem palavra-passe.
- [ ] VNC só a escutar em `127.0.0.1:5900`; porta `5800` fechada
      (`Get-NetTCPConnection -LocalPort 5900,5800 -State Listen`).
- [ ] Assistente abre túnel SSH (`-L 5901:localhost:5900`), vê o
      ecrã por VNC através dele e clica num sítio combinado.
- [ ] Palavra-passe VNC obrigatória. Tipos de segurança RFB
      observados no PC limpo: 17 (Ultra), 117 e 2 (autenticação
      VNC); o tipo 1 (None) não foi oferecido, por isso acesso sem
      palavra-passe NÃO está provado — nunca assumir.
- [ ] Gemini CLI responde: gemini --version.
- [ ] Dois cliques em VISAO-DISABLE-ACCESS.bat: acesso cortado.
- [ ] Assistente confirma que já não entra.

## Anotar
- Tempo total de instalação.
- Erros ou pedidos inesperados, com captura.
- O que faltou para replicar exatamente.

## Verificado no PC limpo de teste — 25 de dezembro de 2026

Dados de teste para melhoria; correções aplicadas
pela Visão.

Passou / testado:
- [x] Tailscale ligado e entrada SSH por chave testada.
- [x] Menu da altura presente, com Stop everything, checkboxes de serviços
      de IA local e opção de instalar o UI-TARS.
- [x] Ollama instalado e a responder localmente.

A correr, mas ainda não usado/provado de ponta a ponta:
- [ ] UI-TARS a correr na sessão do utilizador — ainda não usado numa
      tarefa real.
- [ ] Serviço UltraVNC a correr — ainda sem ligação VNC feita.

Instalado, mas ainda não funciona:
- [ ] OpenJarvis: só existe o atalho; falta o comando `jarvis` no PATH,
      por isso ainda não arranca.
- [ ] Unsloth Studio instalado, mas sem correr nem responder; carregar
      um modelo no ecrã continua por provar neste PC
      (sem GPU NVIDIA, só CPU).

Não afirmar replicação completa enquanto estas caixas não estiverem
todas marcadas no PC limpo com o ZIP atual.
