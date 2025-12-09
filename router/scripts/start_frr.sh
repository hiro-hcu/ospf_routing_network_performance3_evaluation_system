#!/bin/bash
set -e

echo "Starting router $(hostname)..."

# IPv6フォワーディングを有効化
sysctl -w net.ipv6.conf.all.forwarding=1 >/dev/null
sysctl -w net.ipv6.conf.default.forwarding=1 >/dev/null

# 各インターフェースでIPv6を有効化
for iface in $(ip -o link show | awk -F': ' '{print $2}' | cut -d@ -f1 | grep '^eth'); do
    sysctl -w net.ipv6.conf."${iface}".disable_ipv6=0 >/dev/null
    sysctl -w net.ipv6.conf."${iface}".forwarding=1 >/dev/null
done

# FRRサービスを起動
echo "Starting FRR (zebra + ospf6d)..."
/usr/lib/frr/frrinit.sh start

echo "✓ Router $(hostname) is ready"

# コンテナを実行し続ける
tail -f /dev/null
