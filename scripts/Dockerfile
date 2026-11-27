# mtkclient for the OPLUS/Realme 22d9:0006 preloader.
# Build from the repository root:
#   docker build -t rmx2111-mtk -f scripts/Dockerfile .
FROM debian:bookworm-slim

RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      git python3 python3-venv python3-pip \
      libusb-1.0-0 libfuse2 ca-certificates \
 && rm -rf /var/lib/apt/lists/*

RUN python3 -m venv /venv \
 && /venv/bin/pip install --no-cache-dir --upgrade pip

# CLI-only dependencies; PySide6 is optional in mtkclient.
RUN /venv/bin/pip install --no-cache-dir \
      pyusb pycryptodome pycryptodomex colorama pyserial \
      keystone-engine capstone unicorn mfusepy

RUN git clone https://github.com/bkerler/mtkclient /opt/mtkclient \
 && cd /opt/mtkclient \
 && git checkout f591dcffa90684ea6e6973c373dd06a8a0a5c640

COPY patches/mtkclient-preloader-handshake.patch /tmp/
RUN cd /opt/mtkclient && git apply /tmp/mtkclient-preloader-handshake.patch

COPY scripts/unbind-cdc-acm.sh /usr/local/bin/unbind-cdc-acm.sh
COPY scripts/entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/unbind-cdc-acm.sh /usr/local/bin/entrypoint.sh

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
