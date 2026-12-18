#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../.."
exec dist/ShelfZen.app/Contents/MacOS/ShelfZen --smoke
