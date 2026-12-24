#!/usr/bin/env bash
# Puts the zips from build/dist, and downloads.md, on the downloads branch as its one and only commit.
# Each upload replaces the last, so old builds never pile up on GitHub.
# Usage: ./build.sh, then ./publish.sh
set -euo pipefail
cd "$(dirname "$0")"
shopt -s nullglob
zips=(build/dist/*.zip)
[ ${#zips[@]} -gt 0 ] || { echo "No zips in build/dist. Run ./build.sh first."; exit 1; }
git fetch -q origin +refs/heads/downloads:refs/remotes/origin/downloads
was=$(git rev-parse origin/downloads)
tree=$({
	printf '100644 blob %s\tREADME.md\n' "$(git hash-object -w downloads.md)"
	for z in "${zips[@]}"; do
		printf '100644 blob %s\t%s\n' "$(git hash-object -w "$z")" "$(basename "$z")"
	done
} | git mktree)
now=$(git commit-tree "$tree" -m "Playable builds from $(git rev-parse --short HEAD)" ${TRAILER:+-m "$TRAILER"})
git push -q --force-with-lease=downloads:"$was" origin "$now":refs/heads/downloads
echo "Published:"
for z in "${zips[@]}"; do echo "  $(basename "$z")"; done
