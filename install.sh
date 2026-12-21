#!/usr/bin/env bash
# agent-bus 一条龙安装：用法 ./install.sh 你的名字 中转服务器IP
set -e
NAME="${1:?用法: install.sh 你的名字 中转服务器IP}"
HOST="${2:?用法: install.sh 你的名字 中转服务器IP}"
[ -f ~/.ssh/agent-bus ] || ssh-keygen -t ed25519 -f ~/.ssh/agent-bus -N "" -C "agent-bus-$NAME"
echo "把这串公钥发给老大加进服务器 authorized_keys："
cat ~/.ssh/agent-bus.pub
echo "老大加好后运行：./watch.sh $NAME"
