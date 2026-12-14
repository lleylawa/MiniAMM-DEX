#!/usr/bin/env bash

cd "$(dirname "$0")/../frontend" || exit 1

echo "Starting MiniAMM Frontend..."
echo "Open http://localhost:8000"

py -m http.server 8000