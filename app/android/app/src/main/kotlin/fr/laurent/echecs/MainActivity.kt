package fr.laurent.echecs

import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // L'écran reste allumé : une partie se joue sur le plateau, pas sur le téléphone.
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "echecs/systeme")
            .setMethodCallHandler { call, result ->
                if (call.method == "dossiers") {
                    result.success(
                        mapOf(
                            "fichiers" to filesDir.absolutePath,
                            "natif" to applicationInfo.nativeLibraryDir,
                        )
                    )
                } else {
                    result.notImplemented()
                }
            }
    }
}
