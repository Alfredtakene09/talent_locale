# Relie le telephone branche en USB au Firebase simule du PC, puis le demarre.
# Les donnees de l'essai sont perdues a l'arret (Ctrl+C).
$env:JAVA_HOME = "C:\Program Files\Android\Android Studio\jbr"
$env:PATH = "$env:JAVA_HOME\bin;$env:PATH"
$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
Set-Location $PSScriptRoot
& $adb reverse tcp:8080 tcp:8080
& $adb reverse tcp:9099 tcp:9099
& $adb reverse tcp:9199 tcp:9199
& .\firestore-tests\node_modules\.bin\firebase.cmd emulators:start --project demo-talents --only "auth,firestore,storage"
