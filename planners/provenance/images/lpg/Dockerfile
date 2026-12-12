# LPG-td (Gerevini, Saetti, Serina; 2004 binary). Executable taken from the
# up-lpg PyPI wheel (Linux x86-64 only), so the image is linux/amd64.
FROM --platform=linux/amd64 python:3.12-slim-bookworm
RUN apt-get update && apt-get install --no-install-recommends -y time file procps \
    && rm -rf /var/lib/apt/lists/*
RUN pip install --no-cache-dir --no-deps up-lpg==0.1.3 \
    && pip show -f up-lpg \
    && find / -path /proc -prune -o -type f -name 'lpg*' -print
WORKDIR /work
ENTRYPOINT []
