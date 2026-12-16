#!/usr/bin/env bash
# HTML -> PDF beside it, plus a numbered contact sheet of its pages to look at.
# usage: build-pdf.sh <file.html>...
set -euo pipefail
(($#)) || { sed -n 2,3p "$0"; exit 2; }
chrome=$(command -v chromium || command -v google-chrome || command -v chrome) || { echo "chromium not found"; exit 1; }
for html in "$@"; do
  html=$(realpath "$html"); pdf="${html%.html}.pdf"; name=$(basename "$pdf" .pdf)
  grep -q 'TEMPLATE-SAMPLE' "$html" && { echo "FAILED $name: template sample content is still in the file"; exit 1; }
  rm -f "$pdf"
  "$chrome" --headless --disable-gpu --no-pdf-header-footer --print-to-pdf="$pdf" "file://$html" 2>/dev/null
  [[ -s $pdf ]] || { echo "FAILED $name: no PDF written"; exit 1; }
  dir=$(mktemp -d "${TMPDIR:-/tmp}/pack-$name-XXXX"); pdftoppm -r 80 -png "$pdf" "$dir/p"
  echo "$pdf: $(pdfinfo "$pdf" | awk '/^Pages/{print $2}') pages"
  n=0; for p in "$dir"/p-*.png; do n=$((n+1))
    # height of the printed part, as a share of the page
    h=$(magick "$p" -fuzz 8% -trim -format '%[fx:100*(page.y+h)/page.height]' info: 2>/dev/null || echo 100)
    awk -v h="$h" 'BEGIN{exit !(h<30)}' && printf '  CHECK page %d: only the top %.0f%% is used\n' "$n" "$h"
  done
  montage -label '%f' "$dir"/p-*.png -tile 4x -geometry 620x+8+8 "$dir/sheet.png" 2>/dev/null
  echo "  look at: $(ls "$dir"/sheet*.png | tr '\n' ' ')"
done
