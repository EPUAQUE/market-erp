import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Firma release: android/key.properties (fuera de git, ver .gitignore) con
// storeFile, storePassword, keyAlias y keyPassword. Sin ese archivo, un build
// release falla a propósito: antes se firmaba con la llave debug, que es pública
// (la misma en toda instalación del SDK) y permite publicar una actualización
// falsa de la app. Los builds debug/profile no necesitan el archivo.
val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties().apply {
    if (keystorePropertiesFile.exists()) {
        keystorePropertiesFile.inputStream().use { load(it) }
    }
}
val pideBuildRelease = gradle.startParameter.taskNames.any { it.contains("Release", ignoreCase = true) }
if (pideBuildRelease && !keystorePropertiesFile.exists()) {
    throw GradleException(
        "Falta android/key.properties: el build release debe firmarse con la llave de la app, " +
            "no con la llave debug. Ver la sección \"Firma del APK release\" en CLAUDE.md.",
    )
}

android {
    namespace = "com.market.market_pos"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.market.market_pos"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (keystorePropertiesFile.exists()) {
            create("release") {
                storeFile = rootProject.file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.findByName("release")
            // Reglas propias para R8 (ver proguard-rules.pro): sin ellas el
            // build release falla por las clases opcionales de ML Kit.
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
        }
    }
}

flutter {
    source = "../.."
}
