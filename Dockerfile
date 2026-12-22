# Clean Ubuntu 26.04 used to test the playbook (no systemd, so docker/snaps/debs roles are skipped).
FROM ubuntu:26.04
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      ca-certificates curl gnupg git sudo unzip ansible ansible-lint python3-debian cloud-image-utils \
 && rm -rf /var/lib/apt/lists/*
WORKDIR /work
COPY . .
