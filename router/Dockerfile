FROM ubuntu:22.04

# 必要なツールとFRRをインストール
RUN apt-get update && apt-get install -y --no-install-recommends \
    iproute2 \
    iputils-ping \
    curl \
    net-tools \
    tcpdump \
    gnupg2 \
    lsb-release \
    ca-certificates \
    && curl -s https://deb.frrouting.org/frr/keys.asc | apt-key add - \
    && echo "deb https://deb.frrouting.org/frr $(lsb_release -s -c) frr-stable" > /etc/apt/sources.list.d/frr.list \
    && apt-get update \
    && apt-get install -y --no-install-recommends frr frr-pythontools \
    && rm -rf /var/lib/apt/lists/*

# FRR設定ディレクトリの準備
RUN mkdir -p /etc/frr && chown -R frr:frr /etc/frr

# FRRデーモン設定（zebra と ospf6d のみ有効化）
RUN printf "zebra=yes\nospf6d=yes\n" > /etc/frr/daemons \
    && chown frr:frr /etc/frr/daemons \
    && chmod 640 /etc/frr/daemons

# vtysh設定
RUN echo 'service integrated-vtysh-config' > /etc/frr/vtysh.conf

# 起動スクリプトをコピー
COPY scripts/start_frr.sh /usr/local/bin/start_frr.sh
RUN chmod +x /usr/local/bin/start_frr.sh

CMD ["/usr/local/bin/start_frr.sh"]
