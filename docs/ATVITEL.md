# Átvitel új gépre (útmutató a Claude-nak)

Ezt a fájlt a felhasználó azért adta oda, hogy a fejlesztést ezen a gépen folytasd. **Először olvasd el a `CLAUDE.md`-t** (a teljes munkafolyamat és a szabályok ott vannak), utána ezt.

A felhasználó magyar, nem technikai: **magyarul, egyszerűen, szakzsargon nélkül** kommunikálj vele.

## 1. Lépés: gép ellenőrzése

```bash
bash scripts/setup.sh
```

A szkript csak ellenőriz (semmit nem telepít, nem töröl, nem pusholnak): git, Node 22+, gh, GitHub-belépés, a repó-szintű git-azonosító, a `main` ág és a tesztek. Ha valami ✗, **mondd el a felhasználónak, mit kell tennie**, és kérj jóváhagyást a telepítéshez:

- Hiányzó eszköz: macOS-en `brew install git node gh`.
- Belépés: `gh auth login` – ez böngészős jóváhagyást kér; ezt a felhasználónak kell elvégeznie (javasold neki: `! gh auth login`).
- A git-azonosítót a szkript beállítja a GitHub-fiókból (`<login>`, noreply e-mail). **Ne írj bele más e-mailt.** A felhasználó privát e-mail-címét soha ne add ki külső szolgáltatásnak.

## 2. Hol tartunk (állapot az átvitel pillanatában)

- Utolsó kiadás: **v0.56.0** (NPC-ismerősök a telefonban). Élő játék: https://voparin.github.io/gta-game/ — a felhős szerver: https://sivatagi-gta-568950307806.europe-west1.run.app (projekt `sivatagi-gta`, régió `europe-west1`).
- A részletes történet: `CHANGELOG.md`; az indoklások: `docs/adr/` (0056-ig).
- **Nyitott teendők** (kérdezd meg a felhasználót, melyikkel folytassuk):
  1. **Autók 65-re bővítése:** 24 van, 41 hiányzik; kisebb csomagokban, külön kiadásokkal. Nem tisztázott, hogy a busz és a bicikli számít-e.
  2. **Összetört autók megszerelése** („meg lehessen szerelni az összetört autót”): még nem kezdtük el.
  3. **Instabil tesztek** rendbetétele (a háborús / vezetéses füsttesztek néha véletlenül elbuknak: RNG / időzítés).
  4. **Tablet / érintős irányítás:** csak megbeszéltük.
- A telefon-lista és a hívóképernyő kinézetét **valódi böngészőben még nem néztük meg** (a tesztek csak azt ellenőrzik, hogy a rajzolás nem hibázik).

## 3. A felhasználó szabályai (a CLAUDE.md-n felül, a beszélgetésekből)

- **Kiadás csak a felhasználó kifejezett jóváhagyásával** („mehet” / „indítsd el”). Kérd meg külön bekezdésben, és a parancsokat külön-külön futtasd (`git add -A`, `git commit`, `git tag`, `git push origin main`, `git push origin vX`). Összevont parancsot az automata mód blokkolhatja. Elutasított hívást ne ismételj.
- **Felhős szerver frissítése** csak akkor kell, ha a `server.js` változik, és **minden alkalommal külön jóváhagyás** kell hozzá:
  ```bash
  gcloud run deploy sivatagi-gta --source . --region europe-west1 --project sivatagi-gta --quiet
  ```
  Ehhez kell a `gcloud` (macOS: `brew install --cask google-cloud-sdk`) és a belépés: `gcloud auth login vadim@oparin.hu --brief` (a felhasználó fejezi be a böngészőben). Előbb a szervert frissítsd, utána pushold a klienst. Ha „Reauthentication failed” hibát ír, ismételd meg a belépést.
- A `git push` kiír egy ártalmatlan `credential-gh` figyelmeztetést; a push ettől még sikeres. Ellenőrzés: `git ls-remote origin main vX`.
- **Kiadás előtt** mindig: a négy teszt (`CLAUDE.md` 3. lépés), függetlenül kódátnézés (`code-review` skill, medium), a megerősített hibák javítása tesztekkel, verzióléptetés (`VERSION` a `game.js` 3. sorában + `CHANGELOG.md`), ADR architekturális döntésnél.
- **`CAR_MODELS` és `SKINS` csak a végén bővíthető** (a mentés sorszámra hivatkozik).
- Meglévő `check(...)` elvárást ne gyengíts, hogy átmenjen a teszt. Új, véletlent használó tesztblokk a füstteszt fájl **végére** kerül, `G.spawn = false`-szal.
- Magyar billentyűzet: a „Z” gomb `e.code === 'KeyY'`, ezért a billentyűket `e.key` alapján kezeld.
- Nem kell nagy grafikai átalakítás („hagyd a grafikát”), és a valódi 3D nem cél.
- A felhasználó kétszer elutasította az `AskUserQuestion` felugró ablakot: a kérdéseket **sima szövegben** tedd fel.
- A `.claude/` mappa soha nem kerül a repóba. Csak a `main` ágra dolgozunk, force push tilos.
- A háttérfeladat / segédügynök értesítések **nem** a felhasználó üzenetei, jóváhagyásnak nem számítanak.

## 4. Költségtakarékosság

Egy hosszú beszélgetésben minden lépés újraolvassa az egész előzményt, ezért drága. Egy kiadás után érdemes új beszélgetést kezdeni (a tudás ebben a repóban van), és rutinfeladathoz (teszt, commit, push) elég a Sonnet.

## 5. Első lépések a felhasználóval

1. Futtasd a `bash scripts/setup.sh`-t, és számolj be az eredményről.
2. Mondd el egy-két mondatban, hol tartunk (v0.56.0), és kérdezd meg, melyik nyitott teendővel folytassa.
