#!/bin/zsh

set -u

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

if ! command -v node >/dev/null 2>&1; then
  echo ""
  echo "node nao encontrado."
  echo "Instale o Node.js para usar o watcher automatico."
  echo ""
  read "?Pressione Enter para fechar..."
  exit 1
fi

cd "$PROJECT_DIR" || exit 1

echo ""
echo "Iniciando watcher automatico de conversao..."
echo ""

node scripts/watch-convert.js

STATUS="$?"
echo ""
echo "Watcher encerrado com codigo $STATUS."
echo ""
read "?Pressione Enter para fechar..."
exit "$STATUS"
