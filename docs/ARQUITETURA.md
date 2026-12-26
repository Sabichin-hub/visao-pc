# Arquitetura

```
Assistente (nuvem) ── Tailscale (rede privada) ── PC Windows
                     ├─ SSH 22      comandos, ficheiros
                     ├─ VNC 127.0.0.1:5900 (túnel SSH)  ecrã, rato, teclado
                     └─ proxy 4000  Gemini CLI → modelo local
```

Princípios:
- Ver antes de agir: captura, confirma a janela, só depois clica/escreve.
- Uma janela de cada vez; confirmar o que já está aberto antes de abrir.
- Verificar depois de agir: nova captura ou leitura do resultado.
- Apagar só com lista aprovada e registo.
