package com.monodebe.talentslocal

import android.content.Context
import android.telephony.TelephonyManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    /** Pays du réseau mobile, sinon de la SIM : aucune autorisation requise. */
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "talents_local/country")
            .setMethodCallHandler { call, result ->
                if (call.method == "version") {
                    result.success(version())
                    return@setMethodCallHandler
                }
                val phone = getSystemService(Context.TELEPHONY_SERVICE) as? TelephonyManager
                result.success(
                    phone?.networkCountryIso?.ifEmpty { null } ?: phone?.simCountryIso?.ifEmpty { null },
                )
            }
    }

    /** Numéro de version, et si l'app vient du Play Store. */
    @Suppress("DEPRECATION") // Les remplaçants exigent un Android plus récent.
    private fun version() = mapOf(
        "build" to packageManager.getPackageInfo(packageName, 0).versionCode,
        "play" to (packageManager.getInstallerPackageName(packageName) == "com.android.vending"),
    )
}
