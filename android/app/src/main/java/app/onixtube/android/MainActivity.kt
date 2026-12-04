package app.onixtube.android

import android.app.PictureInPictureParams
import android.content.Intent
import android.content.res.Configuration
import android.os.Build
import android.os.Bundle
import android.util.Rational
import android.widget.Toast
import androidx.activity.ComponentActivity
import androidx.activity.OnBackPressedCallback
import androidx.activity.compose.setContent
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue

class MainActivity : ComponentActivity() {
    lateinit var library: Library
    lateinit var prefs: Prefs
    lateinit var browser: Browser

    var browserOpen by mutableStateOf(false)
    var inPiP by mutableStateOf(false)

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        library = Library(this)
        prefs = Prefs(this)
        browser = Browser(this, library, prefs)
        browser.onPlayingChanged = { updatePiPParams() }

        setContent { OnixApp(this) }

        onBackPressedDispatcher.addCallback(this, object : OnBackPressedCallback(true) {
            override fun handleOnBackPressed() {
                when {
                    browser.customView != null -> browser.exitCustomView()
                    browserOpen && browser.canGoBack -> browser.goBack()
                    browserOpen -> closeBrowser()
                    else -> {
                        isEnabled = false
                        onBackPressedDispatcher.onBackPressed()
                        isEnabled = true
                    }
                }
            }
        })

        handleIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        handleIntent(intent)
    }

    /** Linket e ndara ose të hapura me OnixTube. */
    private fun handleIntent(intent: Intent?) {
        intent ?: return
        val link = when (intent.action) {
            Intent.ACTION_SEND -> intent.getStringExtra(Intent.EXTRA_TEXT)?.let { Links.firstUrl(it) ?: it }
            Intent.ACTION_VIEW -> intent.dataString
            else -> null
        } ?: return
        Links.urlForInput(link)?.let { openUrl(it) }
    }

    fun openUrl(url: String) {
        browserOpen = true
        browser.open(url)
    }

    fun closeBrowser() {
        browser.exitCustomView()
        browser.pause()
        browserOpen = false
    }

    fun toast(resId: Int) = Toast.makeText(this, resId, Toast.LENGTH_SHORT).show()

    // MARK: - Picture in Picture

    private fun pipParams(): PictureInPictureParams {
        val b = PictureInPictureParams.Builder().setAspectRatio(Rational(16, 9))
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            b.setAutoEnterEnabled(prefs.autoPiP && browserOpen && browser.isPlaying)
            b.setSeamlessResizeEnabled(false)
        }
        return b.build()
    }

    fun updatePiPParams() {
        try { setPictureInPictureParams(pipParams()) } catch (_: Exception) {}
    }

    /** Butoni PiP. */
    fun enterPiP() {
        browser.preparePiP { ok ->
            if (ok) {
                try { enterPictureInPictureMode(pipParams()) } catch (_: Exception) {}
            } else {
                toast(R.string.play_video_first)
            }
        }
    }

    /** Android 8–11: PiP automatik kur shtyp Home ndërsa luhet videoja. */
    override fun onUserLeaveHint() {
        super.onUserLeaveHint()
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S && prefs.autoPiP && browserOpen && browser.isPlaying) {
            enterPiP()
        }
    }

    override fun onPictureInPictureModeChanged(isInPictureInPictureMode: Boolean, newConfig: Configuration) {
        super.onPictureInPictureModeChanged(isInPictureInPictureMode, newConfig)
        inPiP = isInPictureInPictureMode
        if (isInPictureInPictureMode) browser.preparePiP { } else browser.restoreFromPiP()
    }
}
