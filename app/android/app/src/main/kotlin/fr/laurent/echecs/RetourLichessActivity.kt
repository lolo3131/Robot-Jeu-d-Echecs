package fr.laurent.echecs

import android.app.Activity
import android.content.Intent
import android.os.Bundle

/** Reçoit le retour de la page de connexion Lichess, puis revient à l'appli. */
class RetourLichessActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        adresse = intent?.data?.toString()
        startActivity(
            Intent(this, MainActivity::class.java)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        )
        finish()
    }

    companion object {
        var adresse: String? = null
    }
}
