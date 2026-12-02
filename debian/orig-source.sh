#!/bin/sh
# Fetch an upstream release tarball, record its checksum, and refresh the
# vendored dependency.
#
# Upstream publishes neither a sums file nor a signature beside its tags, so
# there is nothing to verify a download AGAINST on first fetch. This script
# therefore records what it got rather than checking it, and
# debian/upstream/checksums is a record of what was packaged - not an upstream
# attestation. Say so rather than imply a verification upstream does not make
# possible.
#
# "go mod vendor" is part of this on purpose: the build runs with
# GOFLAGS=-mod=vendor and fetches nothing, so the vendored tree has to be
# refreshed here, at the same time and from the same tag, or the commit would
# no longer be the complete input to the build.
set -eu
version="${1:?usage: debian/orig-source.sh VERSION}"
target="filter-rspamd-${version}.tar.gz"
url="https://codeload.github.com/poolpOrg/filter-rspamd/tar.gz/refs/tags/v${version}"
curl -fsSL -o "$target" "$url"
sha256sum "$target" | tee "debian/upstream/checksums"
tmp="$(mktemp -d)"
tar -xzf "$target" -C "$tmp"
# Replace the upstream files in place, leaving debian/ and .forgejo/ alone.
for f in "$tmp/filter-rspamd-${version}"/*; do
    case "${f##*/}" in
        debian|.forgejo) continue ;;
    esac
    cp -a "$f" .
done
rm -rf "$tmp" "$target"
go mod vendor
echo "Now: review the diff, bump debian/changelog, and commit."
