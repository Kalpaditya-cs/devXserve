#!/bin/bash
REAL_GIT="/usr/local/libexec/real-git/git"
ALLOWED_BRANCH="${GIT_BRANCH:-}"

# Project Admin has full unrestricted Git unless LOCK_ADMIN_BRANCH=true
if [ "${IS_PROJECT_ADMIN:-false}" = "true" ] && [ "${LOCK_ADMIN_BRANCH:-false}" != "true" ]; then
  exec "$REAL_GIT" "$@"
fi

if [ "$#" -eq 0 ]; then
  echo "Access Denied: Bare 'git' is restricted. Allowed: status, add, commit, diff, log, show, stash, restore, push." >&2
  exit 1
fi

case "$1" in
  --version|-v)
    exec "$REAL_GIT" "$1"
    ;;
  -*)
    echo "Access Denied: Global git flag '$1' is blocked in this environment." >&2
    exit 1
    ;;
esac

CMD="$1"
shift

case "$CMD" in
  status|add|commit|diff|log|show|stash|restore|rm|mv)
    exec "$REAL_GIT" "$CMD" "$@"
    ;;

  rev-parse)
    for arg in "$@"; do
      case "$arg" in
        --all|--branches*|--remotes*|--tags*)
          echo "Access Denied: Flag '$arg' is blocked." >&2
          exit 1
          ;;
      esac
    done
    exec "$REAL_GIT" rev-parse "$@"
    ;;

  symbolic-ref)
    if [ "$*" = "--short HEAD" ] || [ "$*" = "HEAD" ]; then
      exec "$REAL_GIT" symbolic-ref "$@"
    fi
    echo "Access Denied: Modifying refs via 'git symbolic-ref' is blocked." >&2
    exit 1
    ;;

  push)
    if [ "${ALLOW_GIT_PUSH:-true}" != "true" ]; then
      echo "Access Denied: 'git push' is disabled. Commit your code locally; your admin handles pushing." >&2
      exit 1
    fi
    if [ -z "$ALLOWED_BRANCH" ]; then
      echo "Access Denied: No allotted branch configured." >&2
      exit 1
    fi
    for arg in "$@"; do
      case "$arg" in
        -f|--force|--force-with-lease*|--all|--mirror|--tags|-d|--delete|--prune|*:*)
          echo "Access Denied: Option or refspec '$arg' is blocked on 'git push'." >&2
          exit 1
          ;;
        -u|--set-upstream|origin|"$ALLOWED_BRANCH")
          ;;
        *)
          echo "Access Denied: You may only push to your allotted branch '$ALLOWED_BRANCH' (blocked: '$arg')." >&2
          exit 1
          ;;
      esac
    done
    exec "$REAL_GIT" push origin "$ALLOWED_BRANCH"
    ;;

  *)
    echo "Access Denied: 'git $CMD' is restricted in this environment. You can only work on branch '$ALLOWED_BRANCH'." >&2
    exit 1
    ;;
esac