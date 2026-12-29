import java.util.Properties
import java.io.FileInputStream
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import org.jetbrains.kotlin.gradle.dsl.JvmTarget

plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
}

// 加载签名配置
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {
    namespace = "xiaoxin.oasis.next"
    compileSdk = 36  // Android 16 - API 36 (required by plugins)
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_21
        targetCompatibility = JavaVersion.VERSION_21
    }

    buildFeatures {
        buildConfig = true
    }

    // 签名配置
    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties["keyAlias"] as String?
            keyPassword = keystoreProperties["keyPassword"] as String?
            storeFile = keystoreProperties["storeFile"]?.let { rootProject.file(it) }
            storePassword = keystoreProperties["storePassword"] as String?
        }
    }

    defaultConfig {
        applicationId = "xiaoxin.oasis.next"
        minSdk = 24
        targetSdk = 36  // Android 16

        ndk {
            abiFilters += listOf("arm64-v8a")
        }
        
        // 版本号由 Flutter 管理（pubspec.yaml）
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        
        // 生成构建时间戳
        val buildTimestamp = SimpleDateFormat("yyyyMMddHHmmss", Locale.US).format(Date())
        buildConfigField("String", "BUILD_TIMESTAMP", "\"$buildTimestamp\"")
    }

    buildTypes {
        getByName("release") {
            // 关闭 R8 激进裁切并挂载 ProGuard 规则，防止 mobile_scanner / ML Kit / CameraX 被误删导致 getClass() NPE
            isMinifyEnabled = false
            isShrinkResources = false
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
            val hasReleaseKey = keystorePropertiesFile.exists() &&
                !keystoreProperties.getProperty("storeFile").isNullOrBlank()
            signingConfig = if (hasReleaseKey) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
        }
    }
}

kotlin {
    jvmToolchain(21)
    compilerOptions {
        jvmTarget.set(JvmTarget.JVM_21)
    }
}

flutter {
    source = "../.."
}
