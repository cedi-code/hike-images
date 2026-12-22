#!/usr/bin/env bash
set -euo pipefail

# Convert all JPEG/PNG images in this directory tree to .webp using ImageMagick.
# Keeps original files (already ignored via .gitignore) and skips existing .webp files
# unless --force is passed.

QUALITY="${QUALITY:-85}"
FORCE=false

usage() {
  cat <<EOF
Usage: $(basename "$0") [-q QUALITY] [-f|--force] [-h|--help]

Options:
  -q QUALITY   WebP quality 1-100 (default: $QUALITY)
  -f, --force  Re-convert even if the .webp file already exists
  -h, --help   Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    -q)
      QUALITY="${2:?Missing value for -q}"
      shift 2
      ;;
    -f|--force)
      FORCE=true
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      usage >&2
      exit 1
      ;;
  esac
done

if ! command -v convert >/dev/null 2>&1; then
  echo "Error: ImageMagick 'convert' command not found." >&2
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

converted=0
skipped=0

while IFS= read -r -d '' src; do
  dst="${src%.*}.webp"

  if [[ "$FORCE" == false && -f "$dst" ]]; then
    ((skipped++)) || true
    continue
  fi

  echo "Converting: ${src#"$SCRIPT_DIR"/} -> ${dst#"$SCRIPT_DIR"/}"
  convert "$src" -auto-orient -quality "$QUALITY" "$dst"
  ((converted++)) || true
done < <(find "$SCRIPT_DIR" -path "$SCRIPT_DIR/.git" -prune -o -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' \) -print0 | sort -z)

echo "Done. Converted: $converted, Skipped (already exists): $skipped"
