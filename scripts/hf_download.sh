#!/usr/bin/env bash
# hf_download.sh - Download a Hugging Face model into a structured local directory.
#
# Usage:
#   hf_download.sh -r <model_ref> [-d <destination>] [-f <file_pattern> ...]
#
# Examples:
#   hf_download.sh -r black-forest-labs/FLUX.2-klein-base-9B
#   hf_download.sh -r black-forest-labs/FLUX.2-klein-base-9B -f config.json
#   hf_download.sh -r black-forest-labs/FLUX.2-klein-base-9B -f "*.json" -f "*.safetensors"

set -euo pipefail

# Constants
VENV_DIR="$HOME/work/ai/.venv"
HF_BASE_URL="https://huggingface.co"

# Colours
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
RESET='\033[0m'

# Helpers
info()    { echo -e "${CYAN}[info]${RESET}  $*"; }
success() { echo -e "${GREEN}[ok]${RESET}    $*"; }
warn()    { echo -e "${YELLOW}[warn]${RESET}  $*"; }
die()     { echo -e "${RED}[error]${RESET} $*" >&2; exit 1; }

usage() {
  cat <<EOF
Usage: $(basename "$0") -r <model_ref> [-d <destination>] [-f <file_pattern> ...]

  -r  Model reference. Accepted formats:
        provider/model-name
        https://huggingface.co/provider/model-name

  -d  Destination directory (default: ~/work/ai/<provider>/<model-name>/)

  -f  File to download or glob pattern. Can be specified multiple times.
      Examples:
        -f config.json
        -f "*.json"
        -f "*.safetensors" -f "*.model"

      If omitted, the entire repository is downloaded.

  -h  Show this help message

Environment:
  HF_DOWNLOAD_TOKEN  Hugging Face access token (must be set before running)

EOF
  exit 0
}

# Argument parsing
MODEL_REF=""
DEST_DIR=""
FILES=()

while getopts ":r:d:f:h" opt; do
  case "$opt" in
    r) MODEL_REF="$OPTARG" ;;
    d) DEST_DIR="$OPTARG" ;;
    f) FILES+=("$OPTARG") ;;
    h) usage ;;
    :) die "Option -${OPTARG} requires an argument." ;;
    \?) die "Unknown option: -${OPTARG}. Use -h for help." ;;
  esac
done

[[ -z "$MODEL_REF" ]] && die "Model reference is required. Use -r <model_ref>."

# Resolve model ID from URL or slug
MODEL_REF="${MODEL_REF%/}"

if [[ "$MODEL_REF" == "${HF_BASE_URL}"* ]]; then
  MODEL_ID="${MODEL_REF#${HF_BASE_URL}/}"
else
  MODEL_ID="$MODEL_REF"
fi

# Validate provider/model-name format
if [[ "$MODEL_ID" != */* ]]; then
  die "Could not parse a valid 'provider/model-name' from: '$MODEL_REF'"
fi

MODEL_PROVIDER="${MODEL_ID%%/*}"
MODEL_NAME="${MODEL_ID#*/}"

info "Model provider : $MODEL_PROVIDER"
info "Model name     : $MODEL_NAME"

# Resolve destination
if [[ -z "$DEST_DIR" ]]; then
  DEST_DIR="$HOME/work/ai/llm/${MODEL_PROVIDER}/${MODEL_NAME}"
fi

# Expand ~ in destination
DEST_DIR="${DEST_DIR/#\~/$HOME}"

info "Destination    : $DEST_DIR"

# Check HF token
if [[ -z "${HF_DOWNLOAD_TOKEN:-}" ]]; then
  die "HF_DOWNLOAD_TOKEN is not set. Export it before running this script:
  export HF_DOWNLOAD_TOKEN=hf_..."
fi

# Activate virtual environment
if [[ ! -f "$VENV_DIR/bin/activate" ]]; then
  die "Virtual environment not found at: $VENV_DIR
Create it with: python3 -m venv $VENV_DIR"
fi

info "Activating venv: $VENV_DIR"
# shellcheck source=/dev/null
source "$VENV_DIR/bin/activate"

# Verify hf is available
if ! command -v hf &>/dev/null; then
  die "'hf' not found in the venv.
Install it with: pip install -U huggingface_hub"
fi

HF_CLI_VERSION=$(hf version 2>/dev/null || echo "unknown")
info "hf version     : $HF_CLI_VERSION"

# Create destination directory
mkdir -p "$DEST_DIR"

# Display selected files
if [[ ${#FILES[@]} -gt 0 ]]; then
  info "Selected files:"
  for file in "${FILES[@]}"; do
    echo "  - $file"
  done
else
  info "No file filters specified. Downloading entire repository."
fi

# Download
echo ""
info "Starting download of '${MODEL_ID}' -> '${DEST_DIR}'"
echo ""

HF_ARGS=(
  "$MODEL_ID"
  --token "$HF_DOWNLOAD_TOKEN"
  --local-dir "$DEST_DIR"
)

# Add file filters if specified
if [[ ${#FILES[@]} -gt 0 ]]; then
  HF_ARGS+=(--include "${FILES[@]}")
fi

hf download "${HF_ARGS[@]}"

echo ""
success "Download complete: $DEST_DIR"
