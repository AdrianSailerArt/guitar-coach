#!/bin/zsh
# Tests optimiert und parallel: die Klangtests sind unoptimiert sehr langsam.
set -e
cd "${0:A:h}/.."
swift test -c release -Xswiftc -enable-testing --parallel "$@"
