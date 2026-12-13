#!/usr/bin/env bash
set -e

SESSION="ai"

# If the session already exists, just attach to it.
if tmux has-session -t "$SESSION" 2>/dev/null; then
  tmux attach -t "$SESSION"
  exit 0
fi

# Create session with Ollama in the first pane.
tmux new-session -d -s "$SESSION" -n "local-ai"

tmux send-keys -t "$SESSION:local-ai.0" \
  'OLLAMA_HOST=0.0.0.0:11434 OLLAMA_CONTEXT_LENGTH=131072 ollama serve' C-m

# Create bottom pane.
tmux split-window -v -t "$SESSION:local-ai"

# Start Open WebUI and follow its logs.
tmux send-keys -t "$SESSION:local-ai.1" \
  'docker start open-webui && docker logs -f open-webui' C-m

# Give Ollama most of the screen.
tmux resize-pane -t "$SESSION:local-ai.0" -y 35

tmux select-pane -t "$SESSION:local-ai.0"

# Attach.
tmux attach -t "$SESSION"
