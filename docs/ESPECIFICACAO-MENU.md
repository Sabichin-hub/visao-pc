# Visão PC — menu profissional compacto

Data: 2026-12-25
Pedido do Wagner: redesenhar o menu para ficar mais profissional e compacto, porque na resolução atual não consegue aceder aos botões.

## Backup antes de qualquer alteração

Feito antes do redesenho, sem apagar nada:

- Fonte no anfitrião: `C:\Users\Emily\Desktop\visao-pc-1.0.0`
- Backup no anfitrião: `C:\Users\Emily\Desktop\visao-pc-backups\menu-antes-redesenho-2026-12-25-224726`
- Cópia local: `backup-antes-redesenho/visao-pc-1.0.0-backup.zip`
- Manifesto local: `backup-antes-redesenho/MANIFESTO-SHA256.csv`
- Contagem: 47 ficheiros, 579.587 bytes
- Zip: 432.161 bytes
- SHA256 do zip, igual no anfitrião e local: `8B9862FAD9C2F1A411B9D4082F6E2F604C99234220934AB86CA6251611033361`

## Problema do menu atual

A janela v1.0.0 cresce em altura com todas as secções abertas. Em 1366×768, e pior com escala do Windows acima de 100%, os botões do fundo ficam fora do ecrã e sem forma de lá chegar.

## Regra principal do redesenho

Os botões nunca saem do ecrã. A janela tem três zonas fixas:

1. Cabeçalho fixo, 52 px: título, estado da ligação e idioma.
2. Conteúdo com scroll vertical: só esta zona rola.
3. Rodapé fixo, 92 px: todos os botões de ação, sempre visíveis e clicáveis.

Altura máxima da janela: 92% da área útil do ecrã. Em 1366×768 fica no máximo com cerca de 680 px úteis; em ecrãs menores encolhe e o conteúdo rola mais, mas o rodapé continua visível.

## Layout compacto

Largura alvo: 760 px. Abaixo de 720 px, uma coluna; acima, duas colunas nas listas de opções.

### Cabeçalho

- Ícone do Visão PC, título “Visão PC” e subtítulo “Dar acesso ao assistente”.
- Ponto de estado: verde ligado, âmbar pendente, cinzento desligado, com texto curto.
- Seletor de idioma à direita.

### Secção 1 — Instalar

Grelha de duas colunas, linhas de 28 px, texto curto com descrição pequena:

- Tailscale, rede privada
- OpenSSH Server, comandos remotos
- UltraVNC, ecrã, rato e teclado
- Gemini CLI, agente local, precisa Node.js
- Proxy Gemini local, modelo Unsloth
- Scripts ativar/desativar no ambiente de trabalho
- UI-TARS Desktop, agente gráfico local
- Unsloth Studio, modelos locais

Cada linha mostra estado à direita: instalado, a correr, em falta ou erro, com ponto de cor. Assim não é preciso abrir outra janela para saber o que falta.

### Secção 2 — Modelos locais

Quatro campos em grelha dois por dois, etiquetas por cima, altura 32 px:

- Unsloth URL: `http://127.0.0.1:8888/v1`
- Ollama URL: `http://127.0.0.1:11434/v1`
- Modelo local: `fast-chat`
- Modelo Gemini: `gemini-3.5-flash-lite`

### Secção 3 — Serviços locais de IA

Botões de alternância compactos com ponto de estado, sem janelas abertas:

- Ollama, ComfyUI, OpenJarvis, Unsloth
- Iniciar com o Windows
- Iniciar todos os serviços com o Windows

Serviço de segundo plano nunca abre janela: fica fechado sem matar, sempre disponível no ícone junto ao relógio, com mostrar, esconder e sair. Único menu e único lançador: `VISAO-PC-TRAY.vbs`.

### Secção 4 — Registo

Caixa de registo recolhível, altura inicial 84 px, com botão expandir. Mostra última linha e progresso de instalações longas, por exemplo OpenSSH com percentagem e limite de tempo, em vez de silêncio.

### Rodapé fixo — botões sempre acessíveis

Linha principal, três botões grandes:

- Instalar selecionados, botão principal
- Ativar acesso
- Desativar acesso

Linha secundária, seis botões compactos:

- Iniciar tudo
- Verificar tudo
- Parar tudo
- Guardar definições
- Testar modelos
- Ligação do assistente

Em largura menor que 560 px, a linha secundária passa a grelha três por dois e o rodapé cresce, empurrando o scroll, nunca para fora do ecrã.

## Aspeto profissional

- Fundo claro neutro, cartões brancos com borda fina e cantos de 8 px.
- Uma cor de destaque, azul petróleo, só no botão principal, estados ligados e foco.
- Fonte Segoe UI, título 16, secções 12 em maiúsculas pequenas, corpo 12, descrições 11 cinzentas.
- Espaçamento de 8 e 12 px, sem reduzir fonte para caber: compacta-se espaçamento e usa-se scroll.
- Foco visível por teclado, ordem de tabulação de cima para baixo, Enter no botão principal, Esc fecha para o ícone junto ao relógio sem matar serviços.

## Comportamento

- Abrir a partir do ícone junto ao relógio; fechar a janela esconde para o ícone, sair só pelo menu do ícone.
- Guardar posição e tamanho, mas ao abrir corrigir se ficar fora da área útil.
- Verificar estado ao abrir sem bloquear a janela; resultados entram nos pontos de cor.
- Instalação longa mostra progresso no registo e no botão, com cancelar quando seguro.
- Nenhuma função removida: todas as opções, campos e nove botões do menu v1.0.0 continuam presentes.

## Critérios de aceitação

1. Em 1366×768 com escala 100% e 125%, todos os nove botões visíveis sem mover a janela.
2. Em 1024×600, rodapé visível e conteúdo com scroll.
3. Todas as funções do menu atual presentes, contadas uma a uma.
4. Serviços de segundo plano sem janelas abertas, só ícone junto ao relógio.
5. Único menu pelo `VISAO-PC-TRAY.vbs`, sem menus alternativos.
6. Backup anterior intacto e restaurável a partir do zip com hash conferido.
