package fr.laurent.echecs

import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.Locale

class MainActivity : FlutterActivity() {
    private var voix: TextToSpeech? = null

    // Annonce du coup du robot : répond quand la phrase a été dite.
    private fun dire(texte: String, langue: String, result: MethodChannel.Result) {
        fun parler(v: TextToSpeech) {
            v.language = Locale.forLanguageTag(langue)
            v.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
                override fun onStart(id: String?) {}

                override fun onDone(id: String?) {
                    runOnUiThread { result.success(true) }
                }

                @Deprecated("Deprecated in Java")
                override fun onError(id: String?) {
                    runOnUiThread { result.success(false) }
                }
            })
            if (v.speak(texte, TextToSpeech.QUEUE_FLUSH, null, "coup") != TextToSpeech.SUCCESS) result.success(false)
        }

        voix?.let {
            parler(it)
            return
        }
        var nouvelle: TextToSpeech? = null
        nouvelle = TextToSpeech(applicationContext) { etat ->
            val v = nouvelle
            if (etat == TextToSpeech.SUCCESS && v != null) {
                voix = v
                parler(v)
            } else {
                result.success(false)
            }
        }
    }

    override fun onDestroy() {
        voix?.shutdown()
        super.onDestroy()
    }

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
                            // Jamais sauvegardé ni transféré vers un autre téléphone : accès Lichess.
                            "prive" to noBackupFilesDir.absolutePath,
                        )
                    )
                } else if (call.method == "ouvrirPage") {
                    try {
                        startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(call.argument<String>("adresse"))))
                        result.success(true)
                    } catch (e: ActivityNotFoundException) {
                        result.success(false)
                    }
                } else if (call.method == "retour") {
                    result.success(RetourLichessActivity.adresse)
                    RetourLichessActivity.adresse = null
                } else if (call.method == "dire") {
                    dire(call.argument<String>("texte") ?: "", call.argument<String>("langue") ?: "fr-FR", result)
                } else {
                    result.notImplemented()
                }
            }
    }
}
