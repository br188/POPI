import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// ---------- Firma della build di release (SEC-006, docs/SICUREZZA.md) ----------
// La chiave di release NON sta nel repository: si legge da android/key.properties
// (escluso da Git, vedi .gitignore). Il modello con i soli nomi dei campi è
// android/key.properties.esempio; come generare il keystore è spiegato in
// docs/MANUALE.md. Senza il file la release è firmata con la chiave di DEBUG,
// che va bene solo per provare in locale (`flutter run --release`): Gradle
// stampa un avviso. Con `-PrichiediChiaveRelease=true` (da usare per le build
// destinate agli store) la build si ferma invece con un errore.
val fileChiaveRelease = rootProject.file("key.properties")
val chiaveRelease = Properties()
val chiaveReleasePresente = fileChiaveRelease.exists()
if (chiaveReleasePresente) {
    FileInputStream(fileChiaveRelease).use { chiaveRelease.load(it) }
}

// Legge un campo obbligatorio di key.properties, con un errore chiaro se manca.
fun campoChiave(nome: String): String =
    chiaveRelease.getProperty(nome)?.takeIf { it.isNotBlank() }
        ?: throw GradleException("android/key.properties: manca il campo '$nome'")

android {
    namespace = "it.popi.popi"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "it.popi.popi"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (chiaveReleasePresente) {
            create("release") {
                keyAlias = campoChiave("keyAlias")
                keyPassword = campoChiave("keyPassword")
                // Percorso relativo alla cartella android/app (o assoluto).
                storeFile = file(campoChiave("storeFile"))
                storePassword = campoChiave("storePassword")
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (chiaveReleasePresente) {
                signingConfigs.getByName("release")
            } else if (project.findProperty("richiediChiaveRelease") == "true") {
                throw GradleException(
                    "Manca android/key.properties: la build per gli store deve " +
                        "essere firmata con la chiave di release (SEC-006).",
                )
            } else {
                logger.warn(
                    "ATTENZIONE (SEC-006): android/key.properties assente, la " +
                        "release è firmata con la chiave di DEBUG. Va bene solo " +
                        "per le prove in locale, MAI per gli store.",
                )
                signingConfigs.getByName("debug")
            }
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
