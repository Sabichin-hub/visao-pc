# Guia completo

## 1. O que é
O Visao PC dá a um assistente de IA acesso completo e revogável a
um PC Windows: SSH para comandos, VNC para ver o ecrã, mover o rato
e escrever, tudo dentro da rede privada Tailscale.

## 2. Requisitos
Windows 11, conta de administrador, internet. Node.js 20+ só para o
Gemini CLI. UI-TARS e Unsloth são opcionais. Ver REQUIREMENTS_PT.md.

## 3. Instalação
1. Descarrega o ZIP do repositório e extrai.
2. Dois cliques em START-HERE.bat para o menu, ou INSTALL-VISAO-PC.bat.
3. Aceita administrador, escolhe o que instalar, login no Tailscale.
4. Define a palavra-passe VNC nas definições do UltraVNC Server.

## 4. Chave SSH
Cola a chave pública do assistente em
`C:\ProgramData\ssh\administrators_authorized_keys`.

## 5. Uso diário
VISAO-ENABLE-ACCESS-v1.0.0.bat liga Tailscale, SSH, UltraVNC,
UI-TARS e o ícone do relógio. VISAO-DISABLE-ACCESS-v1.0.0.bat corta.

## 6. Menu e relógio
MENU-VISAO-PC-v1.0.0.ps1 instala o escolhido, liga/desliga acesso,
inicia tudo, verifica estado e guarda definições de modelos locais.
Dois cliques no ícone do relógio abrem o menu.

## 7. Modelos locais
Unsloth em http://127.0.0.1:8888/v1, Ollama em
http://127.0.0.1:11434/v1, modelo fast-chat, modelo Gemini
gemini-3.5-flash-lite. Definições em visao-pc-config.json.

## 8. Gemini CLI
Agente de código local. Autentica com a tua chave API do AI Studio
no campo dele. Nunca ponhas chaves em ficheiros do projeto.

## 9. Cliente VNC
vnc.py é um cliente VNC mínimo em Python: autenticação, capturas,
rato e teclado. Dependências: `pip install -r requirements.txt`.

## 10. Segurança
Nada exposto à internet. Firewall VNC restrita ao Tailscale.
Revoga a qualquer momento: script desligar, parar sshd e
uvnc_service, ou remover o dispositivo no Tailscale. Nunca apagar
sem lista aprovada; nunca enviar mensagens nem gastar dinheiro sem
autorização expressa.

## 11. Problemas comuns
Corre CHECK-REQUIREMENTS-v1.0.0.bat. Verifica login Tailscale,
serviços sshd e uvnc_service, palavra-passe VNC e firewall.

## 12. UI-TARS em detalhe
Agente gráfico local lançado pelo script de ligar acesso. A visão e
o clique remotos são SSH, capturas e VNC; o UI-TARS é complementar
e funciona no formato nativo Thought/Action.

## 13. Publicação automatizada
Este repositório foi criado e publicado pelo próprio agente, a
pedido do dono, operando o PC por SSH e VNC e o navegador com a
sessão dele, verificado pela API do GitHub.
