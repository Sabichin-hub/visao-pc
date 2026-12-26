# Diretrizes para nova release do Visão PC — padrão de configuração
Data: 2026-12-25. Origem: confirmações e instalações provadas no PC limpo DESKTOP-N7Q161I (Emily, Tailscale 100.106.111.121), a pedido do Wagner.

## Regra de trabalho visível (nova, obrigatória no guia)
- Todo o trabalho no PC do utilizador deve ser visível no ecrã: janelas a abrir e fechar, movimentos acompanháveis, ritmo lento com pausas, um passo de cada vez.
- Nada de instalações escondidas em segundo plano nem PowerShell silencioso quando a interface/navegador serve; se um download já estiver a meio, mostrar o progresso em janela visível.
- O utilizador deve conseguir ver, corrigir a meio e confirmar; sucesso declara-se componente a componente com prova.

## Menu Visão PC
- Checkbox "Start with Windows / Iniciar com o sistema": cria/remove atalho Startup do tray; estado inicial reflete o atalho.
- Checkbox "Start all services with Windows / Iniciar todos os serviços com o sistema": arranque de todos os serviços com o Windows (não botão imediato; esse já existia), via atalho Startup que lança o menu escondido com parâmetro de arranque reutilizando a função de iniciar tudo, log visao-pc-startup.log com data/hora.
- Serviços geridos: Tailscale, SSH, UltraVNC, UI-TARS, tray, Ollama, ComfyUI, OpenJarvis, Unsloth, com log do que arrancou/já corria/não encontrado/falhou, incluindo falhas de UI-TARS e tray (antes silenciosas).

## Serviços e caminhos padrão
- Unsloth: tarefa agendada VisaoUnslothStart obrigatória; lançador visao-local\start-unsloth.ps1 muda para pasta do utilizador antes de chamar studio -p 8888 (recusa correr de pasta de sistema); log visao-local\unsloth-start.log; porta 8888.
- ComfyUI: visao-local\ComfyUI + visao-local\ComfyUI.bat, main.py --cpu --listen 127.0.0.1 --port 8188, log visao-local\comfy.log; sem NVIDIA é lento, sem modelos pesados por defeito.
- Ollama 11434; OpenJarvis: corrigir caminho OpenJarvis.bat em falta no log de arranque.
- Arranque provado em reinício: atalhos Startup Ollama/Tray/Serviços, portas 11434/8888/8188 a responder (~94 s), VNC loopback.

## VNC seguro padrão
- UltraVNC só 127.0.0.1:5900, 5800 fechada, acesso só por túnel SSH autenticado por chave, sem palavra-passe VNC, firewall VNC desativada.
- ultravnc.ini limpo: passwd/passwd2 vazios na secção [UltraVNC] (não em [admin] — essa foi a causa de não oferecer None), [admin] LoopbackOnly=1, AllowLoopback=1, AuthRequired=0, HTTPConnect=0, SocketConnect=1, PortNumber=5900, EnableDriver=0, EnableHook=1, InputsEnabled=1, MSLogonRequired=0, UseDSMPlugin=0. Backup datado antes de alterar.
- Prova: tipos [17,117,1], entrada pelo túnel, captura 1920x1080. Nota: UDP 5900 em todas as interfaces é comportamento do UltraVNC, documentar.
- Chave de outra IA autorizada só para túnel: restrict,port-forwarding,permitopen="127.0.0.1:5900", sem shell, em C:\ProgramData\ssh\administrators_authorized_keys (admin).

## UI-TARS + Unsloth padrão
- UI-TARS Desktop: preset Hugging Face for UI-TARS-1.5, VLM Base URL http://127.0.0.1:8888/v1, VLM Model Name fast-chat, chave API criada dentro do Unsloth (Definições > API), nunca em chat/repo; Check Model Availability tem de passar antes de guardar.
- fast-chat é alias/nome não registado: Unsloth serve o modelo carregado. Modelo leve recomendado para PC sem NVIDIA/12 GB: Qwen2.5-VL-3B-Instruct GGUF Q4_K_M + mmproj-F16 (~3,2 GB download, ~4-4,5 GB RAM, contexto 8192 CPU). UI-TARS-1.5-7B GGUF Q4 (6,0 GB, ~9,56 GiB VRAM) só com GPU.
- Se campos ficarem bagunçados: backup das definições, repor padrão visível, janela maximizada/estável, campo a campo com captura de verificação, colar valores exatos em vez de escrever tecla a tecla quando perde caracteres.
- /v1/models 401 = falta chave válida, não modelo em falta.

## Captura de tela
- Removida do padrão por decisão do Wagner (2026-12-25): "A parte da captura de tela é desnecessária". Não incluir atalho de captura no padrão nem nos documentos da release.

## Correções anteriores a manter
- Duas aprovações Tailscale separadas (PC e assistente), pedido do assistente não aparece em Machines antes do link, Add device é caminho errado, link copiável/email confirmado/QR, sucesso = prova SSH whoami/hostname, componente a componente, nunca "tudo instalado" com linhas a não.
- Confirmar PC alvo antes de aprovar; testes só no PC limpo, nunca no funcional.
- Tutorial túnel SSH em PDF já entregue; incluir no guia.

## Pedido à Visão
Aplicar estas diretrizes ao repositório, atualizar todos os documentos de configuração (guia, README PT/EN, ferramentas para outras IAs, mapa de ferramentas), fazer nova release com notas de versão, e devolver confirmação curta ESTADO/PROVA/FALTA/PRÓXIMO com referência da publicação. Sem passwords, chaves privadas nem chaves API em nenhum ficheiro.

## Automação e independência (pedido do Wagner, 2026-12-25)
"Quero que todo este processo nosso seja feito de forma mais independente possível e automaticamente."
- Instalador idempotente: detetar o que já existe, instalar só o que falta, nunca reinstalar por cima sem necessidade, backups datados automáticos antes de alterar.
- Configuração automática padrão: menu, arranque com Windows, serviços, VNC loopback, UI-TARS/Unsloth, modelo leve conforme hardware (GPU vs CPU); sem passwords/chaves em ficheiros, chaves geradas localmente.
- Verificação automática componente a componente com log e estado final claro; auto-correção de falhas conhecidas (tarefa Unsloth em falta, ComfyUI.bat em falta, ini VNC na secção errada, campos UI-TARS bagunçados com reposição padrão).
- Trabalho continua visível no ecrã e acompanhável; automação não é esconder: janelas/progresso visíveis, ritmo lento, utilizador pode travar e corrigir a meio.
- Só pedir decisão humana em: apagar, alterar configurações fora do padrão, descarregar modelos pesados, publicar release.
- Release: documentos e notas gerados/atualizados a partir do padrão, checklist de prova antes de publicar.
