#!/usr/bin/env bash
# Compiles the program in this folder with `juliac --trim` and runs it.
set -euo pipefail
cd "$(dirname "$0")"
build=$(mktemp -d)
julia --project="$build" -e 'using Pkg; Pkg.add("JuliaC")'
julia --project=. -e 'using Pkg; Pkg.instantiate()'
julia --project="$build" -e 'using JuliaC; JuliaC.main(ARGS)' -- \
    --output-exe trimtest --bundle "$build/out" --trim=safe --experimental .
run() { "$build/out/bin/trimtest" "$1" || true; }
check() { [ "$(run "$1")" = "$2" ] || { echo "'$1' gave '$(run "$1")'"; exit 1; }; }
check 'Hello {{ name | title }}!' 'Hello World!'
check '{% for x in items %}{{ loop.index }}:{{ x }} {% endfor %}{{ items | tojson }}' \
    '1:1 2:2.5 3:a [1, 2.5, "a"]'
check '{{ 1 / 0 }}' 'error: division by zero'
echo "trim test passed"
