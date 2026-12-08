plugins {
    kotlin("jvm") version "2.1.0"
    application
    kotlin("plugin.serialization") version "2.1.0"
}

group = "vip.qimono"
version = "0.0.1"

repositories {
    mavenCentral()
}

dependencies {
    implementation("io.modelcontextprotocol:kotlin-sdk-server:0.15.0")
    implementation("org.jetbrains.kotlinx:kotlinx-serialization-json:1.7.3")
    implementation("org.jetbrains.kotlinx:kotlinx-io-core:0.5.4")
}

application {
    mainClass.set("vip.qimono.fidi.mcp.FidiMcpServerKt")
}

kotlin {
    jvmToolchain(21)
}
