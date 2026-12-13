# Local AI Stack

Local LLM setup on `beast` (RTX 4090, 24 GB) using **Ollama**,
**Open WebUI**, and **tmux**.

## Start and stop

From this directory:

``` bash
./start-ai.sh
```

This creates the `ai` tmux session and starts:

-   Ollama on `0.0.0.0:11434`, with a default context window of 131072
-   Open WebUI in Docker
-   Open WebUI logs in a second tmux pane

The script does not pick a model. Ollama serves every installed model
and loads one when a chat or request first asks for it.

To detach from tmux without stopping anything: `Ctrl-b`, then `d`

To reconnect:

``` bash
tmux attach -t ai
```

To stop everything:

``` bash
./stop-ai.sh
```

This stops Open WebUI and kills the `ai` tmux session, which also stops
Ollama.

## Use Open WebUI

From any machine on the same network, open:

`http://beast.local:3000`

If the `.local` name does not resolve, use the machine's IP address
instead (`hostname -I` on `beast` shows it).

Choose the model from the dropdown at the top of the chat.

From outside the home network, tunnel over SSH and open
`http://localhost:3000`:

``` bash
ssh -L 3000:localhost:3000 beast
```

Open WebUI has no compact command. When a chat outgrows the context
window, Ollama silently drops the oldest messages. To carry on a long
chat, ask the model to summarize it and paste the summary into a new
chat.

## Models

| Model | Size | Notes |
|---|---|---|
| `qwen3.8:27b` | 17 GB | Base model from the Ollama library |
| `qwen3.8-27b-64k` | 17 GB | Same model with a 64k context, built from `Modelfile` |
| `qwen4:35b-a3b` | 36 GB | Official Qwen4 from the Ollama library; runs split across CPU and GPU |
| `qwen4-uncensored` | 35 GB | Imported from GGUF files, built from `models/Modelfile` |

Useful commands:

``` bash
ollama list            # installed models
ollama ps              # loaded model, context size, CPU/GPU split
ollama show <model>    # maximum context length and parameters
ollama stop <model>    # unload now
```

### Change the context window

`OLLAMA_CONTEXT_LENGTH` in `start-ai.sh` sets the default for every
model. A `PARAMETER num_ctx` line in a Modelfile overrides it for that
model.

To change it for one model, edit `num_ctx` in its Modelfile, then
rebuild and unload:

``` bash
cd models
ollama create qwen4-uncensored -f Modelfile
ollama stop qwen4-uncensored
```

After the next message, check `ollama ps`. If it shows a CPU/GPU split
instead of `100% GPU`, the context no longer fits in VRAM and
generation will be much slower, so lower the value.

Open WebUI can also override the context length per chat under
Chat Controls → Advanced Params.

### Import a GGUF model

Put the `.gguf` files in `models/` and point a Modelfile at them:

``` text
FROM ./Qwen4-35B-A3B-Uncensored-AD-IQ4_XS-*-of-00002.gguf

PARAMETER num_ctx 65536
PARAMETER temperature 0.7
PARAMETER top_p 0.95
```

Then build it:

``` bash
cd models
ollama create qwen4-uncensored -f Modelfile
```

## Claude Code with a local model

Ollama can run Claude Code against a local model. The model must
support tool calling, and needs a context window of at least 64k.

``` bash
ollama launch claude --model qwen4:35b-a3b
```

### From another machine

``` bash
export ANTHROPIC_BASE_URL=http://beast.local:11434
export ANTHROPIC_AUTH_TOKEN=ollama
export ANTHROPIC_DEFAULT_HAIKU_MODEL=qwen4:35b-a3b
export CLAUDE_CODE_MAX_CONTEXT_TOKENS=131072
export CLAUDE_CODE_MAX_OUTPUT_TOKENS=8000
claude --model qwen4:35b-a3b
```

-   `ANTHROPIC_AUTH_TOKEN` is a placeholder. Ollama does not check it.
-   `ANTHROPIC_DEFAULT_HAIKU_MODEL` sends Claude Code's background
    requests (titles, summaries) to the local model too.
-   `CLAUDE_CODE_MAX_CONTEXT_TOKENS` must match the context Ollama
    serves (`OLLAMA_CONTEXT_LENGTH` or the model's `num_ctx`). Without
    it Claude Code warns that the model isn't recognized, assumes a 1M
    window, and never compacts in time.
-   `CLAUDE_CODE_MAX_OUTPUT_TOKENS` lowers the space reserved for the
    reply, which defaults to 32000 for unrecognized models.

If the connection fails, check `curl http://beast.local:11434/api/version`
from that machine.

### From VS Code

The Claude Code extension reads the same settings files as the CLI. To
use the local model in one project, create `.claude/settings.local.json`
in that project:

``` json
{
  "model": "qwen4:35b-a3b",
  "env": {
    "ANTHROPIC_BASE_URL": "http://beast.local:11434",
    "ANTHROPIC_AUTH_TOKEN": "ollama",
    "ANTHROPIC_DEFAULT_HAIKU_MODEL": "qwen4:35b-a3b",
    "CLAUDE_CODE_MAX_CONTEXT_TOKENS": "131072",
    "CLAUDE_CODE_MAX_OUTPUT_TOKENS": "8000"
  }
}
```

Then run "Developer: Reload Window" and open a new Claude Code chat.

-   If VS Code is connected to `beast` over Remote-SSH, use
    `http://localhost:11434` instead.
-   Putting this block in `~/.claude/settings.json` switches every
    Claude Code session on that machine to the local model.
-   To go back to the Anthropic account, delete the file and reload the
    window.

### Notes

All model requests go to Ollama, including Claude Code's own system
prompt and tool definitions. Web search does not work, because it runs
on Anthropic's servers. To also turn off update checks and telemetry,
set `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1`.

## Update Open WebUI

Chats, accounts and settings live in the `open-webui` Docker volume and
survive an update. Do not pass `-v` to `docker rm`.

``` bash
./stop-ai.sh
docker pull ghcr.io/open-webui/open-webui:main
docker rm open-webui
docker create \
  -p 3000:8080 \
  --add-host=host.docker.internal:host-gateway \
  -v open-webui:/app/backend/data \
  --name open-webui \
  --restart=no \
  ghcr.io/open-webui/open-webui:main
./start-ai.sh
```

If the pull fails with `connection reset by peer`, run it again.
Finished layers are kept. `docker image prune` removes the old image
afterwards.

## First-time install

### Ollama

``` bash
curl -fsSL https://ollama.com/install.sh | sh
ollama --version
```

This server does not run Ollama through systemd. `start-ai.sh` starts
it with:

``` bash
OLLAMA_HOST=0.0.0.0:11434 OLLAMA_CONTEXT_LENGTH=131072 ollama serve
```

With Ollama running, download a model:

``` bash
ollama pull qwen3.8:27b
```

### Docker

On Ubuntu:

``` bash
sudo apt update
sudo apt install -y docker.io
```

To use Docker without `sudo`:

``` bash
sudo usermod -aG docker $USER
newgrp docker
```

Check it:

``` bash
docker run hello-world
```

### Open WebUI

Create the container, which `start-ai.sh` then starts:

``` bash
docker create \
  -p 3000:8080 \
  --add-host=host.docker.internal:host-gateway \
  -v open-webui:/app/backend/data \
  --name open-webui \
  --restart=no \
  ghcr.io/open-webui/open-webui:main
```

Open WebUI connects to Ollama at `http://host.docker.internal:11434`.
The first account created in the UI becomes the admin.
