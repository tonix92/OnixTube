# OnixTube – versioni për App Store

OnixTube luan videot me **player-in zyrtar të YouTube** dhe kërkon me **YouTube Data API**,
ndaj ndjek rregullat e Apple dhe të YouTube. Reklamat i shfaq YouTube, siç e kërkojnë kushtet e tij.

**Veçoritë:** Picture-in-Picture (edhe automatik kur del nga app-i), kërkim dhe video në trend,
ngjitje linku, radha "Up Next", të preferuarat, playlist-a, historik, shpejtësi 0.5×–2×,
sleep timer, ndarje e videos. Gjuhët: anglisht dhe shqip, sipas gjuhës së telefonit.

---

## 1. Përgatit 3 gjëra para ndërtimit

### a) Çelësi i YouTube API (falas)
1. Hap **console.cloud.google.com** → krijo një projekt të ri "OnixTube".
2. **APIs & Services → Library** → kërko **YouTube Data API v3** → **Enable**.
3. **Credentials → Create credentials → API key**.
4. Kliko çelësin → **Application restrictions: iOS apps** → shto `app.onixtube.ios`.
   Te **API restrictions** zgjidh vetëm YouTube Data API v3. Ruaj.
5. Ngjite çelësin te `OnixTube/Config.swift`, në vend të `PASTE_YOUR_YOUTUBE_API_KEY`.

⚠️ Kufiri falas është 10 000 njësi në ditë. Një kërkim kushton 100, kurse lista "Në trend" kushton 1.
Pra rreth **100 kërkime në ditë për të gjithë përdoruesit bashkë**. Kur app-i të ketë përdorues,
kërko më shumë kuotë te Google me formularin "YouTube API Services – Audit and Quota Extension".
Linket e ngjitura nuk shpenzojnë kuotë.

### b) Faqja e privatësisë (e detyrueshme për App Store)
1. Hap `docs/privacy.html` dhe vendos email-in tënd te `YOUR_EMAIL@example.com`.
2. Pasi ta ngarkosh në GitHub (hapi 2): **Settings → Pages → Branch: main, folder: /docs → Save**.
3. Faqja del te `https://EMRI-YT.github.io/OnixTube/privacy.html`. Vendose këtë adresë te
   `privacyPolicyURL` në `Config.swift`.

### c) Bundle ID
`app.onixtube.ios` është ID-ja unike e app-it. Nëse Apple thotë që është e zënë, ndryshoje
**njësoj** te `project.yml`, `codemagic.yaml` dhe te kufizimi i çelësit në Google Cloud.

---

## 2. Ngarko kodin në GitHub
1. **github.com → New repository** → `OnixTube` → **Public** (GitHub Pages falas kërkon repo publike),
   ose Private nëse ke GitHub Pro.
2. **uploading an existing file** → tërhiq brenda gjithçka nga kjo dosje → **Commit changes**.
3. Dosja `.github` shpesh nuk ngarkohet me tërheqje. Krijoje me dorë:
   **Add file → Create new file**, me emër `.github/workflows/build.yml`, dhe ngjit përmbajtjen e saj.

## 3. Provoje në iPhone-in tënd (falas)
Te skeda **Actions** ndërtohet vetë `OnixTube-ipa`. Shkarkoje dhe instaloje me **Sideloadly**,
njësoj si TubeFree. Kështu e provon gjithçka para se të paguash llogarinë e Apple.

---

## 4. Publikimi në App Store

### a) Llogaria e Apple
1. Regjistrohu te **developer.apple.com/programs** ($99 në vit).
2. Te **appstoreconnect.apple.com → Apps → + → New App**: emri **OnixTube**, gjuha kryesore English,
   Bundle ID `app.onixtube.ios` (nëse s'del në listë, krijoje te developer.apple.com → Identifiers),
   SKU `onixtube`. Nëse emri është i zënë, Apple ta thotë këtu.
3. Te **App Information** gjen **Apple ID** e app-it (një numër). Vendose te `codemagic.yaml` → `APP_STORE_APP_ID`.

### b) Codemagic (ndërton dhe nënshkruan pa Mac)
1. Te App Store Connect: **Users and Access → Integrations → App Store Connect API → +**,
   me rol **App Manager**. Shkarko skedarin `.p8` dhe ruaj **Issuer ID** dhe **Key ID**.
2. Regjistrohu te **codemagic.io** me GitHub-in dhe shto repo-n OnixTube.
3. **Team settings → Integrations → Developer Portal → Connect**: emri duhet të jetë saktësisht
   `OnixTube API Key`. Vendos Issuer ID, Key ID dhe skedarin `.p8`.
4. **Team settings → Code signing identities**:
   - **iOS certificates → Generate certificate**, lloji *Apple Distribution*.
   - **iOS provisioning profiles → Fetch profiles**, profili *App Store* për `app.onixtube.ios`
     (krijoje te developer.apple.com → Profiles nëse nuk del).
5. Te app-i në Codemagic → **Start new build** → workflow `OnixTube → App Store Connect`.
   Pas ~15 minutash build-i del te **TestFlight** në App Store Connect.

### c) Dërgoje për rishikim
Te App Store Connect, plotëso:
- **Screenshots** për iPhone 6.9" (dhe iPad 13" nëse e lë për iPad). Bëji nga simulatori
  ose nga telefoni yt me versionin e Sideloadly.
- **Description, Keywords** (p.sh. `pip,picture in picture,video player,playlist,floating`),
  **Support URL** (mund të jetë faqja e GitHub), **Privacy Policy URL**.
- **App Privacy:** "Data Not Collected". App-i yt nuk mbledh asgjë. Videot vijnë nga player-i i YouTube.
- **Age Rating:** përgjigju pyetjeve me ndershmëri. Për përmbajtje nga YouTube zakonisht del 16+ ose 18+.
- **Notes for App Review** (ngjite në anglisht):

> OnixTube is a Picture-in-Picture video player. It uses the official YouTube IFrame Player API for
> playback and the YouTube Data API v3 for search, in line with the YouTube API Services Terms. It does not
> download, modify, or block ads in YouTube content; YouTube's ads and branding are shown as provided.
> Users can save favorites and playlists locally on the device. To test: search for any video, tap it,
> then tap "PiP" or swipe home to see Picture in Picture.

Zgjidh build-in nga TestFlight dhe kliko **Submit for Review**.

---

## Rreziqet që duhet t'i dish
- Apple ndonjëherë i refuzon app-et që janë "thjesht YouTube në një tjetër pamje" (rregullat 4.2 dhe 4.3).
  Playlist-at, radha, sleep timer dhe PiP automatik janë arsyet që OnixTube të jetë ndryshe.
  Nëse refuzohet, më dërgo mesazhin e Apple dhe e përmirësojmë.
- PiP kontrollon `<video>`-n e player-it zyrtar, pa e ndryshuar player-in. Kjo është zona më e brishtë:
  nëse YouTube ndryshon diçka, mund të duhet përditësim.
- Disa video nuk lejojnë luajtje jashtë YouTube (vendim i pronarit). App-i e tregon këtë dhe kalon te tjetra.
- Mos shto bllokim reklamash ose luajtje vetëm-audio në këtë version. Kjo e nxjerr app-in nga App Store
  dhe mund të çojë në mbylljen e llogarisë. Për përdorim personal mbaje TubeFree.
