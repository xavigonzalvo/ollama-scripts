# Local AI Stack

Local Qwen setup using **Ollama**, **Open WebUI**, and **tmux**.

## Install Ollama

Download and install Ollama on Linux:

``` bash
curl -fsSL https://ollama.com/install.sh | sh
```

Check the installation:

``` bash
ollama --version
```

Because this server does not use Ollama through systemd, start it
manually with:

``` bash
OLLAMA_HOST=0.0.0.0:11434 ollama serve
```

## Download Qwen

With Ollama running, download/run the Qwen model:

``` bash
ollama run qwen3.8:27b
```

Useful Ollama commands:

``` bash
ollama list
ollama ps
```

## Install Docker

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

## Install Open WebUI

Create the Open WebUI container:

``` bash
docker run -d \
  -p 3000:8080 \
  --add-host=host.docker.internal:host-gateway \
  -v open-webui:/app/backend/data \
  --name open-webui \
  --restart=no \
  ghcr.io/open-webui/open-webui:main
```

Open WebUI connects to Ollama using:

`http://host.docker.internal:11434`

The UI is available at:

`http://beast.local:3000`

## Start

Once everything is installed:

``` bash
~/start-ai.sh
```

This creates the `ai` tmux session and starts:

-   Ollama on `0.0.0.0:11434`
-   Open WebUI in Docker
-   Open WebUI logs in a second tmux pane

To detach from tmux without stopping anything:

`Ctrl-b`, then `d`

To reconnect:

``` bash
tmux attach -t ai
```

## Stop

``` bash
~/stop-ai.sh
```

This stops Open WebUI and kills the `ai` tmux session, which also stops
Ollama.

## Useful commands

``` bash
ollama list
ollama ps
docker ps
nvidia-smi
```
