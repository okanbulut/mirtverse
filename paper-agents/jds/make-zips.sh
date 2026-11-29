#!/bin/sh
# Build the JDS submission files. Run from paper-agents/ after `python3 jds/make-jds.py` and a LaTeX build.
# Writes jds/out/paper-jds.zip (manuscript sources) and jds/out/supplement.zip (reproducibility material).
set -e
TB_DATA=${TB_DATA:-/tmp/tb/agent-psychometrics/data/terminalbench/responses_per_attempt.jsonl}
out=jds/out; rm -rf "$out"; mkdir -p "$out/ms/figures" "$out/sup/R" "$out/sup/figures" "$out/sup/data/terminalbench"
cp jds/paper-jds.tex jds/refs-jds.bib jds/jdsart.cls jds/jds2.bst jds/paper-jds.pdf "$out/ms/"
cp figures/*.pdf "$out/ms/figures/"
cp R/*.R "$out/sup/R/"; cp figures/*.pdf "$out/sup/figures/"; cp jds/supplement-README.md "$out/sup/README.md"
cp "$TB_DATA" "$out/sup/data/terminalbench/"
cp "$(dirname "$TB_DATA")/../../LICENSE" "$out/sup/data/terminalbench/LICENSE"
(cd "$out/ms" && zip -qr ../paper-jds.zip .)
(cd "$out/sup" && zip -qr ../supplement.zip .)
rm -rf "$out/ms" "$out/sup"
ls -la "$out"
