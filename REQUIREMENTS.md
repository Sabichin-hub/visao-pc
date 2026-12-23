# Requisitos — tudo o que é preciso

## Sistema
- Windows 11, conta de administrador, internet.
- PowerShell 5.1 ou superior (vem com o Windows).

## Programas instalados pelo menu/instalador
- Tailscale (rede privada) — login com a tua conta.
- OpenSSH Server (comandos remotos) — chave pública do assistente.
- UltraVNC (ecrã, rato, teclado) — palavra-passe definida por ti.
- Gemini CLI (agente local) — precisa Node.js 20+.
- UI-TARS Desktop (agente gráfico local) — opcional, site oficial.
- Unsloth Studio (modelo local) — opcional, para IA local.

## Python (cliente VNC e proxy)
Ver `requirements.txt`: cryptography e Pillow.
Instalar: `pip install -r requirements.txt`

## Ao ligar o acesso, abrir/forçar tudo
1. Tailscale: serviço + janela/ícone (tailscale-ipn.exe).
2. SSH: serviço sshd a correr.
3. UltraVNC: serviço uvnc_service a correr.
4. UI-TARS: aplicação aberta.
5. Proxy Gemini local: porta 4000, se usado.
6. Ícone Visão PC no relógio.

## Verificar
Corre `VERIFICAR-REQUISITOS-v1.0.0.bat`: mostra o que está
instalado, a correr, ou em falta, sem alterar nada.
