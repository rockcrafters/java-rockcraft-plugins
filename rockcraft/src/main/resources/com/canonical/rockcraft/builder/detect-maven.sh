#!/bin/sh -e
set -eo pipefail

# Can simply check if a "pom.xml" file exists
if [[ ! -f "pom.xml" ]]; then
    exit 100
fi

# Fail when we have a MANIFEST.MF file
if [[ -f "META-INF" || -f "MANIFEST.MF" ]]; then
    exit 100
fi
