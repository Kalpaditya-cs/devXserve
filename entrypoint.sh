#!/bin/bash
set -e

REAL_GIT="/usr/local/libexec/real-git/git"
WORKSPACE="/home/devuser/workspace"
ROLE_TITLE="${ROLE_LABEL:-Developer}"

mkdir -p /home/devuser/.local/share/code-server/User

if [ "${IS_PROJECT_ADMIN:-false}" = "true" ]; then
  cat <<EOF > /home/devuser/.local/share/code-server/User/settings.json
{
  "workbench.startupEditor": "none",
  "window.title": "\${activeEditorShort}\${separator}devXserve (${ROLE_TITLE})"
}
EOF
else
  cat <<EOF > /home/devuser/.local/share/code-server/User/settings.json
{
  "workbench.startupEditor": "none",
  "window.title": "\${activeEditorShort}\${separator}devXserve (${ROLE_TITLE})",
  "explorer.enableDragAndDrop": false,
  "git.autofetch": false,
  "git.fetchOnPull": false,
  "chat.disableAIFeatures": true,
  "chat.commandCenter.enabled": false,
  "chat.agent.enabled": false,
  "inlineChat.enabled": false,
  "github.copilot.enable": {
    "*": false
  },
  "extensions.autoUpdate": false,
  "extensions.autoCheckUpdates": false,
  "extensions.ignoreRecommendations": true,
  "workbench.accounts.experimental.showEntitlements": false
}
EOF
fi

if [ ! -d "$WORKSPACE/.git" ] && [ -n "$GIT_REPO_URL" ] && [ -n "$GIT_BRANCH" ]; then
  CLEAN_URL="${GIT_REPO_URL#https://}"
  CLEAN_URL="${CLEAN_URL#http://}"

  if [ -n "$GIT_TOKEN" ]; then
    CLONE_URL="https://x-access-token:${GIT_TOKEN}@${CLEAN_URL}"
  else
    CLONE_URL="https://${CLEAN_URL}"
  fi

  echo "Initializing workspace (${ROLE_TITLE}) with branch: $GIT_BRANCH"
  rm -rf /tmp/repo-init
  "$REAL_GIT" clone --single-branch --branch "$GIT_BRANCH" "$CLONE_URL" /tmp/repo-init
  cp -r /tmp/repo-init/. "$WORKSPACE/"
  rm -rf /tmp/repo-init
fi

if [ -d "$WORKSPACE/.git" ]; then
  "$REAL_GIT" -C "$WORKSPACE" config user.name "${GIT_USER_NAME:-devuser}"
  "$REAL_GIT" -C "$WORKSPACE" config user.email "${GIT_USER_EMAIL:-devuser@local}"

  if [ "${IS_PROJECT_ADMIN:-false}" != "true" ] && [ "${ALLOW_GIT_PUSH:-true}" != "true" ]; then
    "$REAL_GIT" -C "$WORKSPACE" remote remove origin || true
  fi
fi

# Give Project Admin their own writable node_modules on first start
if [ "${IS_PROJECT_ADMIN:-false}" = "true" ] && [ ! -d "$WORKSPACE/node_modules" ] && [ -f "$WORKSPACE/package.json" ]; then
  echo "Installing writable node_modules for Project Admin..."
  (cd "$WORKSPACE" && /usr/local/bin/npm install --no-audit --no-fund)
fi

unset GIT_TOKEN

if [ "${IS_PROJECT_ADMIN:-false}" = "true" ]; then
  unset EXTENSIONS_GALLERY
  exec code-server \
    --bind-addr 0.0.0.0:8080 \
    --auth password \
    --app-name "devXserve" \
    --disable-telemetry \
    --disable-update-check \
    --disable-getting-started-override \
    "$WORKSPACE"
else
  exec code-server \
    --bind-addr 0.0.0.0:8080 \
    --auth password \
    --app-name "devXserve" \
    --disable-telemetry \
    --disable-update-check \
    --disable-getting-started-override \
    --disable-file-uploads \
    --disable-file-downloads \
    --extensions-dir /opt/locked-extensions \
    "$WORKSPACE"
fi