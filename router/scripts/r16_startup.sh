#!/bin/bash
set -e

echo "Starting r16 router with OSPFv3 and SSH support..."

# IPv6フォワーディングを有効化
sysctl -w net.ipv6.conf.all.forwarding=1 >/dev/null
sysctl -w net.ipv6.conf.default.forwarding=1 >/dev/null

# 各インターフェースでIPv6を有効化
for iface in $(ip -o link show | awk -F': ' '{print $2}' | cut -d@ -f1 | grep -v '^lo$'); do
    sysctl -w net.ipv6.conf."${iface}".disable_ipv6=0 >/dev/null
    sysctl -w net.ipv6.conf."${iface}".forwarding=1 >/dev/null
done

# 帯域制限を適用
echo "Setting up bandwidth limits..."
/usr/local/bin/set_bandwidth_limit.sh

# MACアドレスを設定（external-server側インターフェース）
echo "Setting MAC address for external-server interface..."
sleep 2  # インターフェースの初期化を待つ
for iface in /sys/class/net/*; do
    ifname=$(basename $iface)
    if ip -6 addr show dev $ifname 2>/dev/null | grep -q "fd03:1::11"; then
        echo "Found external-server interface: $ifname"
        ip link set $ifname address 2e:7f:2d:e9:34:b8 2>/dev/null && \
            echo "MAC address set to 2e:7f:2d:e9:34:b8 on $ifname" || \
            echo "Warning: Could not set MAC address on $ifname"
        break
    fi
done

# FRRサービスを起動
echo "Starting FRR (zebra + ospf6d)..."
/usr/lib/frr/frrinit.sh start

echo "✓ r16 router startup complete!"

# コンテナを実行し続ける
tail -f /dev/null
