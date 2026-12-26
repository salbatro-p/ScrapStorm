#!/bin/bash
set -e
TC=$HOME/workspace/android-toolchain
export JAVA_HOME=$TC/jdk17; export PATH=$JAVA_HOME/bin:$PATH
SDK=$TC/android-sdk; BT=$SDK/build-tools/34.0.0; AJ=$SDK/platforms/android-34/android.jar
cd "$(dirname "$0")"
rm -rf build-local; mkdir -p build-local/gen build-local/classes build-local/dex
$BT/aapt2 compile --dir app/src/main/res -o build-local/res.zip
$BT/aapt2 link -o build-local/base.apk -I $AJ --manifest app/src/main/AndroidManifest.xml --java build-local/gen build-local/res.zip
find app/src/main/java build-local/gen -name "*.java" > build-local/sources.txt
$JAVA_HOME/bin/javac -encoding UTF-8 -source 17 -target 17 -cp $AJ -d build-local/classes @build-local/sources.txt
$BT/d8 --lib $AJ --output build-local/dex $(find build-local/classes -name "*.class")
cp build-local/base.apk build-local/unsigned.apk
cd app/src/main && zip -q -r ../../../build-local/unsigned.apk assets && cd ../../..
cd build-local/dex && zip -q ../unsigned.apk classes.dex && cd ../..
$BT/zipalign -f 4 build-local/unsigned.apk build-local/aligned.apk
if [ ! -f debug.keystore ]; then
 $JAVA_HOME/bin/keytool -genkeypair -keystore debug.keystore -storepass android -alias androiddebugkey -keypass android -dname "CN=Android Debug,O=Android,C=US" -keyalg RSA -keysize 2048 -validity 10000
fi
$BT/apksigner sign --ks debug.keystore --ks-pass pass:android --key-pass pass:android --out ScrapStorm.apk build-local/aligned.apk
$BT/apksigner verify --verbose ScrapStorm.apk
ls -lh ScrapStorm.apk
