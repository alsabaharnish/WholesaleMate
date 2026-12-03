import com.google.firebase.crashlytics.buildtools.gradle.CrashlyticsExtension
import java.util.Properties

plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    // Injects the build ID the Crashlytics SDK requires and uploads R8 mappings.
    id("com.google.firebase.crashlytics")
    // END: FlutterFire Configuration
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val signingProperties = Properties()
val signingPropertiesFile = rootProject.file("key.properties")
if (signingPropertiesFile.isFile) {
    signingPropertiesFile.inputStream().use { signingProperties.load(it) }
}
val signingKeys = listOf("storeFile", "storePassword", "keyAlias", "keyPassword")
val hasReleaseSigning = signingKeys.all { !signingProperties.getProperty(it).isNullOrBlank() } &&
    rootProject.file(signingProperties.getProperty("storeFile", "")).isFile
// Explicit opt-in for build verification only. An unsigned bundle cannot be uploaded to Play.
val allowUnsignedRelease = providers.gradleProperty("allowUnsignedRelease").orNull == "true"

android {
    namespace = "com.impact_sol.wholesalemate"
    compileSdk = 36
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.impact_sol.wholesalemate"
        // Pinned so a Flutter upgrade cannot silently drop supported devices.
        minSdk = 24
        targetSdk = 36
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (hasReleaseSigning) {
            create("release") {
                storeFile = rootProject.file(signingProperties.getProperty("storeFile"))
                storePassword = signingProperties.getProperty("storePassword")
                keyAlias = signingProperties.getProperty("keyAlias")
                keyPassword = signingProperties.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (hasReleaseSigning) signingConfigs.getByName("release") else null
            // Unsigned verification builds (CI) never upload mapping files to Firebase.
            configure<CrashlyticsExtension> {
                mappingFileUploadEnabled = !allowUnsignedRelease
            }
        }
    }
}

val validateReleaseSigning = tasks.register("validateReleaseSigning") {
    doLast {
        if (!hasReleaseSigning && !allowUnsignedRelease) {
            throw GradleException(
                "Release signing is not configured. Copy android/key.properties.example to " +
                    "android/key.properties and supply your upload keystore. " +
                    "See docs/release/android-release.md."
            )
        }
    }
}
tasks.matching { it.name == "preReleaseBuild" }.configureEach {
    dependsOn(validateReleaseSigning)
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
    // App lock: the biometric prompt needs AppCompat themes on Android 8 and
    // older, so the launch and normal themes extend Theme.AppCompat.
    implementation("androidx.appcompat:appcompat:1.7.1")
}
