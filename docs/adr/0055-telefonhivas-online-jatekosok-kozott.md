# ADR-0055: Telefonhívás online játékosok között (hívás, szöveges chat, közös X–O játék)

- **Státusz:** Elfogadva
- **Dátum:** 2026-12-24

## Kontextus
A felhasználó azt kérte, hogy a telefonnal fel lehessen hívni embereket, beszélgetni velük, chatelni és játszani
(ADR-0037, ADR-0041). Eddig a telefon csak a játékossal és a játék állapotával foglalkozott (Robi, játékok, hírek,
videók); a többjátékos hálózaton (ADR-0044, ADR-0049, ADR-0054) csak a játékosok megjelenített állapota és a
harci jelzések utaztak. A hívás egy **párbeszéd két játékos között**, ezért új üzenettípus kell.

## Döntés
- **Új üzenettípus: `{ t: 'ph', to, k, … }`** (kliens → szerver) és `{ t: 'ph', from, name, k, … }` (szerver →
  címzett). Fajták (`k`): `call` (csörgés), `accept`, `end` (letesz / elutasít / foglalt, `r` = rövid ok),
  `msg` (`text`), `game` (`g: 'start'` vagy `g: 'move'` + `c` 0–8).
- **A szerver csak továbbít és szűr** (`phoneRelay`, `cleanPhone`): a küldőnek legyen állapota (név), a címzett
  létezzen és ne a küldő legyen, ismert fajta, a szöveg `str(…, 90)` (vezérlők és `<>` ki), a lépés 0–8 egész
  szám, a csörgés és a chat legfeljebb `PH_PER_SEC` (8) / mp a küldőtől, ugyanannak a játékosnak legfeljebb egy csörgés `PH_CALL_GAP_MS` (4 mp) alatt (csörgetés ellen); a letevés, a felvétel és a játéklépés nem veszhet el a chat-korlát miatt (összesen `PH_HARD_PER_SEC` = 40 / mp). **A feladó
  nevét a szerver adja** (a fiókból / „Vendég N”), nem a kliens – így nem lehet másnak kiadni magát.
  A szerver **nem tárol** beszélgetést, és nem tartja a hívás- vagy játékállapotot.
- **A hívás- és a játékállapot a két kliensen él** (`phone.call`: `state` out / in / on, `log`, `game`). Minden
  kliens saját maga érvényesíti a másik lépését (`tttPlay`: soron lévő, üres mező, 0–8): érvénytelent eldob.
  Csak attól fogad üzenetet, akivel éppen beszél (`call.with`). Ha a másik kilép (nincs a `net.others`-ben 2 mp-nél
  tovább), a vonal megszakad. A csörgés `CALL_RING` (25 mp) után lejár.
- **A hívás a telefon appja** (`people` lista + `call` képernyő), a telefon modális marad; csörgéskor popup és
  hang jön, a `P` a hívás-képernyőt nyitja, az Esc elutasít. Az óra (`tickCall`) a telefon zárva is fut.
- **Közös játék: X–O (3×3)**, tiszta függvényekkel (`tttWinner`, `tttNew`, `tttPlay`). Egyszerre indításnál
  az alacsonyabb azonosítójú játékos marad X (determinisztikus feloldás, nincs külön egyeztetés).
- **Csak szöveg**: nincs hang- vagy videóhívás.

## Elvetett alternatívák
- **Valódi hanghívás (WebRTC / mikrofon)**: engedélyek, jelzőszerver és NAT-átjárás kell; nem illik a
  függőség nélküli szerverhez (ADR-0044).
- **Hívásállapot a szerveren**: több állapot, takarítás és hibalehetőség; a kliensek úgyis egyeztetnek, a szerver
  így állapotmentes marad (a Cloud Run példány újraindulhat).
- **Hívás NPC-kkel is**: külön, kulcsszavas (Robi-szerű) rendszer; később, külön kiadásban.

## Következmények
- A felhős szervert frissíteni kell (ADR-0046), különben a hívás nem jut át (a régi szerver az ismeretlen üzenetet eldobja).
- A telefon főképernyőjén 5 app van; további appnál a rács lefelé bővül (a `PHONE_APPS` sorrendje a gyorsgomb).
- Tesztek: a tiszta X–O és szűrő, a kliens hívás-logika kamu hálózattal, a szerver két valódi klienssel.
