#!/usr/bin/env bash
#
# Syntaxprüfung aller versionierten Skripte des Repos.
#
# Prüft über `git ls-files`:
#   *.sh und templates/husky-*  bash -n
#   *.js                        node --check
#   *.py                        Syntaxbaum mit ast.parse (schreibt keine Dateien)
#   .github/workflows/*.yml     YAML-Parsen (ruby -ryaml)
#
# Jeder Fehler nennt die Datei und führt am Ende zu Exit 1. Findet die Prüfung
# keine einzige Datei, scheitert sie ebenfalls. Lokal und in der CI gleich
# aufrufbar: scripts/check-syntax.sh

set -u

cd "$(git rev-parse --show-toplevel)" || exit 1

geprueft=0
fehler=0

pruefe() {
  local art="$1" datei="$2"
  shift 2
  geprueft=$((geprueft + 1))
  if ! ausgabe=$("$@" 2>&1); then
    fehler=$((fehler + 1))
    echo "FEHLER ($art): $datei" >&2
    echo "$ausgabe" | sed 's/^/    /' >&2
  fi
}

while IFS= read -r datei; do
  [ -f "$datei" ] || continue
  case "$datei" in
    *.sh | templates/husky-*) pruefe bash "$datei" bash -n "$datei" ;;
    *.js) pruefe node "$datei" node --check "$datei" ;;
    *.py) pruefe python "$datei" python3 -c 'import ast, sys; ast.parse(open(sys.argv[1]).read())' "$datei" ;;
    .github/workflows/*.yml | .github/workflows/*.yaml)
      pruefe yaml "$datei" ruby -ryaml -e 'YAML.load_file(ARGV[0])' "$datei"
      ;;
  esac
done < <(git ls-files)

echo "geprüft: $geprueft Dateien, Fehler: $fehler"

if [ "$geprueft" -eq 0 ]; then
  echo "FEHLER: keine Datei gefunden, die Prüfung hat nichts geprüft" >&2
  exit 1
fi
[ "$fehler" -eq 0 ]
