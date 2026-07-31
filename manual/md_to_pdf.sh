#!/usr/bin/bash

# Use an array so arguments containing spaces (e.g. "DejaVu Sans Mono")
# are passed to pandoc as a single token instead of being word-split.

COMMON=(
  -V geometry:margin=0.6in
  -V fontsize=9pt
  -V mainfont="DejaVu Serif"
  -V monofont="DejaVu Sans Mono"
  --variable=header-includes:"\setlength{\tabcolsep}{3pt}\renewcommand{\arraystretch}{1.25}\usepackage{tabularx}"
)

pandoc technical_manual.md -o technical_manual.pdf --pdf-engine=xelatex "${COMMON[@]}"
pandoc product_datasheet.md  -o product_datasheet.pdf  --pdf-engine=xelatex "${COMMON[@]}"
