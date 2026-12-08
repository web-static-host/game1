#!/usr/bin/env bash
set -euo pipefail

app_id=${ADMOB_APP_ID:-}
unit_id=${ADMOB_REWARDED_UNIT_ID:-}
if [[ ${ADMOB_TEST_APK:-} == true ]]; then
    app_id='ca-app-pub-3940256099942544~3347511713'
    unit_id='ca-app-pub-3940256099942544/5224354917'
fi
if [[ -z "$app_id" && -z "$unit_id" ]]; then
    exit 0
fi
if [[ ! "$app_id" =~ ^ca-app-pub-[0-9]{16}~[0-9]{10}$ || ! "$unit_id" =~ ^ca-app-pub-[0-9]{16}/[0-9]{10}$ ]]; then
    echo 'Set both ADMOB_APP_ID and ADMOB_REWARDED_UNIT_ID to valid Android AdMob IDs.' >&2
    exit 1
fi

template_version=$1
template_zip=$2
template_dir=android/build
mkdir -p "$template_dir"
unzip -oq "$template_zip" -d "$template_dir"
touch "$template_dir/.gdignore"
printf '%s\n' "$template_version" > android/.build_version
chmod +x "$template_dir/gradlew"
mkdir -p "$template_dir/src/ru/vertikal/ads"
cp ci/android/GavrikiRewardedAds.java "$template_dir/src/ru/vertikal/ads/"

sed -i "/<\/application>/i\        <meta-data android:name=\"com.google.android.gms.ads.APPLICATION_ID\" android:value=\"$app_id\"/>\n        <meta-data android:name=\"org.godotengine.plugin.v2.GavrikiRewardedAds\" android:value=\"ru.vertikal.ads.GavrikiRewardedAds\"/>" "$template_dir/AndroidManifest.xml"
cat >> "$template_dir/build.gradle" <<'GRADLE'

dependencies {
    implementation 'com.google.android.gms:play-services-ads:25.5.0'
    implementation 'com.google.android.ump:user-messaging-platform:4.0.0'
}
GRADLE

# Godot 4.4.1 ships a build template for API 34. Use API 35 for the ads SDK.
sed -i -E \
    -e "s/(androidGradlePlugin: )'8\.2\.0'/\1'8.6.1'/" \
    -e 's/((compileSdk|targetSdk)[[:space:]]+: )34/\135/' \
    -e 's/(minSdk[[:space:]]+: )21/\124/' \
    -e "s/(buildTools[[:space:]]+: )'34\.0\.0'/\1'35.0.0'/" \
    -e "s/(kotlinVersion[[:space:]]+: )'1\.9\.20'/\1'2.1.20'/" \
    "$template_dir/config.gradle"
sed -i 's/gradle-8\.2-bin\.zip/gradle-8.11.1-bin.zip/' "$template_dir/gradle/wrapper/gradle-wrapper.properties"
sed -i \
    -e 's|^gradle_build/use_gradle_build=false$|gradle_build/use_gradle_build=true|' \
    -e 's|^gradle_build/min_sdk=""$|gradle_build/min_sdk="24"|' \
    -e 's|^gradle_build/target_sdk=""$|gradle_build/target_sdk="35"|' \
    -e 's|^permissions/internet=false$|permissions/internet=true|' \
    export_presets.cfg
if [[ ${ADMOB_TEST_APK:-} == true ]]; then
    sed -i 's|^package/unique_name="ru.vertikal.game"$|package/unique_name="ru.vertikal.game.adtest"|' export_presets.cfg
    sed -i 's|^config/name="Гаврики"$|config/name="Гаврики · тест рекламы"|' project.godot
fi
printf '\n[rewarded_ads]\n\nunit_id="%s"\n' "$unit_id" >> project.godot
