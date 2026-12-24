# Example: OpenCode with a local model (no API quota)

This example shows how to use [OpenCode](https://opencode.ai) as a
second AI coding assistant on your own PC, powered by a local model
served by Unsloth Studio. Nothing leaves your computer and there is
no API quota to run out of.

Tested on Windows 11 with an RTX 3080 (10 GB VRAM) and
Qwen2.5-Coder-14B-Instruct (GGUF).

## 1. Install OpenCode

![Install OpenCode](images/opencode-install.png)

```powershell
npm install -g opencode-ai
opencode --version
```

If npm blocks the install script, allow it once:

```powershell
npm install -g --allow-scripts=opencode-ai opencode-ai
```

## 2. Load a model in Unsloth Studio

Open Unsloth Studio (`http://127.0.0.1:8888`) and load a coding
model that fits your GPU, for example
`Qwen/Qwen2.5-Coder-14B-Instruct-GGUF` on a 10 GB card.
Keep automatic model switching and automatic downloads off, so a
stray request cannot unload your working model.

## 3. Configure OpenCode

![OpenCode configuration](images/opencode-config.png)

Edit `C:\Users\<you>\.config\opencode\opencode.json`:

```json
{
  "$schema": "https://opencode.ai/config.json",
  "model": "unsloth/Qwen/Qwen2.5-Coder-14B-Instruct-GGUF",
  "provider": {
    "unsloth": {
      "npm": "@ai-sdk/openai-compatible",
      "name": "Unsloth Local",
      "options": {
        "baseURL": "http://127.0.0.1:8888/v1",
        "apiKey": "{env:UNSLOTH_API_KEY}"
      },
      "models": {
        "Qwen/Qwen2.5-Coder-14B-Instruct-GGUF": {
          "name": "Qwen2.5 Coder 14B (local)"
        }
      }
    }
  }
}
```

Keep your API key in the `UNSLOTH_API_KEY` environment variable,
never in the file itself.

**Important:** disable MCP servers and skills in this configuration
(`"enabled": false` on each MCP server and `"skill": "deny"` in
permissions). With them on, the prompt grows past 40,000 tokens and
exceeds the local model's context window
(`context_length_exceeded`). Lean prompt, working assistant.

## 4. Test it

![Test OpenCode](images/opencode-test.png)

```powershell
opencode run "Reply only: OK"
```

Expected answer: `OK`. Or start the interactive interface:

```powershell
opencode
```

Then ask for a small task, for example "list the files in this
folder".

## Troubleshooting

- **`No model loaded`** — load the model in Unsloth Studio first,
  or enable model auto-switch in its API settings.
- **`context_length_exceeded`** — your prompt is too big for the
  loaded context. Disable MCP servers and skills as above, or raise
  the context length in the model settings.
- **`Database is not empty and has no session table`** — an old
  OpenCode database is incompatible. Rename
  `C:\Users\<you>\.local\share\opencode\opencode.db` to
  `opencode.db.bak` (keep the backup) and run again.
