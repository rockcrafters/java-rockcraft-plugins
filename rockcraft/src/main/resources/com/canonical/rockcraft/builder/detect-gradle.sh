#!/bin/sh -e
set -eo pipefail

# Common list of potential Gradle configuration files
FILES=(
    "build.gradle"
    "build.gradle.kts"
    "settings.gradle"
    "settings.gradle.kts"
)

# Search through the potential configuration files
for file in "${FILES[@]}"; do
    if [[ -f "${file}" ]]; then
        exit 0
    fi
done

# Declare no suitable Gradle configuration was found
exit 100
