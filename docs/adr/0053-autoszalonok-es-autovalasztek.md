# ADR-0053: Autószalonok az út szélén, és az autóválaszték bővítése

- **Státusz:** Elfogadva
- **Dátum:** 2026-12-12

## Kontextus
A felhasználó autószalonokat kért az út szélére, ahol gyalog, `E`-vel autót lehet venni (nem csak az
Esc-menüből), és összesen 65-féle autót. A benzinkutak (`stationFor`/`stationsIn`) és a parkolók
(`parkingLot`/`lotsIn`) analitikus, képletből számolt, út menti elhelyezés mintáját követjük. Az
autóvásárlás logikája már létezik (`buyCar`). A `CAR_MODELS` lista jelenleg 16 járművet tartalmaz, és a
mentés sorszám szerint tárolja a megvett autókat (`owned`, `activeCar`), ezért a lista csak a végén
bővíthető (append-only szabály).

## Döntés
- **Autószalon** (`dealerAt`/`dealersIn`/`nearestDealer`): a parkoló mintájára, a buszmegálló-vázakból
  (`busStopsIn`) kiindulva, determinisztikus szűréssel (a cella seedjéből ~minden 4-5. megállónál), a
  megálló **előtti** részen (a parkoló a megálló utáni részen van → nem ütköznek), a tengerből kiszűrve
  (`inSea`, ADR-0045). Gyalog a pultnál `E` → `openDealer()` (a `toggleCar`-ban a bérlés után). A
  vevő-ablak (`dealer` modális: `openDealer`/`closeDealer`/`dealerKey`/`dealerClick`/`drawDealer`) az
  összes `CAR_MODELS` autót kínálja, a meglévő **`buyCar`-t hívja** (nincs duplikált vásárlási logika),
  és a megvett autóra átül (`selectCar`). A `dealer.open` ugyanúgy bekötve a bemenet/`render`/`frame`-
  szünet listákba, mint a `shop.open`. Világrajz: `drawCarLot` (telep kirakott autókkal + tábla).
- **65-féle autó**: a bővítés **kizárólag a `CAR_MODELS` lista végére** történik, kötegelve (külön
  kiadásokban), a meglévők sorrendjének megtartásával. A teszt rögzíti a lista hosszát és az első elemek
  sorrendjét. (Ez a jelen ADR-ben rögzített elv; a konkrét autókat a kötegek adják hozzá.)

## Elvetett alternatívák
- **A szalon a `CAR_MODELS`-be, mint egy jármű**: a szalon hely, nem jármű; a parkoló-minta illik rá.
- **A lista átrendezése / betűrendbe tétele**: elbontaná a mentés sorszámait (fizetős autók elcsúsznának).
- **Mind a 48 új autó egy kiadásban**: túl nagy és kockázatos; kötegelve, tesztelve biztonságosabb.
- **Külön, szalon-specifikus vásárlási kód**: fölösleges duplikáció; a `buyCar` újrahasznosítható.

## Következmények
- (+) A pályán is lehet autót venni, a meglévő vásárlási logikával; a szalon a parkoló/kút mintáját követi.
- (+) Az autóválaszték bővíthető a mentés megsértése nélkül (append-only).
- (−) A `CAR_MODELS` jelentős bővítése több kiadást és sok új autó-adatot igényel (név, szín, méret,
  sebesség, ár) – kötegelve történik.
- (−) A szalonok és a parkolók ugyanabból a buszmegálló-vázból származnak; a szalon a megálló előtti,
  a parkoló az utáni részt foglalja – új út menti elemnél erre figyelni kell, hogy ne fedjék egymást.
