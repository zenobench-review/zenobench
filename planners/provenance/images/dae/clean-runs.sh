#!/usr/bin/env bash
# Remove all run outputs (results/dae/runs and the summary) before a fresh batch.
here="$(cd "$(dirname "$0")" && pwd)"
rm -rf "$here/../../results/dae/runs" "$here/../../results/dae/summary.txt"
