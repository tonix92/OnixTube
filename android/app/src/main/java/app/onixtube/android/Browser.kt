package app.onixtube.android

import android.annotation.SuppressLint
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Color
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.view.View
import android.webkit.CookieManager
import android.webkit.JavascriptInterface
import android.webkit.WebChromeClient
import android.webkit.WebResourceRequest
import android.webkit.WebSettings
import android.webkit.WebView
import android.webkit.WebViewClient
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.webkit.ScriptHandler
import androidx.webkit.WebViewCompat
import androidx.webkit.WebViewFeature
import org.json.JSONObject

/**
 * Shfletuesi i brendshëm (një WebView i vetëm për gjithë app-in), me bllokuesin e reklamave,
 * SponsorBlock dhe ndihmësin për PiP.
 */
@SuppressLint("SetJavaScriptEnabled")
class Browser(private val context: Context, private val library: Library, private val prefs: Prefs) {
    val webView: WebView = WebView(context)

    var title by mutableStateOf("")
        private set
    var url by mutableStateOf<String?>(null)
        private set
    var canGoBack by mutableStateOf(false)
        private set
    var canGoForward by mutableStateOf(false)
        private set
    var progress by mutableFloatStateOf(1f)
        private set
    var isPlaying by mutableStateOf(false)
        private set
    /** Pamja e plotë e videos (butoni fullscreen i faqes). */
    var customView by mutableStateOf<View?>(null)
        private set
    private var customViewCallback: WebChromeClient.CustomViewCallback? = null

    /** Thirret kur ndryshon gjendja e luajtjes (për PiP automatik). */
    var onPlayingChanged: (Boolean) -> Unit = {}

    private val main = Handler(Looper.getMainLooper())
    private val scriptHandlers = mutableListOf<ScriptHandler>()
    private val adblockJs by lazy { context.assets.open("adblock.js").bufferedReader().use { it.readText() } }
    private val bridgeJs by lazy { context.assets.open("bridge.js").bufferedReader().use { it.readText() } }

    private val youtubeOrigins = setOf(
        "https://m.youtube.com", "https://www.youtube.com", "https://youtube.com", "https://music.youtube.com"
    )

    val currentPage: SavedPage?
        get() = url?.let { SavedPage(it, title.ifBlank { Uri.parse(it).host ?: it }) }

    init {
        webView.setBackgroundColor(Color.BLACK)
        with(webView.settings) {
            javaScriptEnabled = true
            domStorageEnabled = true
            mediaPlaybackRequiresUserGesture = false
            loadWithOverviewMode = true
            useWideViewPort = true
            setSupportMultipleWindows(false)
            mixedContentMode = WebSettings.MIXED_CONTENT_COMPATIBILITY_MODE
            // Hiq "; wv" që faqet (p.sh. hyrja me Google) ta trajtojnë si Chrome.
            userAgentString = userAgentString.replace("; wv)", ")")
        }
        CookieManager.getInstance().setAcceptCookie(true)
        CookieManager.getInstance().setAcceptThirdPartyCookies(webView, true)

        webView.addJavascriptInterface(object {
            @JavascriptInterface
            fun playing(state: Boolean) {
                main.post {
                    if (isPlaying != state) {
                        isPlaying = state
                        onPlayingChanged(state)
                    }
                }
            }
        }, "OnixBridge")

        webView.webViewClient = object : WebViewClient() {
            override fun shouldOverrideUrlLoading(view: WebView, request: WebResourceRequest): Boolean {
                val scheme = request.url.scheme?.lowercase() ?: return false
                if (scheme == "http" || scheme == "https") return false
                // Linket "hap në app-in YouTube" (intent://, vnd.youtube://) injorohen; mailto/tel hapen jashtë.
                if (scheme == "mailto" || scheme == "tel") {
                    try { context.startActivity(Intent(Intent.ACTION_VIEW, request.url).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)) } catch (_: Exception) {}
                }
                return true
            }

            override fun onPageStarted(view: WebView, url: String, favicon: Bitmap?) {
                if (!WebViewFeature.isFeatureSupported(WebViewFeature.DOCUMENT_START_SCRIPT)) injectFallback(url)
                updateNav()
            }

            override fun onPageFinished(view: WebView, url: String) {
                if (!WebViewFeature.isFeatureSupported(WebViewFeature.DOCUMENT_START_SCRIPT)) injectFallback(url)
                updateNav()
            }

            override fun doUpdateVisitedHistory(view: WebView, url: String, isReload: Boolean) {
                this@Browser.url = url
                updateNav()
            }
        }

        webView.webChromeClient = object : WebChromeClient() {
            override fun onReceivedTitle(view: WebView, t: String?) {
                title = t ?: ""
                currentPage?.let { if (title.isNotBlank()) library.addToHistory(it) }
            }

            override fun onProgressChanged(view: WebView, newProgress: Int) {
                progress = newProgress / 100f
            }

            override fun onShowCustomView(view: View, callback: CustomViewCallback) {
                customView = view
                customViewCallback = callback
            }

            override fun onHideCustomView() {
                customView = null
                customViewCallback = null
            }
        }

        installScripts()
    }

    // MARK: - Skriptet

    private fun configJs(): String {
        val cfg = JSONObject()
            .put("adblock", prefs.adblock)
            .put("sponsorblock", prefs.sponsorblock)
            .put("hideShorts", prefs.hideShorts)
            .put("backgroundPlay", prefs.backgroundPlay)
            .put("sb_sponsor", true).put("sb_selfpromo", true).put("sb_interaction", true)
            .put("sb_intro", false).put("sb_outro", false).put("sb_music_offtopic", false)
            .put("speed", 1)
        return "window.__tubefreeCfg = $cfg;"
    }

    private fun installScripts() {
        if (!WebViewFeature.isFeatureSupported(WebViewFeature.DOCUMENT_START_SCRIPT)) return
        scriptHandlers.forEach { it.remove() }
        scriptHandlers.clear()
        if (!BuildConfig.PLAY_STORE) {
            scriptHandlers += WebViewCompat.addDocumentStartJavaScript(webView, configJs() + "\n" + adblockJs, youtubeOrigins)
        }
        scriptHandlers += WebViewCompat.addDocumentStartJavaScript(webView, bridgeJs, setOf("*"))
    }

    /** Për WebView të vjetra pa skripte "document start". */
    private fun injectFallback(pageUrl: String) {
        val host = Uri.parse(pageUrl).host ?: ""
        if (!BuildConfig.PLAY_STORE && host.endsWith("youtube.com")) webView.evaluateJavascript(configJs() + "\n" + adblockJs, null)
        webView.evaluateJavascript(bridgeJs, null)
    }

    fun applySettings() {
        installScripts()
        if (url != null) webView.reload()
    }

    // MARK: - Navigimi

    fun open(target: String) {
        if (webView.url != target) webView.loadUrl(target)
    }

    fun goBack() { if (webView.canGoBack()) webView.goBack() }
    fun goForward() { if (webView.canGoForward()) webView.goForward() }
    fun reload() = webView.reload()

    private fun updateNav() {
        canGoBack = webView.canGoBack()
        canGoForward = webView.canGoForward()
        url = webView.url
    }

    fun exitCustomView() {
        customViewCallback?.onCustomViewHidden()
        customView = null
        customViewCallback = null
    }

    // MARK: - PiP

    fun preparePiP(result: (Boolean) -> Unit) {
        webView.evaluateJavascript("window.__onixEnterPiP ? window.__onixEnterPiP() : false") { r -> result(r == "true") }
    }

    fun restoreFromPiP() {
        webView.evaluateJavascript("window.__onixExitPiP && window.__onixExitPiP()", null)
    }

    fun pause() {
        webView.evaluateJavascript("window.__onixPause && window.__onixPause()", null)
    }
}

/** Cilësimet, të ruajtura në SharedPreferences. */
class Prefs(context: Context) {
    private val p = context.getSharedPreferences("settings", Context.MODE_PRIVATE)
    var autoPiP: Boolean
        get() = p.getBoolean("autoPiP", true)
        set(v) = p.edit().putBoolean("autoPiP", v).apply()
    var adblock: Boolean
        get() = p.getBoolean("adblock", true)
        set(v) = p.edit().putBoolean("adblock", v).apply()
    var sponsorblock: Boolean
        get() = p.getBoolean("sponsorblock", true)
        set(v) = p.edit().putBoolean("sponsorblock", v).apply()
    var hideShorts: Boolean
        get() = p.getBoolean("hideShorts", false)
        set(v) = p.edit().putBoolean("hideShorts", v).apply()
    var backgroundPlay: Boolean
        get() = p.getBoolean("backgroundPlay", true)
        set(v) = p.edit().putBoolean("backgroundPlay", v).apply()
}
