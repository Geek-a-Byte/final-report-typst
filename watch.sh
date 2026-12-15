#!/bin/sh
set -eu

cd "$(dirname "$0")"
exec typst watch --font-path fonts main.typ
