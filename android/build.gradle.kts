allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

// 1. Define the custom build root relative to the project root
// Use 'layout.projectDirectory' to ensure a stable base path
val customBuildPath = rootProject.layout.projectDirectory.dir("../../build")

// 2. Set the root project's build directory
rootProject.layout.buildDirectory.set(customBuildPath)

subprojects {
    // 3. Set subproject build directories inside the custom root
    // We use .set() with a provider for better lazy evaluation
    layout.buildDirectory.set(customBuildPath.dir(project.name))
}

subprojects {
    // Ensure you actually need this; circular dependencies can happen if
    // :app also depends on these subprojects.
    if (project.path != ":app") {
        evaluationDependsOn(":app")
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}