#!/bin/sh -e
set -eo pipefail

# Common variable exports
export GRAALVM_HOME=/graalvm-ce/

# Ensure that "Gradle" is available on PATH
if ! command -v gradle &> /dev/null; then
    echo "ERROR: 'gradle' was not found on PATH" >&2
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

    # Execute our Gradle task as requested
    export GRADLE_USER_HOME="${WORKDIR}/.gradle"
    gradle nativeCompile -p ${WORKDIR} --no-daemon $TASK

    # Exit since not running a buildpack command
    exit 0
fi

# 1. Show some immediate logging outputs
echo "--> Gradle Buildpack"
echo "--> Extracting Project"

# 2. Start by preparing our buildpack layer
GRADLE_LAYER="${CNB_LAYERS_DIR}/gradle"
mkdir -p "${CNB_LAYERS_DIR}/.cache"

# 3. Prepare our metadata for the buildpack
echo "--> Defining 'gradle.toml'"
cat > "${CNB_LAYERS_DIR}/gradle.toml" << EOL
[types]
launch = true
EOL

# 4. Build our application with system Gradle
echo "--> Building Project"
gradle clean nativeCompile --no-daemon

# 5. Determine our resulting artifact to run
echo "--> Resolving Artifact"
GRADLE_ARTIFACT=$(find build/native/nativeCompile -maxdepth 1 -type f -executable ! -name "*.txt" ! -name "*.so" ! -name "*.dylib" | head -n 1)
if [[ -z "$GRADLE_ARTIFACT" || ! -s "$GRADLE_ARTIFACT" ]]; then
    echo "ERROR: 'gradle nativeCompile' artifact not found or is empty" >&2
    exit 1
fi

# 4. Setup our launch configuration
echo "--> Defining 'launch.toml'"
cat > "${GRADLE_LAYER}/launch.toml" << EOL
[[processes]]
type = "web"
default = true
command = ["${GRADLE_ARTIFACT}"]
EOL
