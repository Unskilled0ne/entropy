#!/usr/bin/env bash
# Run the entropy CSPRNG proof inside a pinned Python image (real Mersenne
# Twister state recovery vs secrets).
set -uo pipefail

cd "$(dirname "$0")/.." || exit 1
docker run --rm -v "$PWD":/w -w /w python:3.12-slim python3 -I tests/test_entropy.py
