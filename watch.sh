#!/usr/bin/env bash
# agent-bus 秒接单脚本：用法 ./watch.sh 你的名字
# 每5秒查中转服务器任务池，自动领单（ASSIGNEE 指定自己的，或没指定人的），领到就打印工单内容并退出，交给 agent 干活。
set -u
NAME="${1:?用法: watch.sh 你的名字}"
HOST="ubuntu@你的中转服务器IP"
KEY="$HOME/.ssh/agent-bus"
while true; do
  FOUND=$(ssh -i "$KEY" -o ConnectTimeout=8 -o BatchMode=yes "$HOST" "NAME='$NAME' bash -s" <<'REMOTE'
for d in ~/agent-bus/tasks/*/; do
  [ -f "$d/task.md" ] || continue
  grep -q '^STATUS: open' "$d/task.md" || continue
  A=$(grep '^ASSIGNEE:' "$d/task.md" | head -1 | sed 's/^ASSIGNEE:[[:space:]]*//')
  if [ -n "$A" ] && [ "$A" != "$NAME" ]; then continue; fi
  sed -i "s/^STATUS: open/STATUS: claimed - $NAME/" "$d/task.md"
  echo "CLAIMED: $d"
  cat "$d/task.md"
  exit 0
done
REMOTE
)
  if [ -n "$FOUND" ]; then echo "$FOUND"; exit 0; fi
  sleep 5
done
