#!/bin/zsh
# Builds build/EasyNewFile.app (arm64, macOS 15+): ./build.sh [--install | --release [--require-notarization]]
set -euo pipefail
cd "${0:A:h}"
die() { print -u2 "build.sh: $*"; exit 1; }
MODE=dev INSTALL=0 REQUIRE_NOTARIZATION=0
for arg in "$@"; do case $arg in --install) INSTALL=1 ;; --release) MODE=release ;; --require-notarization) REQUIRE_NOTARIZATION=1 ;; *) die "unknown option $arg" ;; esac; done
[[ $MODE == release && $INSTALL == 1 ]] && die "--install is for development builds"
[[ $MODE == dev && $REQUIRE_NOTARIZATION == 1 ]] && die "--require-notarization needs --release"
[[ $MODE == release && -L build ]] && die "build is a symlink; a release writes (and first clears) build/release in this checkout only"
[[ $MODE == release ]] && rm -rf build/release
[[ -n ${SPARKLE_PRIVATE_KEY+set} ]] && typeset +x SPARKLE_PRIVATE_KEY
[[ -n ${NOTARY_KEY_P8+set} ]] && typeset +x NOTARY_KEY_P8
[[ $REQUIRE_NOTARIZATION == 1 && -z ${SPARKLE_PRIVATE_KEY:-} ]] && die "--require-notarization (the release workflow) needs SPARKLE_PRIVATE_KEY for appcast.xml"
[[ $REQUIRE_NOTARIZATION == 1 && -z ${NOTARY_PROFILE:-} && ( -z ${NOTARY_KEY:-}${NOTARY_KEY_P8:-} || -z ${NOTARY_KEY_ID:-} || -z ${NOTARY_ISSUER:-} ) ]] && die "notarization required, but neither NOTARY_PROFILE nor NOTARY_KEY (or NOTARY_KEY_P8)/NOTARY_KEY_ID/NOTARY_ISSUER is set"

VERSION=$(<VERSION); [[ -n ${VERSION_OVERRIDE:-} ]] && VERSION=$VERSION_OVERRIDE
[[ $MODE == release && -n ${VERSION_OVERRIDE:-} ]] && die "VERSION_OVERRIDE is for local tests, not --release"
[[ $VERSION =~ '^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$' ]] || die "VERSION must be MAJOR.MINOR.PATCH, got '$VERSION'"
[[ $MODE == release && $(git rev-parse --is-shallow-repository 2>/dev/null) == true ]] && die "this is a shallow clone; a release's build number is the full commit count (git fetch --unshallow)"
if [[ -n ${BUILD_NUMBER:-} ]]; then
    BUILD=$BUILD_NUMBER
    if [[ $MODE == release ]] && COUNT=$(git rev-list --count HEAD 2>/dev/null); then [[ $BUILD == "$COUNT" ]] || die "BUILD_NUMBER $BUILD is not the commit count $COUNT; a release's build number is the commit count"; fi
else BUILD=$(git rev-list --count HEAD 2>/dev/null) || die "no git history for the build number; set BUILD_NUMBER"; fi
[[ $BUILD =~ '^[0-9]+$' ]] || die "build number must be a whole number, got '$BUILD'"

SHIPPED=(Package.swift Package.resolved Sources Resources Support VERSION LICENSE THIRD_PARTY_NOTICES.md)
if [[ $MODE == release ]] && git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    [[ -z $(git status --porcelain --untracked-files=all) && -z $(git status --porcelain --untracked-files=all --ignored -- $SHIPPED) ]] || die "release builds need a clean checkout; commit or remove what git status --ignored lists"
    [[ -z $(git ls-files -v | grep '^[a-zS] ' || true) ]] || die "release builds need a clean checkout; clear the assume-unchanged or skip-worktree flags git ls-files -v shows"
fi

tool() { if [[ -n ${(P)1:-} ]]; then reply=("${(P)1}"); else reply=("${@:2}"); fi }
tool CODESIGN codesign; CODESIGN_CMD=("${reply[@]}"); tool NOTARYTOOL xcrun notarytool; NOTARYTOOL_CMD=("${reply[@]}")
tool STAPLER xcrun stapler; STAPLER_CMD=("${reply[@]}"); tool SPCTL spctl; SPCTL_CMD=("${reply[@]}")
tool EMBED_SPARKLE .build/checkouts/EasyKit/Scripts/embed-sparkle.sh; EMBED_SPARKLE_CMD=("${reply[@]}")
SPARKLE_BIN=${SPARKLE_BIN:-.build/artifacts/sparkle/Sparkle/bin}

identities() { print -r -- "${CODESIGN_IDENTITIES-$(security find-identity -v -p codesigning)}"; }
dev_identity() {
    # The shared app group is prefixed with team J82ZL7RLSF, so only that team's identity makes the extension work.
    local all=$(identities) line; line=$(print -r -- "$all" | grep '"Developer ID Application: .*(J82ZL7RLSF)"' | head -1 || true)
    [[ -n $line ]] || line=$(print -r -- "$all" | grep '"Apple Development: ' | head -1 || true); [[ -n $line ]] || return 0
    print -r -- "$(print -r -- "$line" | awk '{print $2}') $(print -r -- "$line" | sed 's/.*"\(.*\)".*/\1/')"
}
release_identity() {
    local -a ids; ids=("${(@f)$(identities | sed -n 's/.*"\(Developer ID Application: [^"]*\)".*/\1/p')}"); ids=(${ids:#})
    if [[ -n ${DEVELOPER_ID:-} ]]; then (( ${ids[(Ie)$DEVELOPER_ID]} )) || die "DEVELOPER_ID '$DEVELOPER_ID' is not a valid signing identity here"; print -r -- "$DEVELOPER_ID"
    elif (( ${#ids} == 1 )); then print -r -- "${ids[1]}"
    elif (( ${#ids} == 0 )); then die "no Developer ID Application identity found"
    else die "several Developer ID Application identities; set DEVELOPER_ID to one of: ${(j:, :)ids}"; fi
}

DEFAULT_FEED=https://github.com/S4kr0s/EasyNewFile/releases/latest/download/appcast.xml
PUBLIC_KEY=${SPARKLE_PUBLIC_KEY:-} FEED=${SPARKLE_FEED_URL:-}
if [[ $MODE == release ]]; then
    IDENTITY=$(release_identity); IDENTITY_NAME=$IDENTITY
    if [[ -z $PUBLIC_KEY && ( -f sparkle_public_key || -L sparkle_public_key ) ]]; then
        [[ -L sparkle_public_key ]] && die "sparkle_public_key is a symlink; commit the key itself or set SPARKLE_PUBLIC_KEY"
        git ls-files --error-unmatch sparkle_public_key >/dev/null 2>&1 && git diff --quiet HEAD -- sparkle_public_key 2>/dev/null || die "sparkle_public_key must be committed as it is; commit it or set SPARKLE_PUBLIC_KEY"
        PUBLIC_KEY=$(tr -d ' \n' < sparkle_public_key)
    fi
    [[ -n $PUBLIC_KEY ]] || die "release builds need the Sparkle public key: set SPARKLE_PUBLIC_KEY or commit sparkle_public_key"
    FEED=${FEED:-$DEFAULT_FEED}
    [[ $FEED =~ '^https://[A-Za-z0-9][A-Za-z0-9.-]*(:[0-9]+)?(/|$)' ]] || die "release builds need an https feed, got '$FEED'"
    [[ ${ALLOW_LOCAL_FEED:-0} == 0 ]] || die "ALLOW_LOCAL_FEED is for local tests, not --release"
else
    IDENTITY_LINE=$(dev_identity); IDENTITY=${IDENTITY_LINE%% *}; IDENTITY_NAME=${IDENTITY_LINE#* }
    if [[ -n $FEED || -n $PUBLIC_KEY ]]; then
        [[ -n $FEED && -n $PUBLIC_KEY ]] || die "a local update test needs both SPARKLE_FEED_URL and SPARKLE_PUBLIC_KEY"
        [[ $FEED == https://* || ( ${ALLOW_LOCAL_FEED:-0} == 1 && $FEED =~ '^http://(127\.0\.0\.1|localhost)(:[0-9]+)?/' ) ]] || die "the feed must be https, or http on 127.0.0.1/localhost with ALLOW_LOCAL_FEED=1, got '$FEED'"
    fi
fi
[[ -z $PUBLIC_KEY || $PUBLIC_KEY =~ '^[A-Za-z0-9+/]{43}=$' ]] || die "the Sparkle public key must be 44 characters of base64 (32 bytes), got '$PUBLIC_KEY'"

APP=build/EasyNewFile.app; rm -rf "$APP"; mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
if [[ $MODE == dev && -n ${EASYNEWFILE_PREBUILT_BINARY:-} ]]; then cp "$EASYNEWFILE_PREBUILT_BINARY" "$APP/Contents/MacOS/EasyNewFile"
else
    SWIFT_FLAGS=(-c release --arch arm64)
    [[ $MODE == release && -n ${SWIFTPM_BUILD_DIR:-} ]] && die "unset SWIFTPM_BUILD_DIR: a release builds in .build"
    [[ $MODE == release ]] && SWIFT_FLAGS+=(--force-resolved-versions)
    swift build $SWIFT_FLAGS --product EasyNewFile; swift build $SWIFT_FLAGS --product EasyNewFileFinder
    BIN_DIR=$(swift build $SWIFT_FLAGS --show-bin-path)
    if [[ $MODE == release ]] && git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
        git diff --quiet -- Package.resolved || die "swift build changed Package.resolved; a release must use the committed one"
        PINNED=$(sed -n 's/.*"revision"[[:space:]]*:[[:space:]]*"\([0-9a-f]*\)".*/\1/p' Package.resolved 2>/dev/null || true)
        for dep in .build/checkouts/*(N); do
            [[ -d $dep && ! -L $dep ]] || die "$dep is not a plain folder; remove .build and build again"
            rev=$(git -C "$dep" rev-parse HEAD 2>/dev/null) || die "$dep is not a git checkout; remove .build and build again"
            print -r -- "$PINNED" | grep -qx "$rev" || die "$dep is at $rev, not a revision Package.resolved pins"
            [[ -z $(git -C "$dep" status --porcelain --untracked-files=all --ignored) ]] || die "$dep has local changes; a release must build the pinned dependencies as they are"
            [[ -z $(git -C "$dep" ls-files -v | grep '^[a-zS] ' || true) ]] || die "$dep has local changes hidden by assume-unchanged or skip-worktree; remove .build and build again"
        done
    fi
    cp "$BIN_DIR/EasyNewFile" "$APP/Contents/MacOS/EasyNewFile"
fi
APPEX=$APP/Contents/PlugIns/EasyNewFileFinder.appex; mkdir -p "$APPEX/Contents/MacOS"
if [[ $MODE == dev && -n ${EASYNEWFILE_PREBUILT_EXTENSION:-} ]]; then cp "$EASYNEWFILE_PREBUILT_EXTENSION" "$APPEX/Contents/MacOS/EasyNewFileFinder"
else cp "$BIN_DIR/EasyNewFileFinder" "$APPEX/Contents/MacOS/EasyNewFileFinder"; fi
[[ -z ${BIN_DIR:-} && -n ${EASYNEWFILE_PREBUILT_BINARY:-} ]] && BIN_DIR=${EASYNEWFILE_PREBUILT_BINARY:h}
SPARKLE_FRAMEWORK=${SPARKLE_FRAMEWORK:-${BIN_DIR:-}/Sparkle.framework}

if [[ $MODE == release && -n ${SPARKLE_PRIVATE_KEY:-} ]]; then
    PROBE_DIR=$(mktemp -d); print -r -- "EasyNewFile signing key check" > "$PROBE_DIR/probe"
    PROBE_SIG=$(print -r -- "$SPARKLE_PRIVATE_KEY" | "$SPARKLE_BIN/sign_update" --ed-key-file - -p "$PROBE_DIR/probe" 2>/dev/null) || { rm -rf "$PROBE_DIR" "$APP"; die "SPARKLE_PRIVATE_KEY is not a Sparkle EdDSA private key"; }
    swift scripts/verify-ed25519.swift "$PUBLIC_KEY" "$PROBE_DIR/probe" "$PROBE_SIG" 2>/dev/null || { rm -rf "$PROBE_DIR" "$APP"; die "SPARKLE_PRIVATE_KEY does not belong to the public key '$PUBLIC_KEY'; installed copies would reject the update"; }
    rm -rf "$PROBE_DIR"
fi

cp -R Resources/*.lproj Resources/AppIcon.icns Resources/Templates LICENSE "$APP/Contents/Resources/"
cp THIRD_PARTY_NOTICES.md "$APP/Contents/Resources/en.lproj/"
cp Support/Extension-Info.plist "$APPEX/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $VERSION" -c "Set :CFBundleVersion $BUILD" "$APPEX/Contents/Info.plist"
PLIST=$APP/Contents/Info.plist; cp Support/App-Info.plist "$PLIST"
/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $VERSION" -c "Set :CFBundleVersion $BUILD" "$PLIST"
COMMIT=$(git rev-parse HEAD 2>/dev/null || true)
[[ -n $COMMIT ]] && /usr/libexec/PlistBuddy -c "Add :EasyNewFileSourceCommit string $COMMIT" "$PLIST"
[[ -n $FEED ]] && /usr/libexec/PlistBuddy -c "Add :SUFeedURL string $FEED" -c "Add :SUPublicEDKey string $PUBLIC_KEY" "$PLIST"
[[ ${ALLOW_LOCAL_FEED:-0} == 1 ]] && /usr/libexec/PlistBuddy -c "Add :NSAppTransportSecurity dict" -c "Add :NSAppTransportSecurity:NSAllowsLocalNetworking bool true" "$PLIST"

if [[ $MODE == release ]]; then
    "${EMBED_SPARKLE_CMD[@]}" "$APP" --sign "$IDENTITY" --timestamp --framework "$SPARKLE_FRAMEWORK"
    "${CODESIGN_CMD[@]}" --force --options runtime --timestamp --entitlements Support/Extension.entitlements --sign "$IDENTITY" "$APPEX"
    "${CODESIGN_CMD[@]}" --force --options runtime --timestamp --entitlements Support/App.entitlements --sign "$IDENTITY" "$APP"
    "${CODESIGN_CMD[@]}" --verify --deep --strict --verbose=2 "$APP"
else
    "${EMBED_SPARKLE_CMD[@]}" "$APP" --sign "${IDENTITY:--}" --framework "$SPARKLE_FRAMEWORK"
    runtime=(); [[ -n ${IDENTITY:-} ]] && runtime=(--options runtime)
    [[ -n ${IDENTITY:-} ]] || print -u2 "build.sh: WARNING: no signing identity; the Finder extension cannot share settings with an ad-hoc signed app"
    "${CODESIGN_CMD[@]}" --force "${runtime[@]}" --entitlements Support/Extension.entitlements --sign "${IDENTITY:--}" "$APPEX"
    "${CODESIGN_CMD[@]}" --force "${runtime[@]}" --entitlements Support/App.entitlements --sign "${IDENTITY:--}" "$APP"
fi
echo "Built $APP $VERSION ($BUILD), signed with: ${${IDENTITY:+$IDENTITY_NAME}:-ad-hoc}"

if [[ $MODE == release ]]; then
    OUT=build/release; mkdir -p "$OUT"; ZIP=$OUT/EasyNewFile-$VERSION.zip; notary_auth=()
    if [[ -n ${NOTARY_PROFILE:-} ]]; then notary_auth=(--keychain-profile "$NOTARY_PROFILE")
    elif [[ -n ${NOTARY_KEY:-} && -n ${NOTARY_KEY_ID:-} && -n ${NOTARY_ISSUER:-} ]]; then notary_auth=(--key "$NOTARY_KEY" --key-id "$NOTARY_KEY_ID" --issuer "$NOTARY_ISSUER")
    elif [[ -n ${NOTARY_KEY_P8:-} && -n ${NOTARY_KEY_ID:-} && -n ${NOTARY_ISSUER:-} ]]; then
        KEYDIR=$(mktemp -d); trap 'rm -rf "$KEYDIR"' EXIT; (umask 077; print -r -- "$NOTARY_KEY_P8" > "$KEYDIR/AuthKey.p8")
        notary_auth=(--key "$KEYDIR/AuthKey.p8" --key-id "$NOTARY_KEY_ID" --issuer "$NOTARY_ISSUER")
    fi
    if (( ! ${#notary_auth} )); then
        print -u2 "build.sh: WARNING: not notarized (no notary credentials), so no zip and no appcast. Gatekeeper would reject this build:"
        "${SPCTL_CMD[@]}" --assess --type execute --verbose=2 "$APP" || true
        echo "Release $VERSION ($BUILD): signed $APP only (notarized: no, appcast: no)"; exit 0
    fi
    SUBMISSION=$OUT/notary-submission.zip RESULT=$OUT/notary-result.json
    ditto -c -k --sequesterRsrc --keepParent "$APP" "$SUBMISSION"
    "${NOTARYTOOL_CMD[@]}" submit "$SUBMISSION" "${notary_auth[@]}" --wait --timeout 30m --output-format json > "$RESULT" || die "notarytool submit failed: $(cat "$RESULT" 2>/dev/null)"
    STATUS=$(plutil -extract status raw -o - "$RESULT" 2>/dev/null || true)
    if [[ $STATUS != Accepted ]]; then ID=$(plutil -extract id raw -o - "$RESULT" 2>/dev/null || true); [[ -n $ID ]] && "${NOTARYTOOL_CMD[@]}" log "$ID" "${notary_auth[@]}" >&2 || true; die "notarization status '${STATUS:-unknown}', expected Accepted"; fi
    rm -f "$SUBMISSION"; [[ -n ${KEYDIR:-} ]] && rm -rf "$KEYDIR"
    "${STAPLER_CMD[@]}" staple "$APP" || die "stapling failed"; "${STAPLER_CMD[@]}" validate "$APP" || die "stapled ticket does not validate"
    "${SPCTL_CMD[@]}" --assess --type execute --verbose=2 "$APP" || die "Gatekeeper rejects the notarized app"
    ditto -c -k --sequesterRsrc --keepParent "$APP" "$ZIP"; APPCAST=$OUT/appcast.xml
    if [[ -n ${SPARKLE_PRIVATE_KEY:-} ]]; then
        FEED_DIR=$(mktemp -d); trap 'rm -rf "$FEED_DIR" "${KEYDIR:-}"' EXIT; cp "$ZIP" "$FEED_DIR/"
        print -r -- "$SPARKLE_PRIVATE_KEY" | "$SPARKLE_BIN/generate_appcast" --ed-key-file - --download-url-prefix "https://github.com/S4kr0s/EasyNewFile/releases/download/v$VERSION/" --maximum-deltas 0 -o "$FEED_DIR/appcast.xml" "$FEED_DIR" || die "generate_appcast failed"
        scripts/check-appcast.sh "$FEED_DIR/appcast.xml" "$VERSION" "$FEED_DIR/${ZIP:t}" "$PUBLIC_KEY" || die "generate_appcast wrote an unusable appcast"
        mv "$FEED_DIR/appcast.xml" "$APPCAST"
    else print -u2 "build.sh: WARNING: SPARKLE_PRIVATE_KEY is not set, so there is no appcast.xml"; fi
    echo "Release $VERSION ($BUILD): $ZIP (notarized: yes, appcast: $([[ -f $APPCAST ]] && echo yes || echo no))"; exit 0
fi

if (( INSTALL )); then
    DEST=${INSTALL_DIR:-/Applications} TARGET=$DEST/EasyNewFile.app
    STAGE=$(mktemp -d "$DEST/.EasyNewFile.app.installing.XXXXXX") || die "couldn't make a folder in $DEST; the installed app is unchanged"
    STAGED=$STAGE/EasyNewFile.app
    ditto "$APP" "$STAGED" || { rm -rf "$STAGE"; die "couldn't copy the app into $DEST; the installed app is unchanged"; }
    ${=PKILL:-pkill} -x EasyNewFile || true; ${=PKILL:-pkill} -x EasyNewFileFinder || true
    OLD=$(mktemp -d "$DEST/.EasyNewFile.app.old.XXXXXX") || { rm -rf "$STAGE"; die "couldn't make a folder in $DEST; the installed app is unchanged"; }
    OLD_INODE=
    restore() {
        [[ -e $TARGET || -L $TARGET ]] || [[ ! -e $OLD/EasyNewFile.app && ! -L $OLD/EasyNewFile.app ]] || {
            mv "$OLD/EasyNewFile.app" "$TARGET"
            [[ $(stat -f %i "$TARGET" 2>/dev/null) != "$OLD_INODE" && $(stat -f %i "$TARGET/EasyNewFile.app" 2>/dev/null) == "$OLD_INODE" ]] && mv "$TARGET/EasyNewFile.app" "$OLD/"
        }
    }
    trap 'restore; exit 130' INT TERM HUP
    if [[ -e $TARGET || -L $TARGET ]]; then mv "$TARGET" "$OLD/" || { rm -rf "$STAGE"; die "couldn't move the installed app aside; it is unchanged"; }; OLD_INODE=$(stat -f %i "$OLD/EasyNewFile.app"); fi
    INODE=$(stat -f %i "$STAGED")
    if [[ -e $TARGET || -L $TARGET ]] || ! mv "$STAGED" "$TARGET"; then restore; rm -rf "$STAGE"; die "couldn't move the new app into place (another install got there first?); the old app is in $OLD if it isn't back"; fi
    if [[ $(stat -f %i "$TARGET" 2>/dev/null) != "$INODE" ]]; then
        [[ $(stat -f %i "$TARGET/EasyNewFile.app" 2>/dev/null) == "$INODE" ]] && mv "$TARGET/EasyNewFile.app" "$STAGE/" 2>/dev/null
        rm -rf "$STAGE"; die "another install put its app in $TARGET first; the old app is in $OLD"
    fi
    rmdir "$STAGE" 2>/dev/null; trap - INT TERM HUP
    rm -rf "$OLD" 2>/dev/null || echo "warning: couldn't delete the old app at $OLD" >&2
    # Only the installed copy's extension should be registered, not the one in build/.
    LSREGISTER=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister
    if [[ -z ${PKILL:-} ]]; then
        [[ -x $LSREGISTER ]] && "$LSREGISTER" -u "${APP:A}" >/dev/null 2>&1 || true
        pluginkit -r "${APP:A}/Contents/PlugIns/EasyNewFileFinder.appex" >/dev/null 2>&1 || true
        pluginkit -a "$TARGET/Contents/PlugIns/EasyNewFileFinder.appex" >/dev/null 2>&1 || true
    fi
    ${=OPEN:-open} "$TARGET" || { sleep 1; ${=OPEN:-open} "$TARGET"; }
    # Turn the extension on once Launch Services knows the new copy (a fresh install starts with it off).
    [[ -z ${PKILL:-} ]] && { sleep 2; pluginkit -e use -i de.sakros.EasyNewFile.Finder >/dev/null 2>&1 || true; }
    echo "Installed and launched $TARGET"
fi
