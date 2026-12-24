# Example: OpenCode with a local model (no API quota)

This example shows the complete configuration to use
[OpenCode](https://opencode.ai) as a second AI coding assistant on
your own PC, powered by a local model served by Unsloth Studio.
Nothing leaves your computer and there is no API quota to run out of.

Tested on Windows 11 with an RTX 3080 (10 GB VRAM), OpenCode 1.19.6
and Qwen2.5-Coder-14B-Instruct (GGUF).

## Prerequisites

- Node.js installed (`node --version` and `npm --version` answer).
- Unsloth Studio running at `http://127.0.0.1:8888`.
- A coding model downloaded in Unsloth that fits your GPU, for
  example `Qwen/Qwen2.5-Coder-14B-Instruct-GGUF` on a 10 GB card.
- Your Unsloth API key, from Unsloth Studio settings. You will store
  it in an environment variable, never in a file.

## 1. Install OpenCode

![Install OpenCode](images/opencode-install.png)

```powershell
npm install -g opencode-ai
opencode --version
```

If npm blocks the install script, allow it once:

```powershell
npm install -g --allow-scripts=opencode-ai opencode-ai
opencode --version
```

## 2. Store the API key in an environment variable

```powershell
setx UNSLOTH_API_KEY "paste-your-key-here"
```

Close and reopen the terminal so the variable is loaded. Never put
the key itself in `opencode.json`, in a repository, or in a chat.

## 3. Load the model in Unsloth Studio

Open Unsloth Studio (`http://127.0.0.1:8888`) and load
`Qwen/Qwen2.5-Coder-14B-Instruct-GGUF`. Keep automatic model
switching and automatic downloads off in the API settings, so a
stray request cannot unload your working model or download another.

## 4. Write the complete configuration

![OpenCode configuration](images/opencode-config.png)

Back up any existing file first, then write this complete
`C:\Users\<you>\.config\opencode\opencode.json`:

```json
{
  "$schema": "https://opencode.ai/config.json",
  "model": "unsloth/Qwen/Qwen2.5-Coder-14B-Instruct-GGUF",
  "permission": {
    "websearch": "deny",
    "webfetch": "allow",
    "bash": "allow",
    "edit": "allow",
    "read": "allow",
    "skill": "deny"
  },
  "mcp": {},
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

Every part matters:

- `model` is the default model OpenCode starts with.
- `permission` allows reading, editing and running commands, denies
  web search, and denies skills.
- `mcp` is empty on purpose. MCP servers and skills inflate the
  prompt past 40,000 tokens and exceed the local model's context
  window (`context_length_exceeded`). Lean prompt, working
  assistant. If you already had MCP servers configured, set
  `"enabled": false` on each one instead of deleting them, and keep
  a backup of the old file.
- `provider.unsloth.options.baseURL` points at your local Unsloth
  API; `apiKey` reads the environment variable from step 2.
- `provider.unsloth.models` lists the exact model ID Unsloth
  serves. It must match the loaded model.

## 5. Test it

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

- **`No model loaded`** — load the model in Unsloth Studio first
  (step 3), or enable model auto-switch in its API settings.
- **`context_length_exceeded`** — your prompt is too big for the
  loaded context. Check that `mcp` is empty (or every server has
  `"enabled": false`) and `"skill": "deny"` is set, or raise the
  context length in the model settings.
- **`Database is not empty and has no session table`** — an old
  OpenCode database is incompatible. Rename
  `C:\Users\<you>\.local\share\opencode\opencode.db` to
  `opencode.db.bak` (keep the backup) and run again.
- **Authentication error** — the `UNSLOTH_API_KEY` variable is
  missing or wrong in this terminal. Reopen the terminal after
  step 2 and check `echo $env:UNSLOTH_API_KEY` is not empty
  (do not share its value).
