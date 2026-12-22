plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.skardutravel.skardu_travel"
    compileSdk = 37 // flutter_local_notifications needs 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        // needed by flutter_local_notifications (phone notifications)
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.skardutravel.skardu_travel"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        // launcher label, set per flavor below (AndroidManifest.xml uses ${appLabel})
        manifestPlaceholders["appLabel"] = "Skardu Travel"
    }

    // Two apps from one code base; both can be installed side by side.
    //   user  -> lib/main.dart        (Skardu Travel, com.skardutravel.skardu_travel)
    //   admin -> lib/main_admin.dart  (Skardu Admin,  com.skardutravel.skardu_travel.admin)
    // flutter build apk --release --flavor user  -t lib/main.dart
    // flutter build apk --release --flavor admin -t lib/main_admin.dart
    flavorDimensions += "app"
    productFlavors {
        create("user") {
            dimension = "app"
            manifestPlaceholders["appLabel"] = "Skardu Travel"
        }
        create("admin") {
            dimension = "app"
            applicationIdSuffix = ".admin"
            versionNameSuffix = "-admin"
            manifestPlaceholders["appLabel"] = "Skardu Admin"
        }
    }

    // Play Store signing: CI writes the keystore from GitHub secrets (see README). Without them the release
    // build falls back to the debug key so the APKs still install directly.
    val ksFile = System.getenv("ANDROID_KEYSTORE_PATH")?.let { file(it) }
    val hasReleaseKey = ksFile != null && ksFile.exists()
    signingConfigs {
        if (hasReleaseKey) {
            create("release") {
                storeFile = ksFile
                storePassword = System.getenv("ANDROID_KEYSTORE_PASSWORD")
                keyAlias = System.getenv("ANDROID_KEY_ALIAS")
                keyPassword = System.getenv("ANDROID_KEY_PASSWORD")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName(if (hasReleaseKey) "release" else "debug")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
