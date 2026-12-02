FROM node:22-bookworm-slim

ENV DEBIAN_FRONTEND=noninteractive
ENV LANG=C.UTF-8
ENV LC_ALL=C.UTF-8
ENV EXTENSIONS_GALLERY="{}"
ENV NEXT_TELEMETRY_DISABLED=1

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        ca-certificates \
        curl \
        git \
        openssh-client \
        procps \
    && rm -rf /var/lib/apt/lists/*

# Install code-server and lock Marketplace / built-in logins / AI for developer containers
RUN curl -fsSL https://code-server.dev/install.sh | sh \
    && rm -rf \
        /usr/lib/code-server/lib/vscode/extensions/github-authentication \
        /usr/lib/code-server/lib/vscode/extensions/microsoft-authentication \
        /usr/lib/code-server/lib/vscode/extensions/github \
        /usr/lib/code-server/lib/vscode/extensions/tunnel-forwarding \
        /usr/lib/code-server/lib/vscode/extensions/copilot* \
    && node -e 'const fs=require("fs"); const f="/usr/lib/code-server/lib/vscode/product.json"; const p=JSON.parse(fs.readFileSync(f,"utf8")); delete p.extensionsGallery; delete p.defaultChatAgent; delete p.chatParticipantRegistry; delete p.aiConfig; delete p.configurationSync; delete p.editSessions; fs.writeFileSync(f, JSON.stringify(p,null,2));' \
    && mkdir -p /opt/locked-extensions \
    && echo '[]' > /opt/locked-extensions/extensions.json \
    && chown -R root:root /opt/locked-extensions \
    && chmod 555 /opt/locked-extensions \
    && chmod 444 /opt/locked-extensions/extensions.json

# Create non-root user (UID 1000)
RUN userdel -r node \
    && (groupdel node 2>/dev/null || true) \
    && groupadd -g 1000 devuser \
    && useradd -m -u 1000 -g 1000 -s /bin/bash devuser \
    && mkdir -p /home/devuser/workspace \
    && chown -R devuser:devuser /home/devuser

# Pre-install real demo-nextjs-app libraries into read-only node_modules
COPY stack/package.json /home/devuser/workspace/package.json
RUN cd /home/devuser/workspace \
    && npm install --no-audit --no-fund \
    && rm -f /home/devuser/workspace/package.json /home/devuser/workspace/package-lock.json \
    && chown -R root:root /home/devuser/workspace/node_modules \
    && chmod -R u=rwX,go=rX /home/devuser/workspace/node_modules

# Lock Git with wrapper + global ignore & safe.directory
RUN mkdir -p /usr/local/libexec/real-git \
    && mv /usr/bin/git /usr/local/libexec/real-git/git

COPY git-wrapper.sh /usr/bin/git
COPY entrypoint.sh /usr/local/bin/entrypoint.sh
COPY internal-api-entrypoint.sh /usr/local/bin/internal-api-entrypoint.sh

RUN sed -i 's/\r$//' /usr/bin/git /usr/local/bin/entrypoint.sh /usr/local/bin/internal-api-entrypoint.sh \
    && chown root:root /usr/bin/git /usr/local/bin/entrypoint.sh /usr/local/bin/internal-api-entrypoint.sh \
    && chmod 755 /usr/bin/git /usr/local/bin/entrypoint.sh /usr/local/bin/internal-api-entrypoint.sh \
    && printf "node_modules/\n.next/\n" > /etc/gitignore_global \
    && /usr/local/libexec/real-git/git config --system core.excludesfile /etc/gitignore_global \
    && /usr/local/libexec/real-git/git config --system --add safe.directory /home/devuser/workspace

# Lock npm for developers (Project Admin bypasses via IS_PROJECT_ADMIN=true)
RUN rm -f /usr/local/bin/npm /usr/local/bin/npx /usr/local/bin/corepack /usr/local/bin/yarn /usr/local/bin/yarnpkg
COPY npm-wrapper.sh /usr/local/bin/npm
RUN sed -i 's/\r$//' /usr/local/bin/npm \
    && chown root:root /usr/local/bin/npm \
    && chmod 755 /usr/local/bin/npm \
    && printf "offline=true\nregistry=http://127.0.0.1:9/\naudit=false\nfund=false\nupdate-notifier=false\n" > /usr/local/etc/npmrc \
    && chmod 444 /usr/local/etc/npmrc \
    && apt-get purge -y curl wget 2>/dev/null || true \
    && apt-get autoremove -y \
    && rm -f /usr/bin/curl /usr/bin/wget /usr/bin/scp /usr/bin/sftp /usr/bin/ftp \
    && rm -rf /var/lib/apt/lists/*

# Apply devXserve Demo / devXserve branding
COPY branding/logo.png /usr/lib/code-server/src/browser/media/company-logo.png
COPY branding/login.html /usr/lib/code-server/src/browser/pages/login.html
RUN cp /usr/lib/code-server/src/browser/media/company-logo.png /usr/lib/code-server/src/browser/media/favicon.ico \
    && cp /usr/lib/code-server/src/browser/media/company-logo.png /usr/lib/code-server/src/browser/media/pwa-icon-192.png \
    && cp /usr/lib/code-server/src/browser/media/company-logo.png /usr/lib/code-server/src/browser/media/pwa-icon-512.png \
    && node -e 'const fs=require("fs"); const b64=fs.readFileSync("/usr/lib/code-server/src/browser/media/company-logo.png").toString("base64"); fs.writeFileSync("/usr/lib/code-server/src/browser/media/favicon-dark-support.svg", `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64"><image href="data:image/png;base64,${b64}" width="64" height="64"/></svg>`);' \
    && node -e 'const fs=require("fs"); const f="/usr/lib/code-server/lib/vscode/product.json"; const p=JSON.parse(fs.readFileSync(f,"utf8")); p.nameShort="devXserve"; p.nameLong="devXserve"; p.applicationName="devXserve"; fs.writeFileSync(f, JSON.stringify(p,null,2));' \
    && chmod 644 /usr/lib/code-server/src/browser/media/* /usr/lib/code-server/src/browser/pages/login.html

USER devuser
WORKDIR /home/devuser/workspace
EXPOSE 8080 3000

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]