package app.onixtube.android

import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.view.ViewGroup
import android.webkit.WebView
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawingPadding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.automirrored.filled.ArrowForward
import androidx.compose.material.icons.filled.BookmarkBorder
import androidx.compose.material.icons.filled.Close
import androidx.compose.material.icons.filled.ContentPaste
import androidx.compose.material.icons.filled.Delete
import androidx.compose.material.icons.filled.Diamond
import androidx.compose.material.icons.filled.Favorite
import androidx.compose.material.icons.filled.FavoriteBorder
import androidx.compose.material.icons.filled.GridView
import androidx.compose.material.icons.filled.History
import androidx.compose.material.icons.filled.Language
import androidx.compose.material.icons.filled.Movie
import androidx.compose.material.icons.filled.MoreVert
import androidx.compose.material.icons.filled.MusicNote
import androidx.compose.material.icons.filled.PictureInPictureAlt
import androidx.compose.material.icons.filled.PlayArrow
import androidx.compose.material.icons.filled.PlayCircle
import androidx.compose.material.icons.filled.Refresh
import androidx.compose.material.icons.filled.Search
import androidx.compose.material.icons.filled.Settings
import androidx.compose.material.icons.filled.Tv
import androidx.compose.material.icons.automirrored.filled.Chat
import androidx.compose.material.icons.automirrored.filled.KeyboardArrowRight
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.NavigationBarItemDefaults
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Switch
import androidx.compose.material3.SwitchDefaults
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.TextField
import androidx.compose.material3.TextFieldDefaults
import androidx.compose.material3.darkColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.viewinterop.AndroidView

val Onix = Color(0xFFA88CFA)
private val Card = Color(0xFF151518)

data class Site(val name: String, val subtitle: Int, val url: String, val icon: ImageVector, val color: Color)

val sites = listOf(
    Site("YouTube", R.string.optimized, "https://m.youtube.com", Icons.Filled.PlayArrow, Color(0xFFED3330)),
    Site("YouTube Music", R.string.optimized, "https://music.youtube.com", Icons.Filled.MusicNote, Color(0xFFD92640)),
    Site("Dailymotion", R.string.browser, "https://www.dailymotion.com", Icons.Filled.Tv, Color(0xFF2159F2)),
    Site("Twitch", R.string.browser, "https://m.twitch.tv", Icons.AutoMirrored.Filled.Chat, Color(0xFF9145FF)),
    Site("Rumble", R.string.browser, "https://rumble.com", Icons.Filled.PlayCircle, Color(0xFF6BBA3D)),
    Site("Vimeo", R.string.browser, "https://vimeo.com/watch", Icons.Filled.Movie, Color(0xFF1AADD9)),
)

@Composable
fun OnixApp(activity: MainActivity) {
    MaterialTheme(colorScheme = darkColorScheme(primary = Onix, background = Color.Black, surface = Color.Black)) {
        Box(Modifier.fillMaxSize().background(Color.Black)) {
            when {
                activity.inPiP -> WebViewHost(activity.browser.webView, Modifier.fillMaxSize())
                activity.browserOpen -> BrowserScreen(activity)
                else -> MainTabs(activity)
            }
            activity.browser.customView?.let { view ->
                if (!activity.inPiP) {
                    AndroidView(factory = {
                        (view.parent as? ViewGroup)?.removeView(view)
                        view
                    }, modifier = Modifier.fillMaxSize().background(Color.Black))
                }
            }
        }
    }
}

@Composable
fun WebViewHost(webView: WebView, modifier: Modifier) {
    AndroidView(factory = {
        (webView.parent as? ViewGroup)?.removeView(webView)
        webView
    }, modifier = modifier)
}

// MARK: - Tab-et kryesore

@Composable
fun MainTabs(activity: MainActivity) {
    var tab by rememberSaveable { mutableStateOf(0) }
    var libraryKind by rememberSaveable { mutableStateOf<Kind?>(null) }

    Scaffold(
        containerColor = Color.Black,
        bottomBar = {
            NavigationBar(containerColor = Color(0xFF0E0E10)) {
                val colors = NavigationBarItemDefaults.colors(selectedIconColor = Onix, selectedTextColor = Onix, indicatorColor = Color(0x33A88CFA))
                NavigationBarItem(selected = tab == 0, onClick = { tab = 0; libraryKind = null },
                    icon = { Icon(Icons.Filled.GridView, null) }, label = { Text(stringResource(R.string.home)) }, colors = colors)
                NavigationBarItem(selected = tab == 1, onClick = { tab = 1 },
                    icon = { Icon(Icons.Filled.Settings, null) }, label = { Text(stringResource(R.string.settings)) }, colors = colors)
            }
        }
    ) { padding ->
        Box(Modifier.padding(padding).fillMaxSize()) {
            when {
                tab == 1 -> SettingsScreen(activity)
                libraryKind != null -> LibraryScreen(activity, libraryKind!!) { libraryKind = null }
                else -> HomeScreen(activity) { libraryKind = it }
            }
        }
    }
}

@Composable
fun HomeScreen(activity: MainActivity, openLibrary: (Kind) -> Unit) {
    var query by rememberSaveable { mutableStateOf("") }
    val context = LocalContext.current

    Column(
        Modifier.fillMaxSize().verticalScroll(rememberScrollState()).safeDrawingPadding()
            .padding(horizontal = 20.dp).padding(top = 20.dp, bottom = 24.dp),
        verticalArrangement = Arrangement.spacedBy(18.dp)
    ) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Text("OnixTube", color = Color.White, fontSize = 40.sp, fontWeight = FontWeight.Black)
            Icon(Icons.Filled.Diamond, null, tint = Onix, modifier = Modifier.size(18.dp).offset(x = 6.dp, y = (-12).dp))
        }

        // Kërko ose shkruaj adresën
        TextField(
            value = query,
            onValueChange = { query = it },
            modifier = Modifier.fillMaxWidth().border(1.dp, Color(0x14FFFFFF), RoundedCornerShape(22.dp)),
            placeholder = { Text(stringResource(R.string.search_hint)) },
            leadingIcon = { Icon(Icons.Filled.Search, null) },
            trailingIcon = {
                if (query.isEmpty()) {
                    IconButton(onClick = {
                        val text = (context.getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager)
                            .primaryClip?.getItemAt(0)?.text?.toString()
                        val url = text?.let { Links.firstUrl(it) ?: it.takeIf { t -> t.contains(".") } }?.let { Links.urlForInput(it) }
                        if (url != null) activity.openUrl(url) else activity.toast(R.string.no_link)
                    }) { Icon(Icons.Filled.ContentPaste, stringResource(R.string.paste_link)) }
                } else {
                    IconButton(onClick = { query = "" }) { Icon(Icons.Filled.Close, null) }
                }
            },
            singleLine = true,
            shape = RoundedCornerShape(22.dp),
            keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Uri, imeAction = ImeAction.Go),
            keyboardActions = KeyboardActions(onGo = {
                Links.urlForInput(query)?.let { activity.openUrl(it) }
                query = ""
            }),
            colors = TextFieldDefaults.colors(
                focusedContainerColor = Color(0x14FFFFFF), unfocusedContainerColor = Color(0x14FFFFFF),
                focusedIndicatorColor = Color.Transparent, unfocusedIndicatorColor = Color.Transparent
            )
        )

        sites.chunked(2).forEach { row ->
            Row(horizontalArrangement = Arrangement.spacedBy(14.dp)) {
                row.forEach { site -> SiteTile(site, Modifier.weight(1f)) { activity.openUrl(site.url) } }
            }
        }

        Row(
            Modifier.border(1.dp, Color(0x14FFFFFF), RoundedCornerShape(26.dp)).padding(12.dp),
            horizontalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            LibraryButton(stringResource(R.string.favorites), Icons.Filled.Favorite, Color(0xFFFF4F8B), Modifier.weight(1f)) { openLibrary(Kind.FAVORITES) }
            LibraryButton(stringResource(R.string.watch_later), Icons.Filled.BookmarkBorder, Onix, Modifier.weight(1f)) { openLibrary(Kind.WATCH_LATER) }
            LibraryButton(stringResource(R.string.history), Icons.Filled.History, Color.White, Modifier.weight(1f)) { openLibrary(Kind.HISTORY) }
        }
    }
}

@Composable
fun SiteTile(site: Site, modifier: Modifier, onClick: () -> Unit) {
    Column(
        modifier.heightIn(min = 150.dp).background(Card, RoundedCornerShape(26.dp)).clickable(onClick = onClick).padding(18.dp)
    ) {
        Row {
            Column(Modifier.weight(1f)) {
                Text(site.name, color = Color.White, fontSize = 18.sp, fontWeight = FontWeight.Bold, maxLines = 1, overflow = TextOverflow.Ellipsis)
                Text(stringResource(site.subtitle), color = Color(0xFF8E8E93), fontSize = 14.sp)
            }
            Icon(Icons.AutoMirrored.Filled.KeyboardArrowRight, null, tint = Color(0xFF8E8E93))
        }
        Spacer(Modifier.height(20.dp))
        Row {
            Spacer(Modifier.weight(1f))
            Box(Modifier.size(58.dp).background(site.color, RoundedCornerShape(16.dp)), contentAlignment = Alignment.Center) {
                Icon(site.icon, null, tint = Color.White, modifier = Modifier.size(30.dp))
            }
        }
    }
}

@Composable
fun LibraryButton(title: String, icon: ImageVector, tint: Color, modifier: Modifier, onClick: () -> Unit) {
    Column(
        modifier.background(Card, RoundedCornerShape(18.dp)).clickable(onClick = onClick).padding(vertical = 18.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.spacedBy(8.dp)
    ) {
        Icon(icon, null, tint = tint, modifier = Modifier.size(26.dp))
        Text(title, color = Color(0xDDFFFFFF), fontSize = 13.sp, maxLines = 1)
    }
}

// MARK: - Biblioteka

@Composable
fun LibraryScreen(activity: MainActivity, kind: Kind, onBack: () -> Unit) {
    val pages = activity.library.items(kind)
    val title = stringResource(when (kind) {
        Kind.FAVORITES -> R.string.favorites
        Kind.WATCH_LATER -> R.string.watch_later
        Kind.HISTORY -> R.string.history
    })
    Column(Modifier.fillMaxSize().safeDrawingPadding()) {
        Row(Modifier.fillMaxWidth().padding(8.dp), verticalAlignment = Alignment.CenterVertically) {
            IconButton(onClick = onBack) { Icon(Icons.AutoMirrored.Filled.ArrowBack, stringResource(R.string.back), tint = Color.White) }
            Text(title, color = Color.White, fontSize = 20.sp, fontWeight = FontWeight.Bold, modifier = Modifier.weight(1f))
            if (pages.isNotEmpty()) TextButton(onClick = { activity.library.clear(kind) }) { Text(stringResource(R.string.clear), color = Color(0xFFFF5A5A)) }
        }
        if (pages.isEmpty()) {
            Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                Text(stringResource(R.string.nothing_here), color = Color(0xFF8E8E93))
            }
        } else {
            LazyColumn {
                items(pages, key = { it.url }) { page ->
                    Row(
                        Modifier.fillMaxWidth().clickable { activity.openUrl(page.url) }.padding(horizontal = 16.dp, vertical = 10.dp),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Box(Modifier.size(width = 56.dp, height = 40.dp).background(Card, RoundedCornerShape(8.dp)), contentAlignment = Alignment.Center) {
                            Icon(if (page.thumbnail != null) Icons.Filled.PlayArrow else Icons.Filled.Language, null, tint = Color(0xFF8E8E93))
                        }
                        Column(Modifier.weight(1f).padding(horizontal = 12.dp)) {
                            Text(page.title, color = Color.White, fontSize = 15.sp, maxLines = 2, overflow = TextOverflow.Ellipsis)
                            Text(page.host, color = Color(0xFF8E8E93), fontSize = 12.sp, maxLines = 1)
                        }
                        IconButton(onClick = { activity.library.remove(page, kind) }) {
                            Icon(Icons.Filled.Delete, null, tint = Color(0xFF8E8E93))
                        }
                    }
                    HorizontalDivider(color = Color(0x14FFFFFF))
                }
            }
        }
    }
}

// MARK: - Shfletuesi

@Composable
fun BrowserScreen(activity: MainActivity) {
    val browser = activity.browser
    val library = activity.library
    val context = LocalContext.current
    var menuOpen by remember { mutableStateOf(false) }
    val url = browser.url

    Column(Modifier.fillMaxSize().background(Color.Black).safeDrawingPadding()) {
        Row(Modifier.fillMaxWidth().background(Color(0xFF0F0F10)).padding(horizontal = 8.dp, vertical = 6.dp), verticalAlignment = Alignment.CenterVertically) {
            IconButton(onClick = { activity.closeBrowser() }) {
                Box(Modifier.size(36.dp).background(Color(0x1AFFFFFF), CircleShape), contentAlignment = Alignment.Center) {
                    Icon(Icons.Filled.Close, stringResource(R.string.close), tint = Color.White)
                }
            }
            Column(Modifier.weight(1f).padding(horizontal = 6.dp)) {
                Text(browser.title.ifBlank { "OnixTube" }, color = Color.White, fontSize = 15.sp, fontWeight = FontWeight.SemiBold, maxLines = 1, overflow = TextOverflow.Ellipsis)
                browser.currentPage?.host?.takeIf { it.isNotBlank() }?.let { Text(it, color = Color(0xFF8E8E93), fontSize = 12.sp, maxLines = 1) }
            }
            IconButton(onClick = { browser.reload() }) { Icon(Icons.Filled.Refresh, stringResource(R.string.reload), tint = Color.White) }
        }
        if (browser.progress < 1f) {
            LinearProgressIndicator(progress = { browser.progress }, modifier = Modifier.fillMaxWidth().height(2.dp), color = Onix)
        }
        WebViewHost(browser.webView, Modifier.weight(1f).fillMaxWidth())

        Row(
            Modifier.fillMaxWidth().background(Color(0xFF0F0F10)).padding(horizontal = 12.dp, vertical = 6.dp),
            verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.SpaceBetween
        ) {
            IconButton(onClick = { browser.goBack() }, enabled = browser.canGoBack) {
                Icon(Icons.AutoMirrored.Filled.ArrowBack, stringResource(R.string.back), tint = if (browser.canGoBack) Color.White else Color(0x59FFFFFF))
            }
            IconButton(onClick = { browser.goForward() }, enabled = browser.canGoForward) {
                Icon(Icons.AutoMirrored.Filled.ArrowForward, stringResource(R.string.forward), tint = if (browser.canGoForward) Color.White else Color(0x59FFFFFF))
            }
            Row(
                Modifier.background(Onix, RoundedCornerShape(50)).clickable { activity.enterPiP() }.padding(horizontal = 18.dp, vertical = 9.dp),
                verticalAlignment = Alignment.CenterVertically
            ) {
                Icon(Icons.Filled.PictureInPictureAlt, null, tint = Color.Black, modifier = Modifier.size(20.dp))
                Spacer(Modifier.width(6.dp))
                Text(stringResource(R.string.pip), color = Color.Black, fontWeight = FontWeight.Bold)
            }
            val isFav = library.contains(url, Kind.FAVORITES)
            IconButton(onClick = {
                browser.currentPage?.let { activity.toast(if (library.toggle(it, Kind.FAVORITES)) R.string.added_favorites else R.string.removed_favorites) }
            }) {
                Icon(if (isFav) Icons.Filled.Favorite else Icons.Filled.FavoriteBorder, stringResource(R.string.favorite), tint = if (isFav) Color(0xFFFF4F8B) else Color.White)
            }
            Box {
                IconButton(onClick = { menuOpen = true }) { Icon(Icons.Filled.MoreVert, stringResource(R.string.more), tint = Color.White) }
                DropdownMenu(expanded = menuOpen, onDismissRequest = { menuOpen = false }) {
                    val inLater = library.contains(url, Kind.WATCH_LATER)
                    DropdownMenuItem(text = { Text(stringResource(if (inLater) R.string.remove_watch_later else R.string.add_watch_later)) }, onClick = {
                        menuOpen = false
                        browser.currentPage?.let { activity.toast(if (library.toggle(it, Kind.WATCH_LATER)) R.string.added_watch_later else R.string.removed_watch_later) }
                    })
                    if (url != null) {
                        DropdownMenuItem(text = { Text(stringResource(R.string.share)) }, onClick = {
                            menuOpen = false
                            context.startActivity(Intent.createChooser(Intent(Intent.ACTION_SEND).setType("text/plain").putExtra(Intent.EXTRA_TEXT, url), null))
                        })
                        DropdownMenuItem(text = { Text(stringResource(R.string.copy_link)) }, onClick = {
                            menuOpen = false
                            (context.getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager).setPrimaryClip(ClipData.newPlainText("url", url))
                            activity.toast(R.string.link_copied)
                        })
                        DropdownMenuItem(text = { Text(stringResource(R.string.open_in_browser)) }, onClick = {
                            menuOpen = false
                            try { context.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url))) } catch (_: Exception) {}
                        })
                    }
                }
            }
        }
    }
}

// MARK: - Cilësimet

@Composable
fun SettingsScreen(activity: MainActivity) {
    val prefs = activity.prefs
    val context = LocalContext.current
    var autoPiP by remember { mutableStateOf(prefs.autoPiP) }
    var adblock by remember { mutableStateOf(prefs.adblock) }
    var sponsor by remember { mutableStateOf(prefs.sponsorblock) }
    var shorts by remember { mutableStateOf(prefs.hideShorts) }
    var background by remember { mutableStateOf(prefs.backgroundPlay) }
    val version = remember {
        try { context.packageManager.getPackageInfo(context.packageName, 0).versionName } catch (_: Exception) { "1.0" }
    }

    Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()).safeDrawingPadding().padding(20.dp), verticalArrangement = Arrangement.spacedBy(14.dp)) {
        Text(stringResource(R.string.settings), color = Color.White, fontSize = 32.sp, fontWeight = FontWeight.Bold)

        SettingsCard {
            ToggleRow(stringResource(R.string.auto_pip), autoPiP) { autoPiP = it; prefs.autoPiP = it; activity.updatePiPParams() }
        }
        Text(stringResource(R.string.auto_pip_footer), color = Color(0xFF8E8E93), fontSize = 13.sp)

        if (!BuildConfig.PLAY_STORE) {
        Text("YouTube", color = Color(0xFF8E8E93), fontSize = 13.sp)
        SettingsCard {
            ToggleRow(stringResource(R.string.block_ads), adblock) { adblock = it; prefs.adblock = it; activity.browser.applySettings() }
            ToggleRow(stringResource(R.string.sponsorblock), sponsor) { sponsor = it; prefs.sponsorblock = it; activity.browser.applySettings() }
            ToggleRow(stringResource(R.string.hide_shorts), shorts) { shorts = it; prefs.hideShorts = it; activity.browser.applySettings() }
            ToggleRow(stringResource(R.string.background_play), background) { background = it; prefs.backgroundPlay = it; activity.browser.applySettings() }
        }
        Text(stringResource(R.string.changes_reload), color = Color(0xFF8E8E93), fontSize = 13.sp)
        }

        SettingsCard {
            Text(stringResource(R.string.clear_history), color = Color(0xFFFF5A5A),
                modifier = Modifier.fillMaxWidth().clickable { activity.library.clear(Kind.HISTORY) }.padding(16.dp))
        }
        Text(stringResource(R.string.stored_locally), color = Color(0xFF8E8E93), fontSize = 13.sp)

        Text(stringResource(R.string.about), color = Color(0xFF8E8E93), fontSize = 13.sp)
        SettingsCard {
            Row(Modifier.padding(16.dp)) {
                Text(stringResource(R.string.version), color = Color.White, modifier = Modifier.weight(1f))
                Text(version ?: "", color = Color(0xFF8E8E93))
            }
            LinkRow(stringResource(R.string.privacy_policy), "https://tonix92.github.io/OnixTube/privacy.html")
            LinkRow(stringResource(R.string.support), "https://tonix92.github.io/OnixTube/")
        }
        Text(stringResource(R.string.disclaimer), color = Color(0xFF8E8E93), fontSize = 12.sp)
    }
}

@Composable
fun SettingsCard(content: @Composable () -> Unit) {
    Column(Modifier.fillMaxWidth().background(Card, RoundedCornerShape(16.dp))) { content() }
}

@Composable
fun ToggleRow(title: String, checked: Boolean, onChange: (Boolean) -> Unit) {
    Row(Modifier.fillMaxWidth().clickable { onChange(!checked) }.padding(horizontal = 16.dp, vertical = 8.dp), verticalAlignment = Alignment.CenterVertically) {
        Text(title, color = Color.White, modifier = Modifier.weight(1f))
        Switch(checked = checked, onCheckedChange = onChange, colors = SwitchDefaults.colors(checkedTrackColor = Onix))
    }
}

@Composable
fun LinkRow(title: String, url: String) {
    val context = LocalContext.current
    Text(title, color = Onix, modifier = Modifier.fillMaxWidth().clickable {
        try { context.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url))) } catch (_: Exception) {}
    }.padding(16.dp))
}
