#!/usr/bin/bash

pandoc technical_manual.md -o technical_manual.pdf --pdf-engine=xelatex -V mainfont="DejaVu Serif" -V monofont="DejaVu Sans Mono"
pandoc product_datasheet.md -o product_datasheet.pdf --pdf-engine=xelatex -V mainfont="DejaVu Serif" -V monofont="DejaVu Sans Mono"

