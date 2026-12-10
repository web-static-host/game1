#!/usr/bin/env bash
set -euo pipefail

template_version=$1
template_zip=$2
mode=$3
case "$mode" in
    demo) unit_id='demo-rewarded-yandex' ;;
    rustore) unit_id='R-M-20630450-1' ;;
    *) printf 'Unknown rewarded ads build mode: %s\n' "$mode" >&2; exit 1 ;;
esac

template_dir=android/build
mkdir -p "$template_dir"
unzip -oq "$template_zip" -d "$template_dir"
touch "$template_dir/.gdignore"
printf '%s\n' "$template_version" > android/.build_version
chmod +x "$template_dir/gradlew"
mkdir -p "$template_dir/src/ru/vertikal/ads"
cp ci/android/GavrikiRewardedAds.java "$template_dir/src/ru/vertikal/ads/"

sed -i '/<\/application>/i\        <meta-data android:name="org.godotengine.plugin.v2.GavrikiRewardedAds" android:value="ru.vertikal.ads.GavrikiRewardedAds"/>' "$template_dir/AndroidManifest.xml"
cat >> "$template_dir/build.gradle" <<'GRADLE'

dependencies {
    implementation 'com.yandex.android:mobileads:8.6.0'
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

if [[ "$mode" == demo ]]; then
    # Keep the existing package for ad test updates and their saved worlds.
    sed -i \
        -e 's|^architectures/x86_64=false$|architectures/x86_64=true|' \
        -e 's|^package/unique_name="ru\.gavriki\.game"$|package/unique_name="ru.vertikal.game.adtest"|' \
        export_presets.cfg
    sed -i 's|^config/name="Гаврики"$|config/name="Гаврики · тест РСЯ"|' project.godot
else
    sed -i 's|^package/signed=true$|package/signed=false|' export_presets.cfg
fi

printf '\n[rewarded_ads]\n\nunit_id="%s"\n' "$unit_id" >> project.godot
