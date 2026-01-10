#!/usr/bin/env bash
set -euo pipefail
shopt -s nullglob

#Host paths (project root)
ROOT="${ROOT:-$(pwd)}"
RAW="$ROOT/raw_data"
LQO="$ROOT/results/1_long_qc"

mkdir -p \
  "$LQO"

#Run longQC
for i in "$RAW"/*.hifi_reads.fastq.gz; do 
  j="$(basename "$i" .hifi_reads.fastq.gz)"
  rm -rf "$LQO/$j"

  docker compose run --rm longqc \
  sampleqc \
  -x pb-sequel \
  -p 8 \
  -o "/output/$j" \
   "/input/$(basename "$i")"

done
