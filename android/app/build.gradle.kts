import java.util.Base64

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Flutter's Gradle plugin passes --dart-define values as Base64 entries.
val widgetApiOrigin = providers.gradleProperty("dart-defines").orNull
    .orEmpty()
    .split(',')
    .filter(String::isNotEmpty)
    .map { String(Base64.getDecoder().decode(it), Charsets.UTF_8) }
    .firstOrNull { it.startsWith("API_BASE_URL=") }
    ?.substringAfter('=')
    ?.takeIf(String::isNotEmpty)
    // Same Android debug default as AppConfig.fromEnvironment.
    ?: "http://10.0.2.2:5289"

android {
    namespace = "vn.edu.floodai.flood_ai"
    compileSdk = 36
    ndkVersion = "27.0.12077973"

    buildFeatures {
        buildConfig = true
    }

    // The isolated visual probe exercises the same profile APK that is delivered.
    testBuildType = providers.gradleProperty("widgetVisualTestBuildType").orElse("debug").get()

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "vn.edu.floodai.flood_ai"
        testInstrumentationRunner = "vn.edu.floodai.flood_ai.widget.WeatherWidgetVisualProbe"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = 23
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        val origin = widgetApiOrigin.replace("\\", "\\\\").replace("\"", "\\\"")
        buildConfigField("String", "WIDGET_API_ORIGIN", "\"$origin\"")
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

dependencies {
    implementation("androidx.work:work-runtime:2.10.5")
}

flutter {
    source = "../.."
}

