# ADR-0054: Beszólás – szövegbuborék + hang, a hálózaton is

- **Státusz:** Elfogadva
- **Dátum:** 2026-12-20

## Kontextus
A felhasználó egy „beszólást” kért: a karakter feje fölött szövegbuborék (pl. „kábé hülyegyerek”),
hangeffekttel, a közeli NPC-k reagálnak rá, és a többi játékos is látja a többjátékos módban (ADR-0044).
Eddig a hálózaton **csak a játékos megjelenített állapota** utazott (helyzet, kinézet). A beszólás szövege
is a megjelenített állapot része, ezért a meglévő `netState`/`cleanState` csatornán visz, nem új
üzenettípuson.

## Döntés
- **Kliens** (game.js): `SHOUTS` (vicces szövegek, körbejárnak), `SHOUT_TIME` (buborék élettartama),
  `shout()` a `Z` billentyűre (csak `controllable()`): beállít `player.shout = { text, until, t }`,
  `shoutSound()` (Web Audio, az `audioOut`/`radio.out` úton, mint a `boom()`), és `alertPeds` (a közeli
  járókelők megijednek). `drawBubble(x, y, text)` rajzol a fej fölött (saját: `render`; másoké:
  `drawOthers`).
- **Hálózat**: a `netState` a beszólás alatt viszi a `shout` (szöveg) és `shoutT` (időbélyeg, ms) mezőt,
  utána üres/0. A `netReceive` új `shoutT`-nél a **fogadó kliensen is** lefuttatja `alertPeds`-t (a nála
  lévő NPC-k is reagálnak) – egyszer per beszólás (`shownShoutT`), nem képkockánként.
- **Szerver** (server.js, `cleanState`): a `shout`-ot a meglévő `str(…, 24)` engedi át (kiszűri a
  vezérlőket és a `<>`-t, 24 karakterre vágja → nem lehet vele hosszú/kártékony szöveget küldeni), a
  `shoutT`-ot `num(…, 0, 1e13)`. A felhős szervert ezért frissíteni kell (ADR-0046).

## Elvetett alternatívák
- **Valódi emberi hang / beszédszintézis (TTS)**: külső szolgáltatás/hangfájl kellene; a játék hangfájl
  nélküli, Web Audio-s (ADR-0026). A hang „kiabálás” jellegű effekt, a szöveg a lényeg.
- **Külön üzenettípus a `state` helyett**: a beszólás a megjelenített állapot része; a meglévő
  `netState` csatorna elég, nincs új protokoll.
- **Csak helyi (szerver nélküli) beszólás**: a felhasználó kifejezetten kérte, hogy a többi játékos is
  lássa.

## Következmények
- (+) Kis, a meglévő rendszerekbe illeszkedő funkció (hang, `alertPeds`, `netState`, `cleanState`).
- (−) A hálózaton immár a helyzeten kívül egy rövid szöveg is utazik; minden jövőbeli, hálózaton utazó
  mezőt a `cleanState`-ben kell szűrni (hossz, karakterek).
- (−) A szerver (`server.js`) változott → a felhős szervert is frissíteni kell a kiadáskor.
