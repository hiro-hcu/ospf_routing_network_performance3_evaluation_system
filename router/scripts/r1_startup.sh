#!/bin/bash
set -e

echo "Starting r1 router with OSPFv3 and SSH support..."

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

# MACアドレスを設定（external-upf側インターフェース）
echo "Setting MAC address for external-upf interface..."
sleep 2  # インターフェースの初期化を待つ
for iface in /sys/class/net/*; do
    ifname=$(basename $iface)
    if ip -6 addr show dev $ifname 2>/dev/null | grep -q "fd00:1::12"; then
        echo "Found external-upf interface: $ifname"
        ip link set $ifname address 2e:7f:2d:e9:34:b7 2>/dev/null && \
            echo "MAC address set to 2e:7f:2d:e9:34:b7 on $ifname" || \
            echo "Warning: Could not set MAC address on $ifname"
        
        # 静的NDエントリを追加（UPF: fd00:1::1, MAC: a0:36:9f:e1:ea:72）
        echo "Adding static ND entry for UPF (fd00:1::1)..."
        ip -6 neigh add fd00:1::1 lladdr a0:36:9f:e1:ea:72 dev $ifname nud permanent 2>/dev/null && \
            echo "Static ND entry added: fd00:1::1 -> a0:36:9f:e1:ea:72 on $ifname" || \
            echo "Warning: Could not add static ND entry (may already exist)"
        break
    fi
done

# FRRサービスを起動
echo "Starting FRR (zebra + ospf6d)..."
/usr/lib/frr/frrinit.sh start

echo "✓ r1 router startup complete!"

# コンテナを実行し続ける
tail -f /dev/null
