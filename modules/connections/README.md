# Conexões do PC

Ferramenta só de leitura: mostra quem está ligado ao PC e avisa quando entra uma ligação nova de acesso remoto. Não bloqueia, não corta e não altera nenhuma ligação.

## O que mostra

- Ligações estabelecidas nas portas: SSH (22), VNC (5900), VNC Web (5800), RDP (3389), Ollama (11434), ComfyUI (8188), Unsloth (8888), MoneyPrinter (8501) e Kokoro (8880).
- O IP de quem ligou e o nome do aparelho quando vem pela Tailscale.
- Estado dos serviços Tailscale, sshd e UltraVNC, e quantos processos UI-TARS estão a correr.
- VNC por túnel SSH aparece como «este PC (tunel local)»; quem entrou aparece na linha SSH com o IP/nome Tailscale.

## Alertas

- Verificação a cada 5 segundos.
- Alerta (balão junto ao relógio + som) **só para ligações realmente novas** SSH/VNC/RDP: quem já estava ligado no arranque nunca alerta; várias sessões do mesmo aparelho (por exemplo comandos SSH seguidos) contam como a mesma ligação e não repetem o aviso; se o mesmo aparelho sair e voltar dentro de 10 minutos, também não volta a alertar. No máximo um balão e um som por verificação.
- Registo em `%USERPROFILE%\visao-local\conexoes-pc.log` com ENTROU/SAIU e hora.
- Ícone junto ao relógio: duplo clique abre a lista; botão direito tem Abrir, Atualizar e Sair. Fechar a janela só esconde.

## Como usar

1. Duplo clique em `Connections.vbs` (arranca escondido, só ícone junto ao relógio e a janela da lista).
2. Para arrancar com o Windows e criar atalho no ambiente de trabalho, correr uma vez:
   `powershell -ExecutionPolicy Bypass -File .\Connections.ps1 -InstallStartup`
3. Para ver a lista uma vez no terminal: `powershell -ExecutionPolicy Bypass -File .\Connections.ps1 -Once`

Exemplo: o assistente entra por SSH → aparece balão «Nova ligacao: SSH — Entrou o assistente (100.x.x.x) na porta 22» e fica registado no log.
