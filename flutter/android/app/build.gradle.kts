import java.awt.Color
import java.awt.RenderingHints
import java.awt.image.BufferedImage
import javax.imageio.ImageIO

plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.example.filmcase"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        applicationId = "com.example.filmcase"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("debug")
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

val brandSource = rootProject.file("../assets/images/filmcase_logo.png")
val brandRes = layout.buildDirectory.dir("generated/filmcaseBranding/res")
val generateFilmcaseBranding by tasks.registering {
    inputs.file(brandSource)
    outputs.dir(brandRes)
    doLast {
        val source = ImageIO.read(brandSource) ?: error("Invalid Filmcase logo")
        val dir = brandRes.get().asFile
        fun render(name: String, width: Int, height: Int, limit: Int, density: String, background: Boolean) {
            val image = BufferedImage(width, height, BufferedImage.TYPE_INT_ARGB)
            val g = image.createGraphics()
            try {
                if (background) {
                    g.color = Color(0x18, 0x18, 0x18)
                    g.fillRect(0, 0, width, height)
                }
                g.setRenderingHint(RenderingHints.KEY_INTERPOLATION, RenderingHints.VALUE_INTERPOLATION_BICUBIC)
                val scale = minOf(limit.toDouble() / source.width, limit.toDouble() / source.height)
                val w = (source.width * scale).toInt().coerceAtLeast(1)
                val h = (source.height * scale).toInt().coerceAtLeast(1)
                g.drawImage(source, (width - w) / 2, (height - h) / 2, w, h, null)
            } finally { g.dispose() }
            val output = dir.resolve(density).resolve(name + ".png")
            output.parentFile.mkdirs()
            check(ImageIO.write(image, "png", output))
        }
        render("filmcase_app_icon", 432, 432, 360, "drawable-xxxhdpi", true)
        render("filmcase_tv_banner", 320, 180, 160, "drawable-xhdpi", true)
        render("filmcase_splash_logo", 384, 384, 320, "drawable-xxxhdpi", false)
    }
}
android.sourceSets.getByName("main").res.srcDir(brandRes.get().asFile)
tasks.named("preBuild").configure { dependsOn(generateFilmcaseBranding) }
