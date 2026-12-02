#!/usr/bin/env bash
set -Eeuo pipefail

if (($# != 1)); then
  echo "Usage: compress <file-or-directory>" >&2
  exit 2
fi

if [[ ! -e "$1" ]]; then
  echo "Path does not exist: $1" >&2
  exit 1
fi

tar -cvzf "$1.tar.gz" -- "$1"
