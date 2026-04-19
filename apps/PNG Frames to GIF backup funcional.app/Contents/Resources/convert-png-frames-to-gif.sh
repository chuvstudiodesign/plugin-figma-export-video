#!/bin/zsh

set -euo pipefail

export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH"

usage() {
  echo "Uso:"
  echo "  $0 \"/pasta/com/pngs\" \"/caminho/de/saida.gif\""
}

if ! command -v ffmpeg >/dev/null 2>&1; then
  echo "ffmpeg nao encontrado. Instale com: brew install ffmpeg" >&2
  exit 1
fi

if [ "$#" -lt 2 ]; then
  usage >&2
  exit 1
fi

INPUT_DIR="$1"
OUTPUT_GIF="$2"

if [ ! -d "$INPUT_DIR" ]; then
  echo "Pasta de entrada nao encontrada: $INPUT_DIR" >&2
  exit 1
fi

OUTPUT_DIR="$(dirname "$OUTPUT_GIF")"
mkdir -p "$OUTPUT_DIR"

if [[ "${OUTPUT_GIF:l}" != *.gif ]]; then
  OUTPUT_GIF="${OUTPUT_GIF}.gif"
fi

TMP_DIR="$(mktemp -d)"
cleanup() {
  rm -rf "$TMP_DIR"
}
trap cleanup EXIT

typeset -a files
files=("${(@f)$(find "$INPUT_DIR" -maxdepth 1 -type f \( -iname '*.png' \) | sort -V)}")

if [ "${#files[@]}" -eq 0 ]; then
  echo "Nenhum arquivo PNG encontrado em: $INPUT_DIR" >&2
  exit 1
fi

index=1
for file in "${files[@]}"; do
  ln -s "$file" "$TMP_DIR/frame_$(printf '%06d' "$index").png"
  index=$((index + 1))
done

PALETTE_PATH="$TMP_DIR/palette.png"
TMP_OUTPUT_GIF="$TMP_DIR/output.gif"

ffmpeg \
  -y \
  -framerate 60 \
  -i "$TMP_DIR/frame_%06d.png" \
  -vf "palettegen=max_colors=256:stats_mode=full" \
  "$PALETTE_PATH" >/dev/null 2>&1

ffmpeg \
  -y \
  -framerate 60 \
  -i "$TMP_DIR/frame_%06d.png" \
  -i "$PALETTE_PATH" \
  -lavfi "paletteuse=dither=sierra2_4a:diff_mode=rectangle" \
  -loop 0 \
  "$TMP_OUTPUT_GIF"

if [ ! -s "$TMP_OUTPUT_GIF" ]; then
  echo "FFmpeg nao gerou um GIF valido." >&2
  exit 1
fi

GIF_HEADER="$(LC_ALL=C head -c 6 "$TMP_OUTPUT_GIF" || true)"
if [ "$GIF_HEADER" != "GIF87a" ] && [ "$GIF_HEADER" != "GIF89a" ]; then
  echo "Arquivo gerado nao parece ser um GIF valido." >&2
  exit 1
fi

mv -f "$TMP_OUTPUT_GIF" "$OUTPUT_GIF"

echo "$OUTPUT_GIF"
