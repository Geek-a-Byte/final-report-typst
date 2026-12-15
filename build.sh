#!/usr/bin/env bash
set -euo pipefail

repo_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$repo_dir"

build_dir="${1:-build}"
mkdir -p "$build_dir/site"

typst compile --font-path fonts main.typ "$build_dir/main.pdf"
typst compile --features html --format html --input format=html --font-path fonts main.typ "$build_dir/site/report.html"
cp "$build_dir/main.pdf" "$build_dir/site/main.pdf"

cat > "$build_dir/site/index.html" <<'HTML'
<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <meta name="theme-color" content="#f4f5f7">
  <title>Final Report · CS 6341 Robotics Group 5</title>
  <style>
    * { box-sizing: border-box; }
    html, body { height: 100%; margin: 0; }
    body { display: flex; flex-direction: column; background: #f4f5f7; color: #17202a; font: 15px/1.4 system-ui, sans-serif; }
    header { display: flex; align-items: center; justify-content: space-between; gap: 1rem; padding: .7rem 1rem; background: white; border-bottom: 1px solid #d9dee5; }
    header strong { font-size: .95rem; }
    nav { display: flex; gap: 1rem; }
    a { color: #1456a0; }
    main { flex: 1; min-height: 0; }
    iframe { display: block; width: 100%; height: 100%; border: 0; }
    @media (max-width: 560px) { header { align-items: flex-start; flex-direction: column; gap: .35rem; } nav { gap: .8rem; } }
  </style>
</head>
<body>
  <header>
    <strong>CS 6341 Robotics Group 5 · Final Report</strong>
    <nav aria-label="Report links">
      <a href="main.pdf#view=FitH" target="_blank" rel="noopener">Open PDF in new tab</a>
      <a href="report.html">HTML version</a>
    </nav>
  </header>
  <main>
    <iframe title="Final report PDF" src="main.pdf#view=FitH"></iframe>
  </main>
</body>
</html>
HTML

echo "Built PDF: $build_dir/main.pdf"
echo "Built website: $build_dir/site/index.html (PDF viewer)"
