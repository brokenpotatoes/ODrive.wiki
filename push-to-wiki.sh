#!/usr/bin/env bash
set -euo pipefail

# Simple helper to publish the repository's local `wiki/` folder to the
# GitHub wiki repository. This is optional — you can push manually if you prefer.
#
# Usage:
#   ./wiki/push-to-wiki.sh [wiki-git-remote]
# Example:
#   ./wiki/push-to-wiki.sh git@github.com:brokenpotatoes/ODrive.wiki.git

DEFAULT_REMOTE="git@github.com:brokenpotatoes/ODrive.git"
REMOTE="${1:-$DEFAULT_REMOTE}"

# If the provided remote is not already a wiki repo, derive the wiki repo URL
# by appending `.wiki.git` to the base repo URL. Examples:
#  - https://github.com/owner/repo -> https://github.com/owner/repo.wiki.git
#  - git@github.com:owner/repo.git -> git@github.com:owner/repo.wiki.git
if echo "$REMOTE" | grep -q "\.wiki"; then
  WIKI_REMOTE="$REMOTE"
else
  if echo "$REMOTE" | grep -q "\.git$"; then
    base="${REMOTE%\.git}"
  else
    base="$REMOTE"
  fi
  WIKI_REMOTE="${base}.wiki.git"
fi

if [ ! -d "wiki" ]; then
  echo "Local wiki/ folder not found. Create your pages under ./wiki and try again." >&2
  exit 1
fi

TMPDIR=$(mktemp -d)
echo "Cloning wiki remote: $WIKI_REMOTE -> $TMPDIR"
if ! git clone --depth 1 "$WIKI_REMOTE" "$TMPDIR"; then
  echo "Failed to clone $WIKI_REMOTE. Check that the wiki is enabled and you have access." >&2
  rm -rf "$TMPDIR"
  exit 2
fi

echo "Syncing ./wiki/ -> $REMOTE"
echo "Syncing ./wiki/ -> $WIKI_REMOTE (excluding .git)"
# Exclude .git so we don't delete the cloned repo metadata when using --delete
rsync -av --delete --exclude='.git' --exclude='.git/*' wiki/ "$TMPDIR/"

cd "$TMPDIR"

# Commit only if there are changes
if git status --porcelain --untracked-files=all | grep -q .; then
  git add --all
  git commit -m "Update wiki from repo"
  echo "Pushing to remote..."
  git push origin HEAD || { echo "Push failed"; exit 3; }
  echo "Wiki updated successfully."
else
  echo "No changes to push."
fi

rm -rf "$TMPDIR"
