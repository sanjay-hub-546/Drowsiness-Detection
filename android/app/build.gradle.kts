plugins {
    id("com.android.application")
    id("kotlin-android")
    // This activates the Google Services plugin to read your google-services.json
    id("com.google.gms.google-services")
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    // Matches the package name for your Driver Monitor project
    namespace = "com.sanjay.driver"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    // Fixed JVM alignment to prevent compatibility errors
    kotlinOptions {
        jvmTarget = "17"
    }

    defaultConfig {
        applicationId = "com.sanjay.driver"
        minSdk = flutter.minSdkVersion 
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            // Allows testing the APK using debug keys
            signingConfig = signingConfigs.getByName("debug")
            
            // Correct Kotlin DSL syntax to prevent "Unresolved reference" errors
            isMinifyEnabled = false
            isShrinkResources = false
        }
    }
}

flutter {
    source = "../.."
}
