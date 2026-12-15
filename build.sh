#!/usr/bin/env bash
set -euo pipefail

repo_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$repo_dir"

build_dir="${1:-build}"
mkdir -p "$build_dir/site"

typst compile --font-path fonts main.typ "$build_dir/main.pdf"
typst compile --features html --format html --input format=html --font-path fonts main.typ "$build_dir/site/index.html"

echo "Built PDF: $build_dir/main.pdf"
echo "Built website: $build_dir/site/index.html"
