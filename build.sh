#!/bin/bash

# Immer aus dem Verzeichnis des Skripts (Wurzel des Repos) arbeiten.
cd "$(dirname "$0")" || exit 1

CONTAINER="eeg-gruenlicht"
REPOSITORY="oydeu"

# Standard-Tag ist das heutige Datum im Format YYMMDD (z.B. 260814).
# Mit --tag=<wert> ueberschreibbar, mit --latest auf "latest" zurueckschaltbar.
TAG="$(date +%y%m%d)"
EXPLICIT_TAG=""

# read commandline options
BUILD_TEST=true
BUILD_CLEAN=false
DOCKER_UPDATE=false
BUILD_ARM=false
PLATFORM="linux/amd64"
BUILD_X86=true
DOCKERFILE="./docker/Dockerfile"

while [ $# -gt 0 ]; do
    case "$1" in
        --clean*)
            BUILD_CLEAN=true
            ;;
        --dockerhub*)
            DOCKER_UPDATE=true
            ;;
        --arm*)
            BUILD_X86=false
            BUILD_ARM=true
            PLATFORM="linux/arm64"
            DOCKERFILE="${DOCKERFILE}.arm64v8"
            TAG="arm64v8"
            ;;
        --x86*)
            BUILD_X86=true
            PLATFORM="linux/amd64"
            ;;
        --tag=*)
            EXPLICIT_TAG="${1#*=}"
            ;;
        --tag)
            shift
            EXPLICIT_TAG="$1"
            ;;
        --latest*)
            EXPLICIT_TAG="latest"
            ;;
        *)
            printf "unknown option(s)\n"
            printf "usage: ./build.sh [--clean] [--dockerhub] [--arm|--x86] [--tag=YYMMDD|--latest]\n"
            if [ "${BASH_SOURCE[0]}" != "${0}" ]; then
                return 1
            else
                exit 1
            fi
    esac
    shift
done

# Ein explizit gesetzter Tag gewinnt immer -- auch gegenueber --arm.
if [ -n "$EXPLICIT_TAG" ]; then
    TAG="$EXPLICIT_TAG"
fi

# Gebaut wird immer genau der committete Stand (HEAD), nicht das Arbeitsverzeichnis:
# nicht committete Aenderungen und nicht versionierte Dateien kommen nie ins Image.
BUILD_COMMIT="$(git rev-parse --short HEAD)" || exit 1
BUILD_DIR="$(mktemp -d)" || exit 1
trap 'rm -rf "$BUILD_DIR"' EXIT
git archive HEAD | tar -x -C "$BUILD_DIR" || exit 1

if [ -n "$(git status --porcelain)" ]; then
    printf "Hinweis: das Arbeitsverzeichnis hat nicht committete oder nicht versionierte Dateien;\n"
    printf "sie sind im Image NICHT enthalten.\n"
fi

printf "building %s/%s:%s for %s from commit %s\n" "$REPOSITORY" "$CONTAINER" "$TAG" "$PLATFORM" "$BUILD_COMMIT"

if $BUILD_CLEAN; then
    docker build --platform $PLATFORM --no-cache -f "$BUILD_DIR/${DOCKERFILE#./}" -t $REPOSITORY/$CONTAINER:$TAG "$BUILD_DIR" || exit 1
else
    docker build --platform $PLATFORM -f "$BUILD_DIR/${DOCKERFILE#./}" -t $REPOSITORY/$CONTAINER:$TAG "$BUILD_DIR" || exit 1
fi

if $DOCKER_UPDATE; then
    if ! docker push $REPOSITORY/$CONTAINER:$TAG; then
        printf "\nPush von %s/%s:%s fehlgeschlagen; das Image liegt lokal, erneut pushen mit:\n" "$REPOSITORY" "$CONTAINER" "$TAG"
        printf "docker push %s/%s:%s\n" "$REPOSITORY" "$CONTAINER" "$TAG"
        exit 1
    fi
    printf "\npushed %s/%s:%s\n" "$REPOSITORY" "$CONTAINER" "$TAG"
    printf "naechster Schritt: Image im Cluster per 'set image' auf %s umstellen (kein apply, das ueberschreibt Umgebungswerte),\n" "$TAG"
    printf "danach den Tag in kubernetes/eeg-website-deploy.yaml nachziehen und committen\n"
fi
