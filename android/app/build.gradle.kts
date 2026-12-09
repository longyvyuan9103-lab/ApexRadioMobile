import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing credentials live in android/key.properties, which Git
// ignores. Only the placeholder template android/key.properties.example is
// tracked. The real file and the keystore must never enter the repository,
// a delivery package, a log or a screenshot.
val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()
if (keystorePropertiesFile.exists()) {
    FileInputStream(keystorePropertiesFile).use { keystoreProperties.load(it) }
}

android {
    namespace = "dev.apexradio.apex_radio"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "dev.apexradio.apex_radio"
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
        // The release signing configuration. Every value comes from the local
        // key.properties file; nothing is hard-coded here.
        create("release") {
            val storePath = keystoreProperties.getProperty("storeFile")
            if (!storePath.isNullOrBlank()) {
                storeFile = file(storePath)
            }
            storePassword = keystoreProperties.getProperty("storePassword")
            keyAlias = keystoreProperties.getProperty("keyAlias")
            keyPassword = keystoreProperties.getProperty("keyPassword")
        }
    }

    buildTypes {
        release {
            // Release never falls back to the debug key. An APK signed with the
            // debug key cannot be distributed and cannot upgrade an installed
            // debug build. When key.properties is missing, the release build
            // fails with an explicit message instead of producing a package.
            signingConfig = signingConfigs.getByName("release")
        }
    }
}

// A release build without key.properties has to fail loudly. The check runs
// once the task graph is known, so debug builds stay unaffected.
gradle.taskGraph.whenReady {
    val releaseRequested =
        allTasks.any { it.name.contains("Release", ignoreCase = true) }
    if (releaseRequested && !keystorePropertiesFile.exists()) {
        throw GradleException(
            "缺少 android/key.properties，无法进行 Release 签名构建。" +
                "请按 docs/INSTALLATION.md 第 5 节生成 release keystore 并填写 " +
                "android/key.properties（可参考 android/key.properties.example），" +
                "Release 构建不会回退到调试签名。"
        )
    }
}

dependencies {
    // The rebuild rules carry no Android types, so they are covered by a
    // plain JVM unit test that needs neither a device nor an emulator.
    testImplementation("junit:junit:4.12")
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
