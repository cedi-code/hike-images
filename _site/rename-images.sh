#!/usr/bin/env bash
set -euo pipefail

# Rename newly added .webp images (and matching .jpg/.jpeg originals) in each folder to:
#   <foldername>_horizontal_<n>.webp
#   <foldername>_vertical_<n>.webp
# Already-renamed files are skipped (so existing numbers/URLs never shift),
# and new files continue from the highest existing index in that folder.

if ! command -v identify >/dev/null 2>&1; then
  echo "Error: ImageMagick 'identify' command not found." >&2
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

while IFS= read -r -d '' dir; do
  foldername="$(basename "$dir")"
  h_max=0
  v_max=0
  declare -a new_webps=()

  while IFS= read -r -d '' webp; do
    base="$(basename "$webp" .webp)"
    if [[ "$base" =~ ^${foldername}_horizontal_([0-9]+)$ ]]; then
      n="${BASH_REMATCH[1]}"
      (( n > h_max )) && h_max="$n"
    elif [[ "$base" =~ ^${foldername}_vertical_([0-9]+)$ ]]; then
      n="${BASH_REMATCH[1]}"
      (( n > v_max )) && v_max="$n"
    else
      new_webps+=("$webp")
    fi
  done < <(find "$dir" -maxdepth 1 -type f -name '*.webp' -print0 | sort -z)

  for webp in ${new_webps[@]+"${new_webps[@]}"}; do
    read -r width height < <(identify -ping -format "%w %h\n" "$webp")
    if (( width >= height )); then
      ((h_max++)) || true
      target_base="${foldername}_horizontal_${h_max}"
    else
      ((v_max++)) || true
      target_base="${foldername}_vertical_${v_max}"
    fi

    src_base="${webp%.webp}"
    dst_base="${dir}/${target_base}"

    echo "Renamed: ${dst_base#"$SCRIPT_DIR"/}.webp"
    mv -- "$webp" "${dst_base}.webp"

    for ext in jpg jpeg JPG JPEG; do
      if [[ -f "${src_base}.${ext}" ]]; then
        echo "Renamed: ${dst_base#"$SCRIPT_DIR"/}.${ext}"
        mv -- "${src_base}.${ext}" "${dst_base}.${ext}"
      fi
    done
  done
done < <(find "$SCRIPT_DIR" -path "$SCRIPT_DIR/.git" -prune -o -type f -name '*.webp' -printf '%h\0' | sort -zu)

echo "Done."
