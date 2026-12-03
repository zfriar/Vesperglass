#!/usr/bin/env bash
# Stage the repo's markdown into .docs-src/ for MkDocs (goldfish: never committed).
# The markdown stays where it lives in the repo; this only copies it, keeping paths
# so relative links work the same on GitHub and on the docs site.
set -euo pipefail
cd "$(dirname "$0")/.."
rm -rf .docs-src && mkdir -p .docs-src/assets .docs-src/prototype/cpp-console
touch .docs-src/.gdignore
cp README.md .docs-src/index.md
cp CONTRIBUTING.md HANDOFF.md ART_DIRECTION.md docs/play.md .docs-src/
cp -r specs .docs-src/specs
cp -r docs/adr docs/guides docs/images docs/reference .docs-src/
# The devlog is the site's blog: docs/devlog/README.md's intro is the blog's index,
# and each dated entry is a post (its front matter carries the date).
mkdir -p .docs-src/blog/posts
sed '/^| Date/,$d' docs/devlog/README.md > .docs-src/blog/index.md
cp docs/devlog/20*.md .docs-src/blog/posts/
# The licence, as a page.
{ printf '# License\n\nVesperglass is free and open source under the MIT License.\n\n```text\n'; cat LICENSE; printf '```\n'; } > .docs-src/LICENSE.md
cp prototype/cpp-console/LEARNING.md .docs-src/prototype/cpp-console/
# Copy every repo file the markdown links to (images, SVGs), keeping its path.
grep -ohE '\]\((assets/[^)#]+)\)' .docs-src/*.md .docs-src/blog/posts/*.md | sed -E 's/^\]\(|\)$//g' | sort -u |
  while read -r asset; do mkdir -p ".docs-src/$(dirname "$asset")"; cp "$asset" ".docs-src/$asset"; done
# index.md is the README: its links to README.md must point at index.md.
sed -i 's/(README\.md)/(index.md)/g; s#(docs/devlog/README\.md)#(blog/index.md)#g; s#(docs/#(#g; s#(LICENSE)#(LICENSE.md)#g' .docs-src/index.md
# Specs link to docs/adr and docs/guides as on GitHub; the site has them at the top.
sed -i 's#(\.\./docs/#(../#g' .docs-src/specs/*.md
# Devlog posts link to specs and contact sheets two levels up, on GitHub and on the site.
mkdir -p .docs-src/shots && cp shots/contact_*.jpg .docs-src/shots/
# HANDOFF sits at the root like the README: its docs/ links point one level up on the site.
sed -i 's#(docs/#(#g' .docs-src/HANDOFF.md .docs-src/CONTRIBUTING.md .docs-src/ART_DIRECTION.md
