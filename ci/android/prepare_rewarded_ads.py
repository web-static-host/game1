"""Install Godot's Android template and configure an AdMob APK build in CI."""

import os
import re
import shutil
import sys
import zipfile
from pathlib import Path


def insert(path, original, replacement):
    content = path.read_text()
    if content.count(original) != 1:
        raise SystemExit(f"Unexpected Android template content in {path}")
    path.write_text(content.replace(original, replacement))


def main():
    app_id = os.environ.get("ADMOB_APP_ID", "")
    unit_id = os.environ.get("ADMOB_REWARDED_UNIT_ID", "")
    if os.environ.get("ADMOB_TEST_APK") == "true":
        app_id = "ca-app-pub-3940256099942544~3347511713"
        unit_id = "ca-app-pub-3940256099942544/5224354917"
    if not app_id and not unit_id:
        return
    if not re.fullmatch(r"ca-app-pub-\d{16}~\d{10}", app_id) or not re.fullmatch(
        r"ca-app-pub-\d{16}/\d{10}", unit_id
    ):
        raise SystemExit("Set both ADMOB_APP_ID and ADMOB_REWARDED_UNIT_ID to valid Android AdMob IDs.")

    version = sys.argv[1]
    source = Path(sys.argv[2])
    build = Path("android/build")
    build.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(source) as archive:
        archive.extractall(build)
    (build / ".gdignore").touch()
    (build.parent / ".build_version").write_text(f"{version}\n")
    (build / "gradlew").chmod(0o755)
    plugin_source = build / "src/ru/vertikal/ads"
    plugin_source.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(Path(__file__).with_name("GavrikiRewardedAds.java"), plugin_source / "GavrikiRewardedAds.java")

    manifest = build / "AndroidManifest.xml"
    insert(
        manifest,
        "</application>",
        f'<meta-data android:name="com.google.android.gms.ads.APPLICATION_ID" android:value="{app_id}"/>\n'
        '        <meta-data android:name="org.godotengine.plugin.v2.GavrikiRewardedAds" '
        'android:value="ru.vertikal.ads.GavrikiRewardedAds"/>\n    </application>',
    )
    with (build / "build.gradle").open("a") as gradle:
        gradle.write(
            "\ndependencies {\n"
            "    implementation 'com.google.android.gms:play-services-ads:25.5.0'\n"
            "    implementation 'com.google.android.ump:user-messaging-platform:4.0.0'\n"
            "}\n"
        )
    config = build / "config.gradle"
    for old, new in (
        ("'8.2.0'", "'8.6.1'"),
        ("compileSdk         : 34", "compileSdk         : 35"),
        ("minSdk             : 21", "minSdk             : 24"),
        ("targetSdk          : 34", "targetSdk          : 35"),
        ("'34.0.0'", "'35.0.0'"),
        ("'1.9.20'", "'2.1.20'"),
    ):
        insert(config, old, new)
    insert(build / "gradle/wrapper/gradle-wrapper.properties", "gradle-8.2-bin.zip", "gradle-8.11.1-bin.zip")
    insert(
        Path("export_presets.cfg"),
        "gradle_build/use_gradle_build=false",
        "gradle_build/use_gradle_build=true",
    )
    insert(Path("export_presets.cfg"), 'gradle_build/min_sdk=""', 'gradle_build/min_sdk="24"')
    insert(Path("export_presets.cfg"), 'gradle_build/target_sdk=""', 'gradle_build/target_sdk="35"')
    insert(Path("export_presets.cfg"), "permissions/internet=false", "permissions/internet=true")
    with Path("project.godot").open("a") as project:
        project.write(f'\n[rewarded_ads]\n\nunit_id="{unit_id}"\n')


if __name__ == "__main__":
    main()
