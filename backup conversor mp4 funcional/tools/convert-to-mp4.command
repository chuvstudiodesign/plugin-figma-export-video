#!/bin/zsh

set -u

SCRIPT_PATH="$0"
SCRIPT_DIR="$(cd "$(dirname "$SCRIPT_PATH")" && pwd)"

show_usage() {
  echo ""
  echo "Uso:"
  echo "  1. Arraste um .png animado ou .gif em cima deste arquivo"
  echo "  2. Ou rode no Terminal:"
  echo "     \"$SCRIPT_PATH\" \"/caminho/para/arquivo.png\""
  echo ""
}

if ! command -v ffmpeg >/dev/null 2>&1; then
  echo ""
  echo "ffmpeg nao encontrado."
  echo ""
  echo "Instale com Homebrew:"
  echo "  brew install ffmpeg"
  echo ""
  echo "Depois rode novamente este conversor."
  echo ""
  read "?Pressione Enter para fechar..."
  exit 1
fi

if [ "$#" -eq 0 ]; then
  echo ""
  echo "Nenhum arquivo foi informado."
  show_usage
  read "?Pressione Enter para fechar..."
  exit 1
fi

INPUT_PATH="$1"

if [ ! -f "$INPUT_PATH" ]; then
  echo ""
  echo "Arquivo nao encontrado:"
  echo "  $INPUT_PATH"
  echo ""
  read "?Pressione Enter para fechar..."
  exit 1
fi

INPUT_DIR="$(cd "$(dirname "$INPUT_PATH")" && pwd)"
INPUT_FILE="$(basename "$INPUT_PATH")"
INPUT_NAME="${INPUT_FILE%.*}"
INPUT_EXT="${INPUT_FILE##*.}"
INPUT_EXT_LOWER="$(printf '%s' "$INPUT_EXT" | tr '[:upper:]' '[:lower:]')"
OUTPUT_PATH="$INPUT_DIR/$INPUT_NAME.mp4"

case "$INPUT_EXT_LOWER" in
  png|gif)
    ;;
  *)
    echo ""
    echo "Formato nao suportado: .$INPUT_EXT_LOWER"
    echo "Use um arquivo .png animado ou .gif."
    echo ""
    read "?Pressione Enter para fechar..."
    exit 1
    ;;
esac

echo ""
echo "Convertendo:"
echo "  Entrada: $INPUT_PATH"
echo "  Saida:   $OUTPUT_PATH"
echo ""

ffmpeg \
  -y \
  -i "$INPUT_PATH" \
  -movflags +faststart \
  -pix_fmt yuv420p \
  -vf "pad=ceil(iw/2)*2:ceil(ih/2)*2:color=black@0" \
  "$OUTPUT_PATH"

STATUS="$?"

echo ""
if [ "$STATUS" -eq 0 ]; then
  echo "Conversao concluida com sucesso."
  echo "Arquivo gerado:"
  echo "  $OUTPUT_PATH"
else
  echo "A conversao falhou com codigo $STATUS."
fi
echo ""

read "?Pressione Enter para fechar..."
exit "$STATUS"
