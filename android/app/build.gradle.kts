plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    id("org.jetbrains.kotlin.plugin.compose")
}

android {
    namespace = "app.onixtube.android"
    compileSdk = 35

    defaultConfig {
        applicationId = "app.onixtube.android"
        minSdk = 26
        targetSdk = 35
        versionCode = (System.getenv("GITHUB_RUN_NUMBER") ?: "1").toInt()
        versionName = "1.0.0"
    }

    signingConfigs {
        // I njëjti çelës në çdo build, që përditësimet e APK-së të instalohen sipër versionit të vjetër.
        getByName("debug") {
            storeFile = file("onix-debug.keystore")
            storePassword = "android"
            keyAlias = "androiddebugkey"
            keyPassword = "android"
        }
        create("release") {
            // Çelësi i nënshkrimit vjen nga GitHub Secrets (shih README). Pa të përdoret çelësi debug.
            val ksPath = System.getenv("ONIX_KEYSTORE_PATH")
            if (ksPath != null && file(ksPath).exists()) {
                storeFile = file(ksPath)
                storePassword = System.getenv("ONIX_KEYSTORE_PASSWORD")
                keyAlias = System.getenv("ONIX_KEY_ALIAS") ?: "onixtube"
                keyPassword = System.getenv("ONIX_KEY_PASSWORD") ?: System.getenv("ONIX_KEYSTORE_PASSWORD")
            }
        }
    }

    // Dy versione nga i njëjti kod:
    //  - sideload: APK me bllokues reklamash, SponsorBlock dhe luajtje në sfond (shkarkohet nga GitHub)
    //  - play: për Google Play, pa këto veçori
    flavorDimensions += "store"
    productFlavors {
        create("sideload") {
            dimension = "store"
            applicationId = "app.onixtube.android"
            buildConfigField("boolean", "PLAY_STORE", "false")
            signingConfig = signingConfigs.getByName("debug")
        }
        create("play") {
            dimension = "store"
            applicationId = "app.onixtube"
            buildConfigField("boolean", "PLAY_STORE", "true")
            // Çelësi i ngarkimit për Google Play (nga GitHub Secrets).
            val release = signingConfigs.getByName("release")
            signingConfig = if (release.storeFile != null) release else signingConfigs.getByName("debug")
        }
    }

    buildTypes {
        release {
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
    kotlinOptions { jvmTarget = "17" }
    buildFeatures {
        compose = true
        buildConfig = true
    }
}

dependencies {
    val composeBom = platform("androidx.compose:compose-bom:2024.12.01")
    implementation(composeBom)
    implementation("androidx.core:core-ktx:1.15.0")
    implementation("androidx.activity:activity-compose:1.9.3")
    implementation("androidx.compose.ui:ui")
    implementation("androidx.compose.foundation:foundation")
    implementation("androidx.compose.material3:material3")
    implementation("androidx.compose.material:material-icons-extended")
    implementation("androidx.webkit:webkit:1.12.1")
}
