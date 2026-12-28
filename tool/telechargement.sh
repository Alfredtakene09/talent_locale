#!/usr/bin/env bash
# Met les deux APK de publication/ sur la branche « telechargement » de GitHub,
# où site/telecharger.html les prend. La branche n'a qu'un commit, remplacé à
# chaque version : le dépôt ne grossit pas. L'offre gratuite de Firebase refuse
# les APK.
#   bash tool/telechargement.sh 1.7.0
set -euo pipefail
cd "$(dirname "$0")/.."
new=$(git hash-object -w "publication/talents-locaux-$1.apk")
old=$(git hash-object -w "publication/talents-locaux-$1-anciens-telephones.apk")
tree=$(printf '100644 blob %s\ttalents-locaux-anciens-telephones.apk\n100644 blob %s\ttalents-locaux.apk\n' "$old" "$new" | git mktree)
commit=$(git commit-tree "$tree" -m "Talents Locaux $1")
git push --force origin "$commit:refs/heads/telechargement"
