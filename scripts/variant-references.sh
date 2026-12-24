#!/bin/bash
# Compares the texts and settings each variant of the app shows with the reference files in
# Tests/VariantReferences/, so that no text or setting changes without being seen in a pull request.
#
#   scripts/variant-references.sh check    prints what differs and fails (CI)
#   scripts/variant-references.sh update   rewrites the reference files
#
# Variants: edition (full, lite) x kind of Mac (portable, desktop), one file each. Both apps must be
# built first, for this Mac or universal: scripts/build-app.sh and scripts/build-appstore.sh.
# Nothing shows on screen, and the installed app, its preferences and its service are not touched:
# the runs use the development flags, on a copy of each app with a bundle identifier of its own.

set -euo pipefail
source "$(dirname "$0")/lib.sh"

REFERENCES="$ROOT/Tests/VariantReferences"
VARIANTS="full-portable full-desktop lite-portable lite-desktop"
COPY_ID=io.github.chanoj.sleepsteward.references

# sections <variant>: "<file name>|<title>|<flags>", one per line. The tabs whose texts do not depend
# on the lid action or the power source are captured in the default state only.
sections() {
    local tabs="general sessions rules safety diagnostics app about" changing="general rules safety"
    local mac="" state tab
    case $1 in
        *-desktop)
            tabs="general sessions diagnostics app about"
            changing="general"
            mac=" --desktop"
            ;;
    esac
    for state in "" --lid-macos --on-battery; do
        for tab in $tabs; do
            echo "$tab$state|settings, $tab${state:+, $state}|--tab $tab$mac${state:+ $state}"
        done
        echo "menu$state|menu${state:+, $state}|$mac${state:+ $state}"
        tabs=$changing
    done
}

# normalize: leaves out the app's version, and the special spaces that some macOS versions put in
# times.
normalize() {
    sed -E -e $'s/\xe2\x80\xaf|\xc2\xa0/ /g' -e 's/Version [0-9]+(\.[0-9]+)+ \([0-9]+\)/Version <version>/' \
        -e 's/ +$//'
}

# capture <variant> <name> <flags>: one run of the app, to $WORK/<variant>/<name>. Fails when the app
# does not quit by itself or when the reading was cut short.
capture() {
    local variant=$1 name=$2 flags=$3 out="$WORK/$1/$2" output pid tries=0
    case $name in
        menu*) output="--dump-menu $out.raw" ;;
        *) output="--snapshot $out.png" ;;
    esac
    # shellcheck disable=SC2086 # the flags are separate words
    DYLD_INSERT_LIBRARIES="$WORK/accessibility-text.dylib" \
        "$WORK/${variant%-*}/Contents/MacOS/$APP_NAME" $flags --appearance light \
        $output -AppleLanguages "(en)" -AppleLocale en_US "${PREVIEW_PREFERENCES[@]}" \
        >"$out.texts" 2>"$out.log" &
    pid=$!
    while kill -0 "$pid" 2>/dev/null; do
        tries=$((tries + 1))
        if [ "$tries" -gt 300 ]; then
            kill -9 "$pid"
            echo "the app did not quit within a minute" >>"$out.log"
            break
        fi
        sleep 0.2
    done
    wait "$pid" || return 1
    [ "$(tail -n 1 "$out.texts")" = "(end)" ] || return 1
    case $name in
        menu*) [ -s "$out.raw" ] || return 1 ;;
        *) sed '$d' "$out.texts" >"$out.raw" ;;
    esac
    normalize <"$out.raw" >"$out"
}

# reason <variant> <name>: what the app said, without a line macOS prints for every copy.
reason() { grep -v sandbox_extension_issue "$WORK/$1/$2.log" | tail -n 3 || true; }

# Called back by xargs below, to run several captures at once.
if [ "${1:-}" = capture ]; then
    # Once more when the app gave no complete text (a launch hung on a GitHub runner, 2026-12-24).
    # Never for a text that differs.
    capture "$2" "$3" "$4" && exit 0
    log "$2, $3: no complete text, trying again: $(reason "$2" "$3")"
    capture "$2" "$3" "$4" && exit 0
    die "$2, $3: the app gave no complete text: $(reason "$2" "$3")"
fi

MODE=${1:-}
case $MODE in
    check | update) [ $# -eq 1 ] || die "unexpected argument $2" ;;
    *) die "usage: scripts/variant-references.sh check|update" ;;
esac

WORK=$(mktemp -d)
export WORK
cleanup() {
    local edition
    for edition in full lite; do
        # Also the empty file macOS leaves.
        defaults delete "$COPY_ID.$edition" >/dev/null 2>&1 || true
        rm -f "$HOME/Library/Preferences/$COPY_ID.$edition.plist"
    done
    rm -rf "$WORK"
}
trap cleanup EXIT

# prepare <edition> <app>: the copy that runs. Signed again without the sandbox and the hardened
# runtime, which would refuse the library and the output files. A plain folder, not an .app: macOS
# registers every .app that runs, and each registration makes it index all Shortcuts again
# (siriactionsd at 95 % CPU for minutes, MacBook, macOS 27, 2026-12-24).
prepare() {
    local app=$2 binary="$2/Contents/MacOS/$APP_NAME" copy="$WORK/$1" newer
    [ -x "$binary" ] || die "$app not found (run scripts/build-app.sh and scripts/build-appstore.sh first)"
    newer=$(find "$ROOT/Sources" "$ROOT/Resources" -type f -newer "$binary" ! -name .DS_Store | head -1)
    [ -z "$newer" ] || die "$app is older than ${newer#"$ROOT"/}: build it again"
    ditto "$app" "$copy"
    plutil -replace CFBundleIdentifier -string "$COPY_ID.$1" "$copy/Contents/Info.plist"
    codesign --force --sign - "$copy" 2>/dev/null
}
prepare full "$DIST/$APP_NAME.app"
prepare lite "$DIST/appstore/$STORE_NAME.app"
clang -dynamiclib -fobjc-arc -framework AppKit -o "$WORK/accessibility-text.dylib" \
    "$ROOT/scripts/accessibility-text.m"

log "Reading the texts of $VARIANTS"
for variant in $VARIANTS; do
    mkdir "$WORK/$variant"
    sections "$variant" | while IFS='|' read -r name _ flags; do
        # Never empty: xargs would drop the argument.
        printf '%s\0' capture "$variant" "$name" "--preview-settings $flags"
    done
done | xargs -0 -n 4 -P "$(sysctl -n hw.ncpu)" "$0" || die "some texts could not be read"

changed=""
mkdir -p "$REFERENCES"
for variant in $VARIANTS; do
    reference="$REFERENCES/$variant.txt"
    sections "$variant" | while IFS='|' read -r name title _; do
        printf '=== %s\n' "$title"
        cat "$WORK/$variant/$name"
        echo
    done >"$WORK/$variant.txt"
    if [ "$MODE" = update ]; then
        cp "$WORK/$variant.txt" "$reference"
    else
        [ -f "$reference" ] || die "$reference is missing (run scripts/variant-references.sh update)"
        # The function line of each hunk names its tab or menu.
        diff -U 1 -F '^===' --label "reference/$variant" --label "app/$variant" \
            "$reference" "$WORK/$variant.txt" || changed="$changed $variant"
    fi
done
if [ "$MODE" = update ]; then
    log "Wrote $REFERENCES: read the changes with git diff before committing them"
elif [ -n "$changed" ]; then
    die "the app does not show what the reference files say:$changed. If the change is wanted, run scripts/variant-references.sh update and commit the files with it (docs/testing.md)."
else
    log "Every variant shows what the reference files say"
fi
