# TubeFree për Samsung TV (Tizen)

I njëjti TubeFree si në LG: pa reklama, SponsorBlock, fshehje e Shorts, shpejtësi e mbajtur mend dhe sleep timer.
Në Samsung punon si **modul TizenBrew**. TizenBrew është launcher-i që hap YouTube TV dhe injekton skriptin tonë.

| Butoni | Funksioni |
|---|---|
| 🔴 E kuqe | Shpejtësia 1x → 2x |
| 🟢 Jeshile | Paneli i cilësimeve |
| 🟡 E verdhë | +10 sekonda |
| 🔵 Blu | Sleep timer 15 / 30 / 60 / 90 min |

## Hapi 1 – Instalo TizenBrew në TV (një herë)
Ndiq udhëzimet zyrtare te github.com/reisxd/TizenBrew. Shkurtimisht:
1. Në TV: **Apps** → shkruaj `12345` me telekomandë → ndiz **Developer mode** dhe vendos IP-në e kompjuterit → rindiz TV-në.
2. Në kompjuterin Windows: shkarko **TizenBrew Installer** nga faqja Releases e TizenBrew dhe instaloje në TV sipas udhëzimeve atje.

## Hapi 2 – Publiko modulin në npm (një herë)
TizenBrew i shkarkon modulet nga npm. Duhet Node.js dhe një llogari falas në npmjs.com:
```
cd tubefree-tizen
npm login
npm publish
```
Nëse emri `tubefree-tizen` është zënë, ndrysho `"name"` te `package.json` (p.sh. `tubefree-emriyt`).

## Hapi 3 – Shtoje në TV
1. Hap **TizenBrew** në TV.
2. Shtyp 🟢 **JESHIL** për Module Manager → **Add module** → shkruaj `tubefree-tizen`.
3. Kthehu dhe hap **TubeFree**.

## Përditësime
Ndrysho `dist/userScript.js`, rrit `"version"` te `package.json`, dhe bëj përsëri `npm publish`.
TizenBrew e merr versionin e ri vetë.
