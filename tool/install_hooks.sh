#!/bin/sh
# Installs the repository git hooks (post-commit graphify update).
set -eu
cd "$(dirname "$0")/.."
cp .githooks/post-commit .git/hooks/post-commit
chmod +x .git/hooks/post-commit
echo "Installed .git/hooks/post-commit"
