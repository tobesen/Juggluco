#!/usr/bin/env bash
# Build the ARM64 second installation of Juggluco 12.0.5 from a clean checkout.
set -euo pipefail
export LC_ALL=C.UTF-8
: "${ANDROID_HOME:?Set ANDROID_HOME to the Android SDK directory}"
sdk="$ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager"
if [[ ! -x "$sdk" ]]; then sdk=$(command -v sdkmanager); fi
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
abi=arm64-v8a
original=Juggluco-12.0.5.apk
digest=6ce23e821c301b3d3880937d923da645f41e29a753284f5026fe4e88840cea48
mkdir -p "$work/tests"
javac -encoding UTF-8 -d "$work/tests" Common/src/{main/java/tk/glucodata/DisplayPolicy,test/java/tk/glucodata/DisplayPolicyTest}.java
java -cp "$work/tests" tk.glucodata.DisplayPolicyTest
git submodule update --init --recursive
"$sdk" --sdk_root="$ANDROID_HOME" --install 'platforms;android-36' 'build-tools;36.0.0' 'ndk;30.0.16248370' 'cmake;4.1.2'
tools="$ANDROID_HOME/build-tools/36.0.0"
if [[ -f "$original" ]]; then
    cp "$original" "$work/upstream.apk"
else
    for mirror in downloads netix pilotfiber phoenixnap; do
        [[ "$mirror" == downloads ]] && host=downloads.sourceforge.net || host="$mirror.dl.sourceforge.net"
        if curl -fsSL --proto '=https' --proto-redir '=https' --max-time 150 --retry 2 \
             "https://$host/project/juggluco/$original" -o "$work/upstream.apk" &&
             echo "$digest  $work/upstream.apk" | sha256sum --check; then break; fi
    done
fi
echo "$digest  $work/upstream.apk" | sha256sum --check
"$tools/apksigner" verify "$work/upstream.apk" > "$work/upstream-signature.txt"
python3 - "$work/upstream.apk" "$abi" <<'PY'
from pathlib import Path
from zipfile import ZipFile
import sys
abi=sys.argv[2]
with ZipFile(sys.argv[1]) as apk:
    prefix=f'lib/{abi}/'
    names={f[len(prefix):] for f in apk.namelist() if f.startswith(prefix) and f.endswith('.so')}
    calibration=names & {'libcalibrate.so','libcalibrat2.so'}
    other={n for n in names if n.startswith('libnative-') or n in {
        'libCALCULATION.so','libdata-handle-lib.so','liblibre_receiver_skb.so','libg7clarity.so'}}
    print('Available ARM64 libraries:', sorted(names))
    if not calibration or 'libCALCULATION.so' not in other or not any('algorithm-jni' in n for n in other):
        print('Missing sensor dependencies. Verify compilation only.')
        Path(sys.argv[1]).with_suffix('.incomplete').touch()
    for folder,files in [('main',calibration),('mobileSi',other)]:
        out=Path('Common/src')/folder/'jniLibs'/abi
        out.mkdir(exist_ok=True,parents=True)
        for name in sorted(files):
            assert name==Path(name).name
            (out/name).write_bytes(apk.read(prefix+name))
            print(name)
PY
# Generate a throwaway test key. Do not sign with the publicly shared project key.
export ORG_GRADLE_PROJECT_thekeyfile="$work/test.p12"
export ORG_GRADLE_PROJECT_thekeyalias=portrait
export ORG_GRADLE_PROJECT_thepassword="$(openssl rand -hex 24)"
export ORG_GRADLE_PROJECT_thekeypassword="$ORG_GRADLE_PROJECT_thepassword"
keytool -genkeypair -keystore "$ORG_GRADLE_PROJECT_thekeyfile" -storetype PKCS12 \
    -storepass:env ORG_GRADLE_PROJECT_thepassword -alias portrait -keyalg RSA \
    -keysize 3072 -validity 3650 -dname 'CN=Juggluco Portrait Test' -noprompt
printf 'sdk.dir=%s\n' "$ANDROID_HOME" > local.properties
if [[ -f "$work/upstream.incomplete" ]]; then
    ./gradlew --no-daemon --no-configuration-cache --max-workers=2 -Pabi="$abi" :Common:compileMobileLibre3SiDexNogoogleReleasedubJavaWithJavac
    echo '::error::Missing required native libs, no APK produced'
    exit 1
fi
./gradlew --no-daemon --no-configuration-cache --max-workers=2 -Pabi="$abi" \
    :Common:assembleMobileLibre3SiDexNogoogleReleasedub
mapfile -t apks < <(find Common/build/outputs/apk -type f -name '*.apk' -path '*/releasedub/*')
[[ ${#apks[@]} == 1 ]]
apk="${apks[0]}"
"$tools/apksigner" verify --verbose --print-certs "$apk"
"$tools/aapt" dump badging "$apk" > "$work/manifest"
grep -F "package: name='tk.glucodata.dub'" "$work/manifest"
unzip -tq "$apk"
unzip -Z1 "$apk" > "$work/files"
grep -Fx "lib/$abi/libg.so" "$work/files"
for lib in Common/src/{main,mobileSi}/jniLibs/"$abi"/*.so; do
    grep -Fx "lib/$abi/$(basename "$lib")" "$work/files"
done
mkdir -p dist
cp "$apk" dist/Juggluco-Hochformat-arm64.apk
(cd dist && sha256sum Juggluco-Hochformat-arm64.apk | tee SHA256SUMS)
