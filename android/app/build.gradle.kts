import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}


android {
    namespace = "com.moonspace.pj_trip"
    compileSdk = 36
    ndkVersion = "27.0.12077973"

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }

    // Google Maps SDK 키는 매니페스트에 들어가야 하므로 빌드 시 .env에서 읽는다.
    val dotenv = Properties()
    val dotenvFile = project.rootProject.file("../.env")
    if (dotenvFile.exists()) {
        dotenv.load(dotenvFile.inputStream())
    } else {
        throw GradleException("Missing .env file at ${dotenvFile.absolutePath} (copy .env.example)")
    }

    // 릴리스 서명 정보: android/key.properties (git에 올리지 않는다).
    val keystoreProperties = Properties()
    val keystorePropertiesFile = project.rootProject.file("key.properties")
    val hasReleaseKeystore = keystorePropertiesFile.exists()
    if (hasReleaseKeystore) {
        keystoreProperties.load(keystorePropertiesFile.inputStream())
    }

    signingConfigs {
        if (hasReleaseKeystore) {
            create("release") {
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
                storeFile = file(keystoreProperties.getProperty("storeFile"))
                storePassword = keystoreProperties.getProperty("storePassword")
            }
        }
    }


    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.moonspace.pj_trip"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName

        manifestPlaceholders["GOOGLE_MAPS_API_KEY_AOS"] = dotenv.getProperty("GOOGLE_MAPS_API_KEY_AOS", "")
    }

    buildTypes {
        release {
            // Kakao Map SDK는 코드 축소·난독화 대상에서 제외해야 한다 (proguard-rules.pro).
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
            // key.properties가 있으면 릴리스 키로, 없으면 `flutter run --release`가
            // 동작하도록 디버그 키로 서명한다. 디버그 키로 서명한 빌드는 스토어에 올릴 수 없다.
            signingConfig = if (hasReleaseKeystore) {
                signingConfigs.getByName("release")
            } else {
                logger.warn("WARNING: android/key.properties not found - release build is signed with the DEBUG key.")
                signingConfigs.getByName("debug")
            }
        }
    }
}

flutter {
    source = "../.."
}




