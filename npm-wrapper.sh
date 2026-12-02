#!/bin/bash
REAL_NODE="/usr/local/bin/node"
REAL_NPM="/usr/local/lib/node_modules/npm/bin/npm-cli.js"

# Project Admin can run any npm command (including npm install) online
if [ "${IS_PROJECT_ADMIN:-false}" = "true" ]; then
  export NPM_CONFIG_OFFLINE=false
  export NPM_CONFIG_REGISTRY="https://registry.npmjs.org/"
  exec "$REAL_NODE" "$REAL_NPM" "$@"
fi

if [ "$#" -eq 0 ]; then
  echo "Access Denied: Bare 'npm' is restricted. Allowed: npm run <script>, npm start, npm test, npm list." >&2
  exit 1
fi

case "$1" in
  -v|--version)
    exec "$REAL_NODE" "$REAL_NPM" "$1"
    ;;
  run|run-script|start|test|ls|list)
    CMD="$1"
    shift
    exec "$REAL_NODE" "$REAL_NPM" "$CMD" "$@"
    ;;
  *)
    echo "Access Denied: 'npm $1' is blocked. All required libraries are pre-installed by your admin." >&2
    exit 1
    ;;
esac