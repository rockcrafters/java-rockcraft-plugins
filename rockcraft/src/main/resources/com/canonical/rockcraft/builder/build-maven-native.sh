#!/bin/sh -e
set -eo pipefail

# Common variable exports
export GRAALVM_HOME=/graalvm-ce/
export MAVEN_EXECUTABLE=/usr/share/maven/bin/mvn

# Ensure that "Maven" is available on system
if [[ ! -f "${MAVEN_EXECUTABLE}" ]]; then
    echo "ERROR: 'mvn' was not found on PATH" >&2
    exit 1
fi

# Handle building normally if not within buildpack context
if [[ -z "${CNB_LAYERS_DIR}" ]]; then
    WORKDIR=${1:-`pwd`}
    if [ $# -gt 0 ]; then
        shift
    fi

    # Define the incoming task to be executed
    if [ $# -eq 0 ]; then
        TASK="!!goal!!"
    else
        TASK=$@
    fi

    # Execute our Maven task as requested
    export HOME=/var/lib/pebble/default
    ${MAVEN_EXECUTABLE} -f ${WORKDIR} -Pnative native:compile $TASK

    # Exit since not running a buildpack command
    exit 0
fi

# 1. Show some immediate logging outputs
echo "--> Maven Buildpack"
echo "--> Extracting Project"

# 2. Start by preparing our buildpack layer
MAVEN_LAYER="${CNB_LAYERS_DIR}/maven"
mkdir -p "${CNB_LAYERS_DIR}/.cache"

# 3. Prepare our metadata for the buildpack
echo "--> Defining 'maven.toml'"
cat > "${CNB_LAYERS_DIR}/maven.toml" << EOL
[types]
launch = true
EOL

# 4. Build our application with system Maven
echo "--> Building Project"
${MAVEN_EXECUTABLE} -Pnative clean native:compile

# 5. Determine our resulting artifact to run
echo "--> Resolving Artifact"
MAVEN_ARTIFACT=$(find target -maxdepth 1 -type f -executable | head -n 1)
if [[ -z "$MAVEN_ARTIFACT" || ! -s "$MAVEN_ARTIFACT" ]]; then
    echo "ERROR: 'mvn native:compile' artifact not found or is empty" >&2
    exit 1
fi

# 4. Setup our launch configuration
echo "--> Defining 'launch.toml'"
cat > "${MAVEN_LAYER}/launch.toml" << EOL
[[processes]]
type = "web"
default = true
command = ["${MAVEN_ARTIFACT}"]
EOL
