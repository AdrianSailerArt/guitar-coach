#!/bin/zsh
# Tests optimiert und parallel: die Klangtests sind unoptimiert sehr langsam.
set -e
cd "${0:A:h}/.."
# Eigener Ordner, damit Tests und App-Build sich nicht gegenseitig neu übersetzen.
swift test --scratch-path .build/tests -c release -Xswiftc -enable-testing --parallel "$@"
