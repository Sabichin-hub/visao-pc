# Example: Codex with a local model

> Status: configuration example, not yet verified end-to-end on the
> test PC. Codex expects an OpenAI-compatible API; Unsloth Studio
> serves one at `http://127.0.0.1:8888/v1`. Verify tool calling with
> a small task before trusting edits.

## 1. Prerequisites

- Node.js and Codex installed (`codex --version` answers).
- Unsloth Studio running with a tool-capable model loaded, for
  example `unsloth/NVIDIA-Nemotron-3.5-Bolt-E4B-GGUF`.
- API key stored in the `UNSLOTH_API_KEY` environment variable,
  never in a file.

## 2. Configure

![Codex configuration](images/codex-config.png)

In `C:\Users\<you>\.codex\config.toml`:

```toml
model_provider = "unsloth"
model = "unsloth/NVIDIA-Nemotron-3.5-Bolt-E4B-GGUF"

[model_providers.unsloth]
name = "Unsloth Local"
base_url = "http://127.0.0.1:8888/v1"
env_key = "UNSLOTH_API_KEY"
wire_api = "chat"
```

## 3. Test

![Codex test](images/codex-test.png)

```powershell
codex "Reply only: OK"
```

Then a small file task in an empty folder, and verify the file
really changed before using it on real work.
