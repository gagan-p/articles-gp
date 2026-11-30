#!/bin/sh
# Convert one org file to qmd on this machine, using the same steps as the
# "Convert org to qmd" workflow, inside the tools image.
#
# Usage:  sh scripts/convert_local.sh articles_original_org/NAME.org
# Output: $XDG_CACHE_HOME/articles-gp/convert/NAME.qmd
#         (default cache: $HOME/.cache). The repo is not changed.
set -eu

IMAGE=${IMAGE:-ghcr.io/gagan-p/articles-gp-tools:latest}
REPO=$(cd "$(dirname "$0")/.." && pwd)
ORG=${1:?usage: sh scripts/convert_local.sh <file.org>}
base=$(basename "$ORG" .org)
OUT=${XDG_CACHE_HOME:-$HOME/.cache}/articles-gp/convert
WORK=$(mktemp -d)

mkdir -p "$WORK/articles" "$WORK/articles_original_org" "$WORK/scripts" "$OUT"
cp "$REPO/$ORG" "$WORK/articles_original_org/$base.org"
cp "$REPO/scripts/convert_diagrams.awk" "$WORK/scripts/"

# The conversion steps live in a file of their own, so quoting stays simple.
cat > "$WORK/inner.sh" <<'EOF'
#!/bin/sh
set -eu
base="$1"
quarto pandoc "articles_original_org/$base.org" \
  --from org --to markdown+yaml_metadata_block --standalone \
  -o "articles/$base.qmd"
sed -i -E 's/^``` ?(ojs|python|r|julia|mermaid|dot)$/```{\1}/' "articles/$base.qmd"
sed -i -E 's/\[(DONE|TODO)\]\{\.[a-z]+ \.[A-Z]+\} ?//' "articles/$base.qmd"
awk -f scripts/convert_diagrams.awk "articles/$base.qmd" > "articles/$base.tmp"
mv "articles/$base.tmp" "articles/$base.qmd"
EOF

podman run --rm -v "$WORK:/work:Z" -w /work "$IMAGE" sh inner.sh "$base"

cp "$WORK/articles/$base.qmd" "$OUT/$base.qmd"
echo "wrote $OUT/$base.qmd"
