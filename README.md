# llama-server Launcher

A lightweight shell script + Makefile for running a [`llama-server`](https://github.com/ggerganov/llama.cpp) instance in the background, suitable as a local OpenAI-compatible model endpoint for [Claude Code](https://docs.anthropic.com/en/docs/claude-code).

---

## Requirements

- [`llama.cpp`](https://github.com/ggerganov/llama.cpp) installed and `llama-server` available in your `PATH`
- `make`, `bash`, `curl`
- A GGUF model file on disk

---

## Files

| File | Description |
|---|---|
| `start_llama_server.sh` | Launches `llama-server` in the background and waits for it to be ready |
| `Makefile` | Convenience targets for managing the server lifecycle |

---

## Quick Start

```bash
# Start with the default model
make start

# Start with a custom model
make start MODEL=/path/to/my-model.gguf

# Stop the server
make stop
```

---

## Makefile Targets

| Target | Description |
|---|---|
| `make start` | Start the server using the default model path |
| `make start MODEL=.` | Start the server with a custom model path |
| `make stop` | Stop the running server |
| `make restart` | Stop then start the server |
| `make status` | Print whether the server is currently running |
| `make logs` | Tail the live server log |
| `make` | Print help |

---

## Default Model

The default model is configured at the top of `start_llama_server.sh`:

```bash
DEFAULT_MODEL="llm/unsloth/Qwen3.5-35B-A3B-GGUF/Qwen3.5-35B-A3B-Q8_0.gguf"
```

Edit this value to change the default, or override it at runtime with the `MODEL` argument.

---

## Server Parameters

The following parameters are set in `start_llama_server.sh` and can be edited directly:

| Parameter | Default | Description |
|---|---|---|
| `PORT` | `8000` | Port the server listens on |
| `CTX_SIZE` | `16384` | Context window size (tokens) |
| `BATCH_SIZE` | `4096` | Logical batch size |
| `UBATCH_SIZE` | `1024` | Physical micro-batch size |
| `TEMP` | `0.6` | Sampling temperature |
| `TOP_P` | `0.95` | Top-p (nucleus) sampling |
| `TOP_K` | `20` | Top-k sampling |
| `MIN_P` | `0.00` | Min-p sampling |
| `CACHE_TYPE_K` | `q8_0` | KV cache quantisation (keys) |
| `CACHE_TYPE_V` | `q8_0` | KV cache quantisation (values) |
| `FLASH_ATTN` | `on` | Flash attention |

---

## Logs & PID

| Path | Description |
|---|---|
| `/tmp/llama-server.pid` | PID of the running server process |
| `/tmp/llama-server.log` | Server stdout/stderr log |

Stream the log in real time:
```bash
make logs
```

---

## Using with Claude Code

Once the server is running, configure Claude Code to use it as a custom OpenAI-compatible endpoint. Add the following to your `~/.claude.json`:

```json
{
  "type": "openai",
  "baseURL": "http://127.0.0.1:8000/v1",
  "model": "Qwen3-Coder-REAP-25B-A3B-GGUF"
}
```

The correct snippet (reflecting the current alias and port) is also printed by `make start` after the server is ready.

---

## Stopping the Server Manually

If needed, you can stop the server without `make`:

```bash
kill $(cat /tmp/llama-server.pid) && rm -f /tmp/llama-server.pid
```
