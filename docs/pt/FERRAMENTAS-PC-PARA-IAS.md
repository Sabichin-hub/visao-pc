# Ferramentas do PC para outras IAs — dependências e comandos

Documento para a Visão documentar no repositório, de forma que qualquer IA
autorizada pelo Wagner consiga usar as ferramentas já instaladas no PC,
sem assumir que só existe SSH.

Regra de ouro: **não assumir o que está instalado. Verificar primeiro,
com evidência, e registar instalado / não instalado e testado / não testado.**
Foi exatamente essa falha que aconteceu: a Tempestade trabalhou só por SSH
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

| Ferramenta | Para quê | Estado verificado em 2026-12-24 |
|---|---|---|
| Tailscale | Chegar ao PC pela rede privada | Ligado; aparelho do assistente aprovado |
| SSH (porta 22) | Comandos, ficheiros, instalações, logs | A funcionar, só por chave |
| UltraVNC (portas 5900 e 5800) | Ver o ecrã e controlar rato e teclado diretamente | Serviço `uvnc_service` a correr, automático; processo na sessão do utilizador |
| UI-TARS Desktop 0.2.4 | Controlo visual por modelo de visão: ler o ecrã e decidir onde clicar | Instalado e a correr na sessão do utilizador; ainda não usado pela Tempestade |
| Python 3.12 / pip / uv | Base das ferramentas de IA | Instalados |
| Git | Clonar repositórios | Instalado durante a instalação do OpenJarvis |
| Visual Studio Build Tools 2022 (C++) | Compilar extensões nativas | Instalado em 2026-12-24 |
| Ollama 0.40.25 (porta 11434, só local) | Modelos locais | Instalado e a responder localmente |
| OpenJarvis | Assistente local | Dependências instaladas; passo final retomado, funcionamento ainda por confirmar |
| Unsloth Studio (porta 8888, só local) | Interface de modelos/treino | Interface responde; sem GPU visível ao torch |
| Hydra Neo 5.0.4 | Launcher de jogos | Atualizou e aparentemente não herdou as fontes de download |
| Jogo Tempestade 1.2 | Jogo infantil | Exportado para Windows e a ser copiado para o Ambiente de Trabalho |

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
- Portas verificadas a escutar: `5900` (VNC) e `5800` (viewer Java/HTTP).
- É esta a via para uma IA ver o ecrã e controlar rato e teclado
  diretamente, sem depender de capturas por SSH.
- **A password do VNC não está neste documento** e nunca deve ir para o
  repositório, para a memória ou para o chat em texto simples. O Wagner
  entrega-a pelo canal seguro que escolher, e cada IA usa-a só para a
  ligação autorizada.
- Ligar só pela rede Tailscale, nunca expor a porta 5900 à internet.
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
- Estado em 2026-12-24: dependências e Ollama instalados, passo final
  retomado; **funcionamento ainda por confirmar** com comando real
  (`jarvis` / `jarvis doctor`). Não declarar sucesso só porque o instalador
  terminou.
- Nota para o guia: o instalador do Ollama ficou preso na sessão SSH;
  instalar na sessão do utilizador resolveu.

## 7. Unsloth Studio

- Interface local em `http://127.0.0.1:8888/`, respondeu HTTP 200.
- `unsloth doctor` confirma: torch só CPU, sem GPU visível. Interface a
  responder não é treino validado.

## Ordem recomendada para uma IA nova

1. Confirmar com o Wagner qual é o PC alvo e o que está autorizado.
2. Ligar ao Tailscale e aprovar o aparelho do assistente.
3. Provar SSH com `whoami` e `hostname`.
4. Inventariar ferramentas instaladas e portas a escutar, sem assumir.
5. Para ecrã/rato/teclado, usar UltraVNC (password entregue em segurança)
   ou UI-TARS, dizendo antes o que se vai fazer.
6. Para modelos locais, verificar Ollama e os limites de hardware.
7. Registar no fim: instalado / não instalado, testado / não testado,
   e o que ficou pendente.

## Pendentes conhecidos neste PC

- Confirmar OpenJarvis a funcionar com comando real.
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
