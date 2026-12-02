#!/bin/bash
set -e

BASE_DIR="$(cd "$(dirname "$0")" && pwd)/workspaces"

lock_base() {
  local WS="$BASE_DIR/$1"
  echo "Locking base workspace: $1"
  chown -R root:root "$WS"
  chmod -R u=rwX,go=rX "$WS"

  # Keep .git and .next writable so git commit/push and npm run dev work
  if [ -d "$WS/.git" ]; then
    chown -R 1000:1000 "$WS/.git"
    chmod -R u+rwX "$WS/.git"
  fi
  mkdir -p "$WS/.next"
  chown -R 1000:1000 "$WS/.next"
  chmod -R u+rwX "$WS/.next"
}

unlock_path() {
  local TARGET="$BASE_DIR/$1/$2"
  if [ -d "$TARGET" ]; then
    chown -R 1000:1000 "$TARGET"
    chmod -R u+rwX "$TARGET"
  elif [ -f "$TARGET" ]; then
    chown 1000:1000 "$TARGET"
    chmod 644 "$TARGET"
  else
    echo "  (Note: skipped missing path $1/$2)"
  fi
}

# 1. Frontend Dev 1: ONLY pages/index.js + public/
lock_base "fe-dev1"
unlock_path "fe-dev1" "pages/index.js"
unlock_path "fe-dev1" "public"

# 2. Frontend Dev 2: ONLY styles/ + pages/_app.js + pages/_document.js
lock_base "fe-dev2"
unlock_path "fe-dev2" "styles"
unlock_path "fe-dev2" "pages/_app.js"
unlock_path "fe-dev2" "pages/_document.js"

# 3. Frontend Manager: ALL frontend files (no backend, no package.json/configs)
lock_base "fe-manager"
unlock_path "fe-manager" "pages/index.js"
unlock_path "fe-manager" "pages/_app.js"
unlock_path "fe-manager" "pages/_document.js"
unlock_path "fe-manager" "styles"
unlock_path "fe-manager" "public"

# 4. Backend Dev: ONLY pages/api/ + lib/
lock_base "be-dev"
unlock_path "be-dev" "pages/api"
unlock_path "be-dev" "lib"

# 5. Project Admin: COMPLETELY UNRESTRICTED (everything writable including package.json)
echo "Unlocking full workspace for Project Admin..."
chown -R 1000:1000 "$BASE_DIR/project-admin"
chmod -R u+rwX "$BASE_DIR/project-admin"

echo "=== All 5 Role Permissions Applied Successfully ==="