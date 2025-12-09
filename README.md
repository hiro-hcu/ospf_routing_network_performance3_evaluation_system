# OSPF Routing Network Prototype System

OSPFv3（IPv6）による動的ルーティングネットワークのプロトタイプシステムです。SRv6システムとの性能比較を目的とした対照実験環境として構築されています。

## 📋 目次

- [概要](#概要)
- [ネットワークトポロジ](#ネットワークトポロジ)
- [セットアップ](#セットアップ)
- [動作確認](#動作確認)
- [トラブルシューティング](#トラブルシューティング)
- [よく使うコマンド](#よく使うコマンド)

---

## 概要

### システムの特徴

- **ルーティングプロトコル**: OSPFv3 (RFC 5340)
- **ルーティングソフトウェア**: FRRouting (FRR)
- **ネットワーク**: IPv6のみ (fd02::/16)
- **トポロジ**: 6台のルータ + クライアント + サーバー

---

## ネットワークトポロジ

### 構成図


![alt text](image.png)


### ネットワークセグメント

| セグメント | サブネット | 接続 |
|-----------|-----------|------|
| client_r1 | fd02:1::/64 | Client (.10) ↔ R1 (.12) |
| r1_r2 | fd02:2::/64 | R1 (.11) ↔ R2 (.12) |
| r1_r3 | fd02:8::/64 | R1 (.11) ↔ R3 (.12) |
| r2_r4 | fd02:3::/64 | R2 (.11) ↔ R4 (.12) |
| r2_r5 | fd02:9::/64 | R2 (.11) ↔ R5 (.12) |
| r3_r5 | fd02:7::/64 | R3 (.11) ↔ R5 (.12) |
| r4_r6 | fd02:4::/64 | R4 (.11) ↔ R6 (.12) |
| r5_r6 | fd02:6::/64 | R5 (.11) ↔ R6 (.12) |
| r6_server | fd02:5::/64 | R6 (.11) ↔ Server (.10) |

### ルータ一覧

| ルータ | OSPF Router ID | 接続数 | 役割 |
|--------|---------------|--------|------|
| R1 | 0.0.0.1 | 3 | クライアント側エッジ |
| R2 | 0.0.0.2 | 3 | コアルータ |
| R3 | 0.0.0.3 | 2 | コアルータ |
| R4 | 0.0.0.4 | 2 | コアルータ |
| R5 | 0.0.0.5 | 3 | コアルータ（ハブ） |
| R6 | 0.0.0.6 | 3 | サーバー側エッジ |

---

## セットアップ

### 前提条件

- Docker & Docker Compose がインストール済みであること

```bash
docker --version
docker compose version
```

### 起動手順

1. **プロジェクトディレクトリへ移動**

```bash
cd /path/to/ospf_routing_network_prototype_system
```

2. **システムをビルド・起動**

```bash
sudo docker compose up -d --build
```

3. **コンテナの起動確認**

```bash
sudo docker ps
```

全8コンテナ（client, r1-r6, server）が `Up` 状態であることを確認します。

4. **OSPFの収束を待つ**

起動後、約20〜30秒待ってOSPFが収束するのを待ちます。

---

## 動作確認

### 1. OSPFネイバーの確認

```bash
# R1のOSPFネイバー確認
sudo docker exec -it ospf-r1 vtysh -c "show ipv6 ospf6 neighbor"
```

**期待される出力:**
```
Neighbor ID     Pri    DeadTime    State/IfState         Duration I/F[State]
0.0.0.2           1    00:00:35     Full/DR              00:01:59 eth1[BDR]
0.0.0.3           1    00:00:35     Full/DR              00:01:54 eth2[BDR]
```

`State` が **Full** であれば正常です。

### 2. 経路確認

```bash
# R1のOSPF経路を確認
sudo docker exec -it ospf-r1 vtysh -c "show ipv6 route ospf6"
```

### 3. 疎通確認（Ping）

```bash
# ClientからServerへ
sudo docker exec -it ospf-client ping6 -c 4 fd02:5::10
```

**期待される結果:**
```
64 bytes from fd02:5::10: icmp_seq=1 ttl=60 time=0.407 ms
...
4 packets transmitted, 4 received, 0% packet loss
```

### 4. 帯域測定（iperf3）

```bash
# Serverでiperf3を起動
sudo docker exec -it ospf-server iperf3 -s -V

# Clientから測定（別ターミナル）
sudo docker exec -it ospf-client iperf3 -c fd02:5::10 -V -t 10
```

---

## トラブルシューティング

### OSPFネイバーが確立しない

**確認項目:**

1. コンテナが全て起動しているか
   ```bash
   sudo docker ps
   ```

2. インターフェースがUP状態か
   ```bash
   sudo docker exec -it ospf-r1 ip link show
   ```

3. FRRログを確認
   ```bash
   sudo docker logs ospf-r1
   ```

### Pingが通らない

**確認項目:**

1. IPv6フォワーディングが有効か
   ```bash
   sudo docker exec -it ospf-r1 sysctl net.ipv6.conf.all.forwarding
   # 出力: net.ipv6.conf.all.forwarding = 1
   ```

2. OSPFで経路を学習しているか
   ```bash
   sudo docker exec -it ospf-r1 vtysh -c "show ipv6 route ospf6" | grep fd02:5
   ```

3. デフォルトゲートウェイの確認
   ```bash
   sudo docker exec -it ospf-client ip -6 route | grep default
   # 出力: default via fd02:1::12 dev eth0
   ```

### コンテナが起動しない

```bash
# ログ確認
sudo docker logs ospf-r1

# ネットワーク削除して再起動
sudo docker compose down
sudo docker network prune -f
sudo docker compose up -d --build
```

---

## よく使うコマンド

### FRR操作

```bash
# FRR CLIに接続
sudo docker exec -it ospf-r1 vtysh

# vtysh内でのコマンド
show ipv6 ospf6 neighbor          # ネイバー確認
show ipv6 ospf6 route             # OSPF経路確認
show ipv6 ospf6 interface         # インターフェース確認
show ipv6 ospf6 database          # LSAデータベース確認
show running-config               # 現在の設定確認
```

### Docker操作

```bash
# 全コンテナの状態確認
sudo docker ps

# ログ確認
sudo docker logs ospf-r1
sudo docker logs -f ospf-r1  # リアルタイム監視

# コンテナ内シェル
sudo docker exec -it ospf-r1 bash

# システム停止
sudo docker compose down

# システム停止（ネットワーク削除）
sudo docker compose down -v
```

### ネットワーク診断

```bash
# ルーティングテーブル
sudo docker exec -it ospf-r1 ip -6 route

# インターフェース一覧
sudo docker exec -it ospf-r1 ip -6 addr

# パケットキャプチャ
sudo docker exec -it ospf-r1 tcpdump -i eth0 -n icmp6

# traceroute
sudo docker exec -it ospf-client traceroute6 fd02:5::10
```

---

## SRv6システムとの比較

| 項目 | OSPF | SRv6 |
|------|------|------|
| **ルーティング方式** | SPF（最短経路優先） | セグメントルーティング |
| **コントローラ** | 不要（分散型） | 必要（集中型） |
| **ヘッダ** | 標準IPv6 | SRH追加 |
| **設定の複雑さ** | シンプル | 複雑 |
| **障害切り替え** | 自動（高速） | 自動（コントローラ経由） |
| **トラフィック制御** | 制限あり | 柔軟 |

---

## 参考資料

- [FRRouting Documentation](https://docs.frrouting.org/)
- [OSPFv3 RFC 5340](https://datatracker.ietf.org/doc/html/rfc5340)
- [Docker Documentation](https://docs.docker.com/)

---

## まとめ

このシステムは、OSPFv3による標準的なIPv6動的ルーティングを実装しています。SRv6システムと同じトポロジを使用することで、客観的な性能比較が可能です。

**確認ポイント:**
- ✅ 全8コンテナが起動
- ✅ OSPFネイバーがFull状態
- ✅ ClientからServerへping成功
- ✅ 双方向の疎通確認

質問や問題がある場合は、トラブルシューティングセクションを参照してください。
