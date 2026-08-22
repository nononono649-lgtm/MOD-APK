#!/bin/bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
STAGE_ROOT=$(mktemp -d)
trap 'rm -rf "$STAGE_ROOT"' EXIT

ANDROID_HOME="${ANDROID_HOME:-$HOME/Library/Android/sdk}"
JAVA_HOME="${JAVA_HOME:-/Applications/Android Studio.app/contents/jbr/Contents/Home}"
export PATH="$JAVA_HOME/bin:$PATH"
BT="$ANDROID_HOME/build-tools/37.0.0"
NDK="$ANDROID_HOME/ndk/28.2.13676358"
CMAKE="$ANDROID_HOME/cmake/3.22.1/bin/cmake"
NINJA="$ANDROID_HOME/cmake/3.22.1/bin/ninja"
TOOLCHAIN="$NDK/build/cmake/android.toolchain.cmake"
ANDROID_JAR="$ANDROID_HOME/platforms/android-36/android.jar"

DIST="$REPO_ROOT/dist"
mkdir -p "$DIST"

echo "=== Building native libraries (arm64-v8a + x86_64) ==="
jniDir="$REPO_ROOT/app/src/main/native"
nativeBuild="$STAGE_ROOT/native"
mkdir -p "$nativeBuild/lib/arm64-v8a" "$nativeBuild/lib/x86_64"
for ABI in arm64-v8a x86_64; do
    "$CMAKE" -S "$jniDir" -B "$nativeBuild/$ABI" -G Ninja \
        -DCMAKE_MAKE_PROGRAM="$NINJA" \
        -DCMAKE_TOOLCHAIN_FILE="$TOOLCHAIN" \
        -DANDROID_ABI=$ABI \
        -DANDROID_PLATFORM=android-23 \
        -DCMAKE_BUILD_TYPE=Release
    "$CMAKE" --build "$nativeBuild/$ABI"
    cp "$nativeBuild/$ABI/libnative.so" "$nativeBuild/lib/$ABI/libnative.so"
done
echo "Native build OK"

build_variant() {
    local variant_name="$1"   # e.g. Mtool / mtool_clicker
    local clicker_flag="$2"   # true / false
    echo ""
    echo "##################################################"
    echo "### Building variant: $variant_name (AUTO_CLICKER=$clicker_flag)"
    echo "##################################################"

    rm -rf "$STAGE_ROOT/app"
    cp -R "$REPO_ROOT/app" "$STAGE_ROOT/app"

    sed -i.bak "s/public static final boolean AUTO_CLICKER = [a-z]*;/public static final boolean AUTO_CLICKER = $clicker_flag;/" \
        "$STAGE_ROOT/app/src/main/java/com/mtool/app/FeatureFlags.java"
    rm -f "$STAGE_ROOT/app/src/main/java/com/mtool/app/FeatureFlags.java.bak"

    local BUILD="$STAGE_ROOT/build-$variant_name"
    local RES_COMPILED="$BUILD/compiled-res.zip"
    local GEN="$BUILD/gen"
    local CLASSES="$BUILD/classes"
    local DEX="$BUILD/dex"

    rm -rf "$BUILD"
    mkdir -p "$BUILD" "$GEN" "$CLASSES" "$DEX"

    echo "=== Compiling resources ==="
    "$BT/aapt2" compile --dir "$STAGE_ROOT/app/src/main/res" -o "$RES_COMPILED"

    echo "=== Linking APK ==="
    "$BT/aapt2" link -o "$BUILD/unsigned.apk" \
        -I "$ANDROID_JAR" \
        --manifest "$STAGE_ROOT/app/src/main/AndroidManifest.xml" \
        --java "$GEN" \
        -A "$STAGE_ROOT/app/src/main/assets" \
        --min-sdk-version 23 \
        --target-sdk-version 28 \
        --auto-add-overlay \
        -R "$RES_COMPILED"

    echo "=== Compiling Java ==="
    SOURCE_FILES=$(find "$STAGE_ROOT/app/src/main/java" "$GEN" -name "*.java" | tr '\n' ' ')
    "$JAVA_HOME/bin/javac" -encoding UTF-8 --release 21 \
        -classpath "$ANDROID_JAR" \
        -d "$CLASSES" \
        $SOURCE_FILES

    echo "=== Converting to DEX ==="
    "$BT/d8" --min-api 23 --lib "$ANDROID_JAR" --output "$DEX" \
        $(find "$CLASSES" -name "*.class")

    echo "=== Packaging APK ==="
    cp "$BUILD/unsigned.apk" "$BUILD/with-dex.apk"

    python3 -c "
import zipfile, os
with zipfile.ZipFile('$BUILD/with-dex.apk', 'a', zipfile.ZIP_DEFLATED) as zf:
    if 'classes.dex' in zf.namelist():
        zf.remove('classes.dex')
    zf.write('$DEX/classes.dex', 'classes.dex')
    for abi in ('arm64-v8a', 'x86_64'):
        so_path = '$nativeBuild/lib/' + abi + '/libnative.so'
        if os.path.isfile(so_path):
            arcname = 'lib/' + abi + '/libnative.so'
            if arcname in zf.namelist():
                zf.remove(arcname)
            zf.write(so_path, arcname)
            print('Injected libnative.so (' + abi + ')')
"

    echo "=== Aligning ==="
    "$BT/zipalign" -f 4 "$BUILD/with-dex.apk" "$BUILD/aligned.apk"

    echo "=== Signing ==="
    KEYSTORE="$REPO_ROOT/scripts/mco-newapp.keystore"
    if [ ! -f "$KEYSTORE" ]; then
        "$JAVA_HOME/bin/keytool" -genkeypair -v -keystore "$KEYSTORE" \
            -storepass android -alias mconewappkey -keypass android \
            -keyalg RSA -keysize 2048 -validity 10000 \
            -dname "CN=MCO Remote New App,O=Codex,C=JP"
    fi

    "$BT/apksigner" sign \
        --ks "$KEYSTORE" \
        --ks-key-alias mconewappkey \
        --ks-pass pass:android \
        --key-pass pass:android \
        --out "$DIST/$variant_name.apk" \
        "$BUILD/aligned.apk"

    "$BT/apksigner" verify "$DIST/$variant_name.apk"
    echo "=== Variant $variant_name done ==="
}

build_variant "Mtool" "false"
build_variant "mtool_clicker" "true"

echo ""
echo "=== Creating GitHub release ==="
if [ "${SKIP_RELEASE:-0}" = "1" ]; then
    echo "SKIP_RELEASE=1 set, skipping release creation"
else
    if command -v gh >/dev/null 2>&1 && gh auth status >/dev/null 2>&1; then
        REPO="nononono649-lgtm/Mtool-for-Android"
        TAG="$(date +%Y/%m/%d)"
        RELEASE_NAME="Mtool $TAG"
        echo "Tag: $TAG"
        if gh release view "$TAG" --repo "$REPO" >/dev/null 2>&1; then
            echo "Existing release for $TAG, deleting..."
            gh release delete "$TAG" --repo "$REPO" --yes --cleanup-tag
        fi
        gh release create "$TAG" \
            --repo "$REPO" \
            --title "$RELEASE_NAME" \
            --generate-notes \
            "$DIST/Mtool.apk" \
            "$DIST/mtool_clicker.apk"
        echo "Release: https://github.com/$REPO/releases/tag/$TAG"
    else
        echo "gh not authenticated/installed, skipping release creation"
    fi
fi

echo ""
echo "=== Done ==="
echo "APK (no clicker): $DIST/Mtool.apk"
echo "APK (clicker):    $DIST/mtool_clicker.apk"