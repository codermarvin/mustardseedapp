import java.io.File
import java.io.IOException
import java.util.Properties
import org.gradle.api.GradleException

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
if (keystorePropertiesFile.exists()) {
    try {
        keystorePropertiesFile.inputStream().use { keystoreProperties.load(it) }
    } catch (e: IOException) {
        throw GradleException(
            "Failed to read signing properties from ${keystorePropertiesFile.absolutePath}: ${e.message}",
            e,
        )
    }
}

fun resolveStoreFile(path: String): File {
    val direct = File(path)
    if (direct.isAbsolute) return direct
    val fromRoot = rootProject.file(path)
    if (fromRoot.exists()) return fromRoot
    // Preserve compatibility with legacy android/key.properties paths (e.g. "../keystore.jks") written relative to android/app/.
    val fromModule = project.file(path)
    if (fromModule.exists()) return fromModule
    return fromRoot
}

val keyAliasValue = System.getenv("ANDROID_KEY_ALIAS")?.trim()?.takeIf { it.isNotEmpty() }
    ?: keystoreProperties.getProperty("keyAlias")?.trim()?.takeIf { it.isNotEmpty() }
val keyPasswordValue = System.getenv("ANDROID_KEY_PASSWORD")?.takeIf { it.isNotBlank() }
    ?: keystoreProperties.getProperty("keyPassword")?.takeIf { it.isNotBlank() }
val storePasswordValue = System.getenv("ANDROID_KEYSTORE_PASSWORD")?.takeIf { it.isNotBlank() }
    ?: keystoreProperties.getProperty("storePassword")?.takeIf { it.isNotBlank() }
val storePathValue = System.getenv("ANDROID_KEYSTORE_PATH")?.trim()?.takeIf { it.isNotEmpty() }
    ?: keystoreProperties.getProperty("storeFile")?.trim()?.takeIf { it.isNotEmpty() }

val resolvedStoreFile = storePathValue?.let(::resolveStoreFile)
val missingSigningFields = buildList {
    if (keyAliasValue.isNullOrBlank()) add("keyAlias (or ANDROID_KEY_ALIAS)")
    if (keyPasswordValue.isNullOrBlank()) add("keyPassword (or ANDROID_KEY_PASSWORD)")
    if (storePasswordValue.isNullOrBlank()) add("storePassword (or ANDROID_KEYSTORE_PASSWORD)")
    if (storePathValue.isNullOrBlank()) add("storeFile (or ANDROID_KEYSTORE_PATH)")
}
val hasValidReleaseSigning =
    missingSigningFields.isEmpty() && resolvedStoreFile != null && resolvedStoreFile.exists() && resolvedStoreFile.isFile

if (!hasValidReleaseSigning) {
    val details = buildList {
        if (missingSigningFields.isNotEmpty()) {
            add("missing properties: ${missingSigningFields.joinToString(", ")}")
        }
        if (resolvedStoreFile != null && (!resolvedStoreFile.exists() || !resolvedStoreFile.isFile)) {
            add("keystore file not found at ${resolvedStoreFile.absolutePath}")
        }
    }.joinToString("; ")
    val releaseSigningError =
        "Release signing is not configured ($details). " +
            "Set ANDROID_KEYSTORE_PATH, ANDROID_KEYSTORE_PASSWORD, ANDROID_KEY_ALIAS, and " +
            "ANDROID_KEY_PASSWORD, or configure android/key.properties."
    val appPrefix = if (project.path == ":") ":" else "${project.path}:"
    val releaseTaskNames = setOf(
        "assembleRelease",
        "bundleRelease",
        "packageRelease",
        "packageReleaseBundle",
        "signReleaseBundle",
        "validateSigningRelease",
    )
    // Fail fast before compilation/minification when a release artifact task runs without valid signing.
    gradle.taskGraph.whenReady {
        val runningReleaseBuild = allTasks.any { task ->
            task.path.startsWith(appPrefix) && task.name in releaseTaskNames
        }
        if (runningReleaseBuild) {
            throw GradleException(releaseSigningError)
        }
    }
}

android {
    namespace = "com.marvinaquino.mustardseed.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.marvinaquino.mustardseed.app"
        minSdk = maxOf(flutter.minSdkVersion, 21)
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        multiDexEnabled = true
    }

    signingConfigs {
        if (hasValidReleaseSigning) {
            create("release") {
                keyAlias = keyAliasValue
                keyPassword = keyPasswordValue
                storeFile = resolvedStoreFile
                storePassword = storePasswordValue
            }
        }
    }

    buildTypes {
        release {
            if (hasValidReleaseSigning) {
                signingConfig = signingConfigs.getByName("release")
            }
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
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

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
