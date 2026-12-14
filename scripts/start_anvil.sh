#!/usr/bin/env bash

cd "$(dirname "$0")/.." || exit 1

echo "Starting MiniAMM local blockchain..."

anvil --port 8545 --chain-id 31337