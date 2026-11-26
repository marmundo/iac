FROM ubuntu:24.04

RUN apt-get update \
 && apt-get install -y --no-install-recommends openssh-server python3 python3-apt sudo iproute2 iputils-ping curl \
 && mkdir -p /run/sshd \
 && rm -rf /var/lib/apt/lists/*

RUN useradd -m -s /bin/bash aluno \
 && usermod -p '*' aluno \
 && echo "aluno ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/aluno \
 && mkdir -p /home/aluno/.ssh && chmod 700 /home/aluno/.ssh

COPY authorized_keys /home/aluno/.ssh/authorized_keys
RUN chown -R aluno:aluno /home/aluno/.ssh && chmod 600 /home/aluno/.ssh/authorized_keys

EXPOSE 22
CMD ["/usr/sbin/sshd", "-D"]
