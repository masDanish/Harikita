import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "id.danish.danish"
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "id.danish.app"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = maxOf(26, flutter.minSdkVersion)
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // Kunci tetap. Tanpa berkas ini versi baru tidak bisa dipasang di atas versi lama, jadi jangan sampai hilang.
    val kunci = Properties().apply { rootProject.file("kunci/kunci.properties").inputStream().use { load(it) } }
    signingConfigs {
        create("tetap") {
            storeFile = rootProject.file("kunci/" + kunci.getProperty("berkas"))
            storePassword = kunci.getProperty("sandiBerkas")
            keyAlias = kunci.getProperty("alias")
            keyPassword = kunci.getProperty("sandiKunci")
        }
    }

    // Data dan tanda tangannya sama, jadi keduanya bisa saling menimpa tanpa kehilangan catatan.
    // "biasa" bisa dipasang dari berkas. "notif" bisa membaca notifikasi bank, tetapi harus dipasang lewat kabel USB.
    flavorDimensions += "cara"
    productFlavors {
        create("biasa") { dimension = "cara"; isDefault = true }
        create("notif") { dimension = "cara" }
    }

    // Bagian untuk prosesor komputer tidak dipakai HP, jadi hanya ikut kalau dirakit untuk HP tiruan.
    if (project.findProperty("target-platform")?.toString()?.contains("x64") != true) {
        packaging { jniLibs { excludes += setOf("lib/x86/**", "lib/x86_64/**") } }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("tetap")
            // Penyusutan kode merusak pembaca struk (ML Kit), jadi dimatikan.
            isMinifyEnabled = false
            isShrinkResources = false
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    // Harus sama dengan versi media3 yang dipakai video_player
    implementation("androidx.media3:media3-transformer:1.9.2")
    implementation("androidx.media3:media3-effect:1.9.2")
    implementation("androidx.media3:media3-common:1.9.2")
    // Cadangan ke Google Drive dan gunting otomatis di buku tempel
    implementation("com.google.android.gms:play-services-auth:22.0.0")
    implementation("com.google.android.gms:play-services-mlkit-subject-segmentation:16.0.0-beta1")
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")
}

flutter {
    source = "../.."
}
