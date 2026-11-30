# Switches the Flutter-generated release build from the debug key to the Play upload key
# (android/key.properties is written by the workflow from repo secrets).
p = "android/app/build.gradle.kts"
s = open(p).read()
head = (
    "import java.util.Properties\n"
    "import java.io.FileInputStream\n\n"
    "val keystoreProperties = Properties().apply { load(FileInputStream(rootProject.file(\"key.properties\"))) }\n\n"
)
sign = """    signingConfigs {
        create("release") {
            storeFile = file(keystoreProperties["storeFile"] as String)
            storePassword = keystoreProperties["storePassword"] as String
            keyAlias = keystoreProperties["keyAlias"] as String
            keyPassword = keystoreProperties["keyPassword"] as String
        }
    }

    buildTypes {"""
debug = 'signingConfig = signingConfigs.getByName("debug")'
assert debug in s and "    buildTypes {" in s, "Flutter template changed - update this script"
import re
# Must match the package registered in Play Console
s, n = re.subn(r'applicationId = "[^"]+"', 'applicationId = "com.almarefa.carmaintenance"', s)
assert n == 1, "applicationId line not found"
s = head + s.replace("    buildTypes {", sign, 1).replace(debug, 'signingConfig = signingConfigs.getByName("release")')
open(p, "w").write(s)
print("release build now signed with the upload key")
