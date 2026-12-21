plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.skardutravel.skardu_travel"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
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

    buildTypes {
        release {
            // Signed with the debug key so the CI APKs install directly; use a real keystore for the Play Store.
            signingConfig = signingConfigs.getByName("debug")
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
