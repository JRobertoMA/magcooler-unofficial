allprojects {
    repositories {
        google()
        mavenCentral()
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
// universal_ble 3.x usa el «Kotlin integrado» de AGP 9 y no aplica el plugin de Kotlin.
// Con AGP 8 se lo aplicamos nosotros. Quitar al migrar a AGP 9.
subprojects {
    if (name == "universal_ble") {
        plugins.withId("com.android.library") { pluginManager.apply("org.jetbrains.kotlin.android") }
    }
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
