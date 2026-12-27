# Ferramentas do PC para outras IAs — dependências e comandos

Documento para a Visão documentar no repositório, de forma que qualquer IA
autorizada pelo Wagner consiga usar as ferramentas já instaladas no PC,
sem assumir que só existe SSH.

Regra de ouro: **não assumir o que está instalado. Verificar primeiro,
com evidência, e registar instalado / não instalado e testado / não testado.**
Foi exatamente essa falha que aconteceu: o assistente trabalhou só por SSH
e disse que não via o ecrã, sem saber que o UI-TARS e o VNC já lá estavam.

## PC de teste (limpo)

- Nome: `<PC-DE-TESTE>`
- Utilizador Windows: `<utilizador>` (administrador)
- Sistema: Windows 11 Pro, PC de teste, cerca de 12 GB RAM
- Gráfica: Intel UHD Graphics 630, **sem NVIDIA** — treino de modelos é
  limitado pelo hardware, não é falha de software
- Rede: Tailscale, nome `<nome-tailscale>`
- **Nunca testar no PC que já tem o sistema funcional.** Confirmar o alvo
  pelo nome (`hostname`) antes de aprovação, chave ou qualquer comando.

## Mapa de ferramentas

| Ferramenta | Para quê | Estado verificado em 2026-12-25 |
|---|---|---|
| Tailscale | Chegar ao PC pela rede privada | Ligado e testado; aparelho do assistente aprovado |
| SSH (porta 22) | Comandos, ficheiros, instalações, logs | Testado, só por chave |
| Menu Visão PC v1.2.0 | Instalar, ligar/desligar, Stop everything | Presente, com Stop everything, checkboxes de IA local e opção UI-TARS |
| UltraVNC (só localhost 5900, por túnel SSH; 5800 fechada) | Ver o ecrã e controlar rato e teclado diretamente | Serviço `uvnc_service` a correr; no PC limpo ainda escutava 5900+5800 fora de localhost, ligação VNC por fazer e restrição por aplicar/provar |
| UI-TARS Desktop 0.2.4 | Controlo visual por modelo de visão: ler o ecrã e decidir onde clicar | Preset Hugging Face for UI-TARS-1.5 provado contra Unsloth local (base 127.0.0.1:8888/v1, modelo fast-chat, chave criada no Unsloth) |
| Python 3.12 / pip / uv | Base das ferramentas de IA | Instalados |
| Git | Clonar repositórios | Instalado durante a instalação do OpenJarvis |
| Visual Studio Build Tools 2022 (C++) | Compilar extensões nativas | Instalado em 2026-12-24 |
| Ollama 0.40.25 (porta 11434, só local) | Modelos locais | Instalado e a responder localmente |
| OpenJarvis | Assistente local | Lançador `visao-local\OpenJarvis.bat` criado pelo menu/instalador quando `jarvis.cmd`/`jarvis.exe` existe |
| Unsloth Studio (porta 8888, só local) | Interface de modelos/treino | A responder na porta 8888 via tarefa VisaoUnslothStart + `visao-local\start-unsloth.ps1`; Qwen2.5-VL-3B provado sem GPU |
| Hydra Neo 5.0.4 | Launcher de jogos | Atualizou e aparentemente não herdou as fontes de download |
| Jogo infantil 1.2 | Jogo infantil | Exportado para Windows e a ser copiado para o Ambiente de Trabalho |

Caminhos verificados:

- UI-TARS: `C:\Users\<utilizador>\AppData\Local\UiTars\app-0.2.4\UI-TARS.exe`
  dados em `C:\Users\<utilizador>\AppData\Roaming\ui-tars-desktop`
- UltraVNC: `C:\Program Files\uvnc\UltraVNC\winvnc.exe`
- Ollama: `C:\Users\<utilizador>\AppData\Local\Programs\Ollama\ollama.exe`
- OpenJarvis: `C:\Users\<utilizador>\AppData\Local\OpenJarvis\src`
  executável em `.venv\Scripts\jarvis.exe`
- Unsloth: `C:\Users\<utilizador>\.unsloth\studio\bin\unsloth.exe`

## 1. Tailscale — chegar ao PC

Dependências: conta Tailscale do Wagner e aprovação do aparelho do assistente.

- Aprovar o PC e aprovar o aparelho do assistente são **duas aprovações
  separadas**. O pedido do assistente não aparece em Machines antes de
  abrir o link próprio dele; ver só uma máquina nessa fase é esperado.
- O link de aprovação vai em texto simples/copiável, por canal seguro
  (email confirmado e/ou QR), nunca publicado.
- A ligação do assistente é só de saída, por proxy TCP. Ping/ICMP/UDP não
  testam este caminho; só uma ligação TCP real prova alcance.

## 2. SSH — comandos e ficheiros

Dependências: OpenSSH Server no PC, chave pública do assistente registada,
Tailscale ligado.

- Chave por tipo de conta: administradores em
  `C:\ProgramData\ssh\administrators_authorized_keys`; utilizador normal em
  `%USERPROFILE%\.ssh\authorized_keys`.
- Sucesso prova-se com leitura: `whoami` e `hostname` certos, só por chave,
  em modo não interativo.
- Limite importante: a sessão SSH é separada da sessão do ambiente de
  trabalho. **Não vê o ecrã e não tira capturas** (erro de identificador
  inválido). Para ecrã, rato e teclado: VNC ou UI-TARS.
- Instaladores gráficos e silenciosos podem ficar presos na sessão SSH
  (sessão 0), à espera de janela que ninguém vê. Se um instalador parar sem
  erro e sem ficheiros novos, verificar o processo e, se estiver preso,
  instalar na sessão do utilizador (por exemplo, tarefa agendada interativa)
  em vez de repetir às cegas.

Comandos úteis de verificação (só leitura):

```powershell
hostname
whoami
Get-Process | Where-Object ProcessName -match 'vnc|tars|ollama|unsloth|jarvis'
netstat -ano | findstr LISTENING
Get-Service uvnc_service,sshd,Audiosrv
```

## 3. UltraVNC — ecrã, rato e teclado diretos

Dependências: UltraVNC Server instalado como serviço, Tailscale ligado,
password do VNC definida pelo Wagner.

- Serviço: `uvnc_service`, arranque automático.
- **Modelo correto: VNC só interno.** `LoopbackOnly=1`,
  `AllowLoopback=1`, `HTTPConnect=0`, `AuthRequired=1` no
  `ultravnc.ini`; escuta só `127.0.0.1:5900` e a porta `5800`
  (viewer web/Java) fica fechada. O menu/instalador aplica isto e
  desativa as regras de firewall de entrada do UltraVNC.
- O assistente chega ao VNC por **túnel SSH** sobre o Tailscale,
  por exemplo `ssh -L 5901:localhost:5900 <utilizador>@<pc>` e
  depois liga o cliente VNC a `localhost::5901`. Nunca ligar
  direto à porta 5900 na rede, nem expor 5900/5800 à internet.
- No PC limpo de teste, antes desta correção, verificou-se escuta
  em `5900` e `5800` fora de localhost: isso é o estado a corrigir,
  não o estado desejado. O módulo **Ligação do assistente** agora
  verifica o VNC e avisa se não estiver restrito ou se a 5800
  estiver aberta.
- Autenticação observada no PC limpo: tipos de segurança RFB
  `17` (Ultra), `117` e `2` (autenticação VNC por palavra-passe).
  O tipo `1` (None, sem autenticação) **não foi oferecido**, por
  isso acesso com palavra-passe vazia/sem palavra-passe **não
  está provado** — nenhuma IA deve assumi-lo nem tentá-lo como
  atalho. Palavra-passe definida pelo dono, entregue só por canal
  seguro.
- É esta a via para uma IA ver o ecrã e controlar rato e teclado
  diretamente, sem depender de capturas por SSH.
- **A password do VNC não está neste documento** e nunca deve ir para o
  repositório, para a memória ou para o chat em texto simples. O Wagner
  entrega-a pelo canal seguro que escolher, e cada IA usa-a só para a
  ligação autorizada.
- Ligar só por túnel SSH sobre o Tailscale; nunca expor 5900/5800.
- Antes de clicar ou escrever qualquer coisa no ecrã do Wagner, a IA deve
  dizer o que vai fazer; controlo visual não é autorização para agir sem
  ele saber.

## 4. UI-TARS — controlo visual por modelo

Dependências: UI-TARS Desktop instalado, modelo de visão configurado
(local ou por API), sessão do utilizador ativa.

- Versão verificada: 0.2.4, a correr na sessão do utilizador.
- Serve para tarefas visuais: abrir uma aplicação, ler o que está no ecrã,
  encontrar um botão e clicar, quando não há comando ou API para isso.
- A configuração do modelo (qual modelo, local ou API, chaves) **não foi
  verificada** e não deve ser assumida nem documentada com segredos.
  Documentar apenas: onde se configura, que modelo o Wagner escolheu e se
  foi testado, sem chaves.
- Preferir sempre a via determinística quando ela existe: comando SSH,
  ficheiro de configuração ou API primeiro; UI-TARS/VNC para o que só se
  faz no ecrã.
- Registar cada tarefa visual com o que foi visto e clicado, para o Wagner
  poder auditar.

## 5. Ollama — modelos locais

- Versão verificada: 0.40.25, a escutar só em `127.0.0.1:11434`.
- Verificar: `ollama --version` e `ollama list`.
- Sem GPU NVIDIA neste PC, modelos correm em CPU: escolher modelos pequenos
  e avisar dos limites em vez de prometer desempenho.

## 6. OpenJarvis

Dependências verificadas: Python, Git, uv, Visual Studio Build Tools 2022
com carga C++ (sem isto a extensão nativa não compila) e Ollama.

- Instalador oficial Windows descarregado e inspecionado antes de executar.
- Estado em 2026-12-25: só existe o atalho; **falta o comando `jarvis`
  no PATH**, por isso ainda não arranca. Não declarar sucesso só porque
  o instalador terminou ou o atalho existe; provar com `jarvis doctor`.
- Nota para o guia: o instalador do Ollama ficou preso na sessão SSH;
  instalar na sessão do utilizador resolveu.

## 7. Unsloth Studio

- Estado em 2026-12-25: instalado, mas **sem correr nem responder** na
  porta 8888. Arrancar pelo menu/atalho e confirmar resposta antes de
  prometer uso.
- Carregar um modelo no ecrã continua **por provar** neste PC: sem GPU
  NVIDIA, torch só CPU. Interface a responder não é treino validado.

## Ordem recomendada para uma IA nova

1. Confirmar com o Wagner qual é o PC alvo e o que está autorizado.
2. Ligar ao Tailscale e aprovar o aparelho do assistente.
3. Provar SSH com `whoami` e `hostname`.
4. Inventariar ferramentas instaladas e portas a escutar, sem assumir.
5. Para ecrã/rato/teclado, usar UltraVNC por túnel SSH para
   `127.0.0.1:5900` (password entregue em segurança; 5800 fechada)
   ou UI-TARS, dizendo antes o que se vai fazer.
6. Para modelos locais, verificar Ollama e os limites de hardware.
7. Registar no fim: instalado / não instalado, testado / não testado,
   e o que ficou pendente.

## Pendentes conhecidos neste PC

- OpenJarvis: confirmar `visao-local\OpenJarvis.bat` e o comando `jarvis` com
  `jarvis doctor`; hoje só há o atalho.
- Unsloth: confirmar tarefa/launcher e resposta na porta 8888 com um
  modelo carregado no ecrã.
- UI-TARS: preset provado; usar numa tarefa visual real completa.
- UltraVNC: aplicar/provar localhost-only com 5800 fechada e fazer
  uma ligação VNC real por túnel SSH; hoje o serviço só está a correr.
- Áudio: placa e serviços OK, mas o Windows não deteta nada na ficha;
  falta confirmar como as caixas externas estão ligadas.
- Hydra Neo 5.0.4: confirmar se a lista de fontes de download ficou vazia
  após a atualização (agora confirmável pelo ecrã, via VNC/UI-TARS).
- “Money prynt”: confirmar se é o MoneyPrinterTurbo antes de instalar.
- Passo de desligar o acesso: ainda não testado neste PC.

## Segurança

- Nenhuma password, chave privada ou token neste documento ou no repositório.
- Acesso só com autorização do Wagner, só ao PC indicado, e cada IA com a
  sua própria chave/aparelho, para poder ser revogado sem afetar as outras.
- Não apagar nada no PC sem lista aprovada pelo Wagner.
- Matéria familiar, financeira ou médica confidencial fica fora deste
  trabalho e fora de qualquer partilha entre IAs sem pedido expresso dele.

## Atualizações 2026-12-24

- Módulo autónomo **Ligação do assistente**: verifica Tailscale, SSH, utilizador e chave, guarda chave pública colada, gera QR local sem segredos e botão **Aprovar no Tailscale** abre https://login.tailscale.com/admin/machines.
- Menu instala UI-TARS Desktop e Unsloth Studio; Stop everything para serviços e liberta VRAM; checkboxes Ollama, ComfyUI, OpenJarvis e Unsloth.
- Kokoro-FastAPI local voz `pm_santa` para MoneyPrinterTurbo e OpenJarvis.
- MoneyPrinterTurbo ligado ao Unsloth `fast-chat`; OpenJarvis ligado ao Unsloth pelo motor OpenAI-compatível, ferramentas seguras por lista branca em `jarvis-tools.ps1` (abrir programas, captura, estado; sem apagar, enviar ou gastar).

## Atualizações 2026-12-25 — teste no PC limpo

Dados de teste para melhoria; aplicação e correções
da Visão, com confirmação do Wagner para publicar.

- Testado: Tailscale ligado, SSH por chave, menu da altura com Stop
  everything, checkboxes de IA local e opção UI-TARS, Ollama a responder.
- Provado depois: VNC loopback por túnel SSH (tipos [17, 117, 1]),
  Unsloth/Qwen e preset UI-TARS. A correr sem uso completo:
  UltraVNC (nenhuma ligação VNC ainda).
- OpenJarvis: lançador criado quando o comando existe; confirmar no VM limpo.
- Replicação completa por um amador continua por provar até estes
  pendentes fecharem no PC limpo com o ZIP atual.
