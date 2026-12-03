import java.io.FileInputStream
import java.util.Properties
import groovy.json.JsonSlurper

plugins {
    id("com.android.application")
    id("dev.flutter.flutter-gradle-plugin")
}

// Firebase is enabled only when a config for this exact Android application exists.
// Store builds additionally fail closed when it is missing or belongs to another app.
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
val hasReleaseSigning = keystorePropertiesFile.exists()
if (hasReleaseSigning) {
    FileInputStream(keystorePropertiesFile).use(keystoreProperties::load)
}

val requestedTaskNames = gradle.startParameter.taskNames
val isBundleRelease = requestedTaskNames.any { task ->
    task.contains("bundle", ignoreCase = true) && task.contains("release", ignoreCase = true)
}
val isStoreRelease = providers.gradleProperty("storeRelease").orNull == "true" || isBundleRelease

val firebaseConfigCandidates = listOf(
    rootProject.file("app/google-services.json"),
    rootProject.file("app/src/release/google-services.json"),
)
val firebaseConfig = firebaseConfigCandidates.firstOrNull { it.isFile }
val firebaseConfigMatchesApp = firebaseConfig?.let { config ->
    runCatching {
        val json = JsonSlurper().parse(config) as Map<*, *>
        val clients = json["client"] as? List<*> ?: emptyList<Any>()
        clients.any { client ->
            val clientInfo = (client as? Map<*, *>)?.get("client_info") as? Map<*, *>
            val androidInfo = clientInfo?.get("android_client_info") as? Map<*, *>
            androidInfo?.get("package_name") == "com.polewisecar.fantasy"
        }
    }.getOrDefault(false)
} ?: false

if (isStoreRelease) {
    require(firebaseConfig != null && firebaseConfigMatchesApp) {
        "Play store builds require android/app/google-services.json (or app/src/release/google-services.json) " +
            "with a Firebase Android client for com.polewisecar.fantasy."
    }
    require(hasReleaseSigning) {
        "Play store builds require android/key.properties and a private upload keystore. " +
            "Run tools/prepare-play-signing.ps1 first."
    }
}

if (firebaseConfig != null && firebaseConfigMatchesApp) {
    apply(plugin = "com.google.gms.google-services")
    apply(plugin = "com.google.firebase.crashlytics")
    // Use the same validated file as the store preflight. The plugin's default
    // search can otherwise prefer a legacy app/src/google-services.json.
    afterEvaluate {
        tasks.withType<com.google.gms.googleservices.GoogleServicesTask>().configureEach {
            googleServicesJsonFiles.set(listOf(firebaseConfig))
        }
    }
}

android {
    namespace = "com.polewisecar.fantasy"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.polewisecar.fantasy"
        minSdk = 26
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        multiDexEnabled = true
    }

    signingConfigs {
        if (hasReleaseSigning) {
            create("release") {
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
                storeFile = file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
            }
        }
    }

    buildTypes {
        release {
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
            // Local verification remains installable without committing secrets.
            // Store bundles use the private upload key from android/key.properties.
            signingConfig = if (isStoreRelease) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
        }
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
