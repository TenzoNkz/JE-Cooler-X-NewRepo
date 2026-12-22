import java.security.KeyStore
import java.util.Base64

plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
    // Firebase reads app/android/app/google-services.json; CI materialises it from a secret.
    id("com.google.gms.google-services")
}

// Signing material comes only from the environment. CI supplies JE_STORE_FILE,
// JE_STORE_PASSWORD, JE_KEY_ALIAS and JE_KEY_PASSWORD for the release build.
val releaseStoreFile = System.getenv("JE_STORE_FILE").orEmpty()
val releaseStorePassword = System.getenv("JE_STORE_PASSWORD").orEmpty()
val releaseKeyAlias = System.getenv("JE_KEY_ALIAS").orEmpty()
val releaseKeyPassword = System.getenv("JE_KEY_PASSWORD").orEmpty()
val productionSigningReady = releaseStoreFile.isNotBlank() &&
    releaseStorePassword.isNotBlank() &&
    releaseKeyAlias.isNotBlank() &&
    file(releaseStoreFile).exists()

// The native official-install check compares the installed certificate with this
// pinned production certificate. Without a keystore the release variant embeds an
// empty value, which fails closed for release and stays allowed for debug builds.
val officialSigningCertBase64: String =
    if (productionSigningReady) {
        var encoded = ""
        var lastError: Exception? = null
        for (storeType in listOf("PKCS12", "JKS")) {
            try {
                val keyStore = KeyStore.getInstance(storeType)
                file(releaseStoreFile).inputStream().use {
                    keyStore.load(it, releaseStorePassword.toCharArray())
                }
                val certificate = keyStore.getCertificate(releaseKeyAlias)
                    ?: throw GradleException("Signing alias not found: $releaseKeyAlias")
                encoded = Base64.getEncoder().encodeToString(certificate.encoded)
                break
            } catch (error: Exception) {
                lastError = error
            }
        }
        if (encoded.isEmpty()) {
            throw GradleException("Unable to read the production signing certificate", lastError)
        }
        encoded
    } else {
        ""
    }

android {
    namespace = "com.horizontalzzz.jexfyz"
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    buildFeatures {
        buildConfig = true
    }

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.horizontalzzz.jexfyz"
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
            if (productionSigningReady) {
                storeFile = file(releaseStoreFile)
                storePassword = releaseStorePassword
                keyAlias = releaseKeyAlias
                keyPassword = releaseKeyPassword
                // V1 keeps legacy verifiers compatible; V2/V3 carry the modern integrity schemes.
                enableV1Signing = true
                enableV2Signing = true
                enableV3Signing = true
                enableV4Signing = false
            }
        }
    }

    buildTypes {
        debug {
            applicationIdSuffix = ".debug"
            // Debug builds are development-only and are never treated as official.
            buildConfigField("String", "OFFICIAL_SIGNING_CERT_B64", "\"\"")
        }
        release {
            // CI always supplies a real keystore; a local release build without one
            // stays debug-signed so `flutter run --release` keeps working. A release
            // without a keystore embeds an empty certificate and fails closed.
            signingConfig = if (productionSigningReady) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
            buildConfigField(
                "String",
                "OFFICIAL_SIGNING_CERT_B64",
                "\"$officialSigningCertBase64\"",
            )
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
