# Teste em PC limpo — lista de verificação

Para testar amanhã num PC sem nada instalado. Marca cada passo.

## Antes
- [ ] PC Windows 11, conta de administrador, internet ligada.
- [ ] Conta Tailscale pronta para login.
- [ ] Descarregar o repositório: Code → Download ZIP e extrair.

## Instalação
- [ ] Dois cliques em INSTALAR-VISAO-PC.bat, aceitar administrador.
- [ ] Login no Tailscale quando o navegador abrir.
- [ ] Esperar o fim: registo em instalar-visao-pc.log sem erros.
- [ ] Confirmar serviços a correr: sshd e uvnc_service.
- [ ] Definir palavra-passe VNC nas definições do UltraVNC Server.
- [ ] Scripts ligar/desligar no ambiente de trabalho.

## Verificação
- [ ] Dois cliques em VISAO-LIGAR-ACESSO-v1.0.0.bat: tudo ligado.
- [ ] Assistente entra por SSH com chave, sem palavra-passe.
- [ ] Assistente vê o ecrã por VNC e clica num sítio combinado.
- [ ] Gemini CLI responde: gemini --version.
- [ ] Dois cliques em VISAO-DESLIGAR-ACESSO-v1.0.0.bat: acesso cortado.
- [ ] Assistente confirma que já não entra.

## Anotar
- Tempo total de instalação.
- Erros ou pedidos inesperados, com captura.
- O que faltou para replicar exatamente.
