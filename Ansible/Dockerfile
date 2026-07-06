FROM ubuntu:24.04

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        apache2 \
        apt-transport-https \
        ca-certificates \
        conntrack \
        curl \
        iputils-ping \
        less \
        openjdk-17-jdk \
        openssh-server \
        puppet \
        python3 \
        socat \
        sudo \
        vim \
        w3m \
    && rm -rf /var/lib/apt/lists/*

RUN cli_arch="$(dpkg --print-architecture)" \
    && case "$cli_arch" in \
        amd64) docker_arch="x86_64"; kubernetes_arch="amd64" ;; \
        arm64) docker_arch="aarch64"; kubernetes_arch="arm64" ;; \
        *) echo "Unsupported CLI architecture: $cli_arch" >&2; exit 1 ;; \
    esac \
    && curl -fsSL "https://download.docker.com/linux/static/stable/${docker_arch}/docker-29.1.3.tgz" -o /tmp/docker.tgz \
    && tar -xzf /tmp/docker.tgz --strip-components=1 -C /usr/local/bin docker/docker \
    && rm /tmp/docker.tgz \
    && curl -fsSL "https://storage.googleapis.com/minikube/releases/latest/minikube-linux-${kubernetes_arch}" -o /usr/local/bin/minikube \
    && chmod 0755 /usr/local/bin/minikube \
    && kubectl_version="$(curl -fsSL https://dl.k8s.io/release/stable.txt)" \
    && curl -fsSL "https://dl.k8s.io/release/${kubectl_version}/bin/linux/${kubernetes_arch}/kubectl" -o /usr/local/bin/kubectl \
    && chmod 0755 /usr/local/bin/kubectl \
    && groupadd -f docker

RUN useradd -m -s /bin/bash ansible \
    && echo "ansible:ansible" | chpasswd \
    && usermod -aG sudo,docker,root ansible \
    && echo "ansible ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/ansible \
    && chmod 0440 /etc/sudoers.d/ansible

RUN mkdir -p /home/ansible/.ssh \
    && chown ansible:ansible /home/ansible/.ssh \
    && chmod 700 /home/ansible/.ssh

RUN echo "StrictModes no" >> /etc/ssh/sshd_config

RUN mkdir -p /var/run/sshd

RUN printf '%s\n' \
    '#!/usr/bin/env bash' \
    'set -e' \
    'service apache2 start >/dev/null 2>&1 || true' \
    'exec /usr/sbin/sshd -D' \
    > /usr/local/bin/start-container \
    && chmod +x /usr/local/bin/start-container

EXPOSE 22 80

CMD ["/usr/local/bin/start-container"]
