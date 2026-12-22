plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
    // Firebase reads app/android/app/google-services.json; CI materialises it from a secret.
    id("com.google.gms.google-services")
}

android {
    namespace = "com.horizontalzzz.jexfyz"
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.horizontalzzz.jexfyz"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = 24
        targetSdk = 36
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        // Owner contract carried over from the predecessor: the version name shown
        // in Android Settings is the creator identity, not the semantic version.
        versionName = "Telegram @horizontalzzz"
    }

    signingConfigs {
        create("release") {
            val storePath = System.getenv("JE_STORE_FILE")
            if (!storePath.isNullOrBlank()) {
                storeFile = file(storePath)
                storePassword = System.getenv("JE_STORE_PASSWORD")
                keyAlias = System.getenv("JE_KEY_ALIAS")
                keyPassword = System.getenv("JE_KEY_PASSWORD")
            }
        }
    }

    buildTypes {
        debug {
            applicationIdSuffix = ".debug"
        }
        release {
            // CI always supplies a real keystore; a local release build without one
            // stays debug-signed so `flutter run --release` keeps working.
            signingConfig = if (System.getenv("JE_STORE_FILE").isNullOrBlank()) {
                signingConfigs.getByName("debug")
            } else {
                signingConfigs.getByName("release")
            }
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

// The Firebase client configuration describes the production package only. The
// Debug variant carries a `.debug` suffix that has no registered client, and the
// app treats Firebase/App Check initialisation as best effort, so Google Services
// processing is skipped for Debug builds instead of failing them.
tasks.configureEach {
    if (name.contains("GoogleServices") && name.contains("Debug")) {
        enabled = false
    }
}

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")
}
