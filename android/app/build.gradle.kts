import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    // END: FlutterFire Configuration
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
var keystoreReady = false
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
    val storeFileName = keystoreProperties["storeFile"] as String?
    // storeFile relatif terhadap folder modul app (android/app), sama seperti file() di blok android.
    keystoreReady = storeFileName != null && file(storeFileName).exists()
    if (!keystoreReady) {
        logger.lifecycle(
            "key.properties ditemukan tetapi keystore tidak ada pada path: $storeFileName. " +
                "Build akan memakai debug signing sehingga Google Sign-In kemungkinan gagal."
        )
    }
}

android {
    namespace = "com.motomanage.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.motomanage.app"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (keystoreReady) {
            create("release") {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = file(keystoreProperties["storeFile"] as String)
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }

    // Semua build type (debug, profile, release) memakai upload keystore bila tersedia, sehingga
    // SHA-1 APK selalu E4:61:E8:7E:... di mesin mana pun dan Google Sign-In tidak bergantung pada
    // debug.keystore lokal. Tanpa key.properties, build tetap jalan dengan debug signing Flutter.
    buildTypes {
        configureEach {
            if (keystoreReady) {
                signingConfig = signingConfigs.getByName("release")
            }
        }
        release {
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

flutter {
    source = "../.."
}
