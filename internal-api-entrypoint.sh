#!/bin/bash
set -e

REAL_GIT="/usr/local/libexec/real-git/git"
WORKSPACE="/home/devuser/workspace"

if [ ! -d "$WORKSPACE/.git" ] && [ -n "$GIT_REPO_URL" ]; then
  CLEAN_URL="${GIT_REPO_URL#https://}"
  CLEAN_URL="${CLEAN_URL#http://}"
  if [ -n "$GIT_TOKEN" ]; then
    CLONE_URL="https://x-access-token:${GIT_TOKEN}@${CLEAN_URL}"
  else
    CLONE_URL="https://${CLEAN_URL}"
  fi

  echo "Initializing hidden Internal API from branch: ${GIT_BRANCH:-main}"
  rm -rf /tmp/api-repo
  "$REAL_GIT" clone --single-branch --branch "${GIT_BRANCH:-main}" "$CLONE_URL" /tmp/api-repo
  cp -r /tmp/api-repo/. "$WORKSPACE/"
  rm -rf /tmp/api-repo
fi

unset GIT_TOKEN

echo "Starting hidden Internal API server on internal port 3000..."
exec "$WORKSPACE/node_modules/.bin/next" dev -H 0.0.0.0 -p 3000