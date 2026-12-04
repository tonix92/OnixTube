package app.onixtube.android

import android.content.Context
import android.net.Uri
import androidx.compose.runtime.mutableStateListOf
import org.json.JSONArray
import org.json.JSONObject

data class SavedPage(val url: String, val title: String, val date: Long = System.currentTimeMillis()) {
    val host: String
        get() = (Uri.parse(url).host ?: "").removePrefix("www.").removePrefix("m.")

    /** Fotoja e videos për linket e YouTube. */
    val thumbnail: String?
        get() = Links.videoId(url)?.let { "https://i.ytimg.com/vi/$it/mqdefault.jpg" }
}

enum class Kind { FAVORITES, WATCH_LATER, HISTORY }

/** Të preferuarat, "Shiko më vonë" dhe historiku – të ruajtura vetëm në pajisje. */
class Library(context: Context) {
    private val prefs = context.getSharedPreferences("library", Context.MODE_PRIVATE)
    private val lists = Kind.values().associateWith { mutableStateListOf<SavedPage>() }

    init {
        for (kind in Kind.values()) lists.getValue(kind).addAll(load(kind))
    }

    fun items(kind: Kind): List<SavedPage> = lists.getValue(kind)

    fun contains(url: String?, kind: Kind): Boolean = url != null && items(kind).any { it.url == url }

    /** Shton ose heq. Kthen true nëse u shtua. */
    fun toggle(page: SavedPage, kind: Kind): Boolean {
        val list = lists.getValue(kind)
        val i = list.indexOfFirst { it.url == page.url }
        val added = if (i >= 0) { list.removeAt(i); false } else { list.add(0, page.copy(date = System.currentTimeMillis())); true }
        save(kind)
        return added
    }

    fun remove(page: SavedPage, kind: Kind) {
        lists.getValue(kind).removeAll { it.url == page.url }
        save(kind)
    }

    fun clear(kind: Kind) {
        lists.getValue(kind).clear()
        save(kind)
    }

    fun addToHistory(page: SavedPage) {
        if (!page.url.startsWith("http") || page.title.isBlank()) return
        val list = lists.getValue(Kind.HISTORY)
        if (list.isNotEmpty() && list[0].url == page.url) {
            if (list[0].title != page.title) { list[0] = list[0].copy(title = page.title); save(Kind.HISTORY) }
            return
        }
        list.removeAll { it.url == page.url }
        list.add(0, page)
        while (list.size > 300) list.removeAt(list.size - 1)
        save(Kind.HISTORY)
    }

    private fun load(kind: Kind): List<SavedPage> {
        val raw = prefs.getString(kind.name, null) ?: return emptyList()
        return try {
            val arr = JSONArray(raw)
            (0 until arr.length()).map {
                val o = arr.getJSONObject(it)
                SavedPage(o.getString("url"), o.optString("title"), o.optLong("date"))
            }
        } catch (e: Exception) { emptyList() }
    }

    private fun save(kind: Kind) {
        val arr = JSONArray()
        for (p in items(kind)) arr.put(JSONObject().put("url", p.url).put("title", p.title).put("date", p.date))
        prefs.edit().putString(kind.name, arr.toString()).apply()
    }
}

object Links {
    private val idRegex = Regex("^[A-Za-z0-9_-]{11}$")

    fun videoId(text: String): String? {
        val uri = try { Uri.parse(text.trim()) } catch (e: Exception) { return null }
        val host = uri.host?.lowercase() ?: return null
        val parts = uri.pathSegments ?: emptyList()
        val candidate = when {
            host.endsWith("youtu.be") -> parts.firstOrNull()
            host.endsWith("youtube.com") -> uri.getQueryParameter("v")
                ?: if (parts.size >= 2 && parts[0] in listOf("shorts", "embed", "live", "v")) parts[1] else null
            else -> null
        }
        return candidate?.takeIf { idRegex.matches(it) }
    }

    /** Teksti i shkruar → adresë e drejtpërdrejtë ose kërkim në YouTube. */
    fun urlForInput(input: String): String? {
        val text = input.trim()
        if (text.isEmpty()) return null
        if (!text.contains(" ") && text.contains(".")) {
            val withScheme = if (text.startsWith("http://", true) || text.startsWith("https://", true)) text else "https://$text"
            if (Uri.parse(withScheme).host != null) return withScheme
        }
        return "https://m.youtube.com/results?search_query=" + Uri.encode(text)
    }

    /** Gjen linkun e parë në një tekst të ndarë (p.sh. "Shiko këtë: https://youtu.be/…"). */
    fun firstUrl(text: String): String? = Regex("https?://\\S+").find(text)?.value
}
