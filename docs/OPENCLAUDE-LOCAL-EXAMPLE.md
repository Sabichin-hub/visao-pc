# Example: OpenClaude with a local model

> Status: configuration example, not yet verified end-to-end on the
> test PC. OpenClaude is a Claude Code compatible CLI; whether it
> accepts a local OpenAI-compatible endpoint depends on its current
> version. Verify with a small task before trusting edits.

## 1. Prerequisites

- OpenClaude installed (`openclaude --version` answers).
- Unsloth Studio running with a tool-capable model loaded, for
  example `unsloth/NVIDIA-Nemotron-3.5-Bolt-E4B-GGUF`.
- API key stored in an environment variable, never in a file.

## 2. Configure

![OpenClaude configuration](images/openclaude-config.png)

```powershell
setx ANTHROPIC_BASE_URL "http://127.0.0.1:8888"
setx ANTHROPIC_API_KEY "paste-your-key-here"
```

Close and reopen the terminal. Keep the prompt lean: disable MCP
servers and skills, or the prompt can exceed the local model's
context window.

## 3. Test

![OpenClaude test](images/openclaude-test.png)

```powershell
openclaude "Reply only: OK"
```

Then a small file task in an empty folder, and verify the file
really changed before using it on real work. If the CLI rejects the
local endpoint, use the OpenCode example instead, which is verified
on the test PC.
