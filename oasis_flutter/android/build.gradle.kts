allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

// 强制所有模块使用统一的JVM目标
allprojects {
    tasks.withType<JavaCompile> {
        sourceCompatibility = JavaVersion.VERSION_21.toString()
        targetCompatibility = JavaVersion.VERSION_21.toString()
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}

// 统一第三方 Flutter 插件的 compileSdk 到 36，避免 AGP 9 / AAR metadata 校验失败
subprojects {
    val ensureCompileSdk = {
        val androidExt = extensions.findByName("android")
        if (androidExt != null) {
            try {
                val getter = androidExt.javaClass.methods.firstOrNull {
                    it.name == "getCompileSdk" && it.parameterTypes.isEmpty()
                }
                val setter = androidExt.javaClass.methods.firstOrNull {
                    it.name == "setCompileSdk" && it.parameterTypes.size == 1 &&
                        (it.parameterTypes[0] == Int::class.javaPrimitiveType ||
                            it.parameterTypes[0] == Integer::class.java)
                }
                val current = getter?.invoke(androidExt) as? Int
                if (current == null || current < 36) {
                    setter?.invoke(androidExt, 36)
                }
            } catch (_: Throwable) {
            }
        }
    }
    if (state.executed) {
        ensureCompileSdk()
    } else {
        afterEvaluate { ensureCompileSdk() }
    }
}

subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
