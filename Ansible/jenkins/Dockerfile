FROM jenkins/jenkins:lts-jdk17

USER root

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        ansible \
        curl \
        iputils-ping \
        jq \
        netcat-openbsd \
        openssh-client \
        python3 \
    && rm -rf /var/lib/apt/lists/*

RUN mkdir -p /var/jenkins_home/.ssh \
    && chown -R jenkins:jenkins /var/jenkins_home/.ssh \
    && chmod 700 /var/jenkins_home/.ssh

RUN jenkins-plugin-cli --plugins \
        configuration-as-code \
        oic-auth

COPY jenkins-lab-entrypoint.sh /usr/local/bin/jenkins-lab-entrypoint
COPY basic-security.groovy /usr/share/jenkins/ref/init.groovy.d/basic-security.groovy
COPY jenkins-keycloak.yaml /usr/share/jenkins/ref/casc_configs/jenkins-keycloak.yaml
RUN chmod +x /usr/local/bin/jenkins-lab-entrypoint

USER jenkins

ENTRYPOINT ["/usr/local/bin/jenkins-lab-entrypoint"]
