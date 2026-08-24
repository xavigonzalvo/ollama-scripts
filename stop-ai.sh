#!/usr/bin/env bash

docker stop open-webui 2>/dev/null || true
tmux kill-session -t ai 2>/dev/null || true

echo "Local AI stopped."

