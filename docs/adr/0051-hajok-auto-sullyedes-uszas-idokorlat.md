# ADR-0051: Hajók, autó elsüllyedése, úszás-időkorlát

- **Státusz:** Elfogadva
- **Dátum:** 2026-11-28

## Kontextus
A tenger már létezett (ADR-0045): `inSea`/`inWater`, `SEA_X/Y/R`, cápák/halak, hidak. A felhasználó
három dolgot kért a tengerhez: (1) **hajók**, amikre fel lehet szállni és hajózni; (2) **az autó
süllyedjen el**, ha a mély vízbe hajtasz; (3) **úszás-időkorlát** – a vízben csak 1–3 percig bír a
játékos. Volt már egy `car`-t cserélő jármű-minta (ló: `car.horse`/`horseSnap`, repülő: `car.plane`).

## Döntés
- **Hajó mint `car`-cserélő jármű** (a ló mintájára): `BOAT_MODEL` (`type: 'boat'`, nem a `CAR_MODELS`-ben,
  így nincs mentett sorszáma), `boatsIn(xa,ya,xb,yb)` determinikus, part menti elhelyezés (csak `inWater`,
  `inSea(x,y,-260)` kizárva, hogy a partról elérhető legyen), `usedBoats`/`droppedBoats`,
  `mountBoat`/`leaveBoat` (a `car` pillanatképe: `boatSnap`; `car.boat = true`). Mozgás: `updateBoat` –
  a vízen gyors, szárazföldön alig (a `updateHorse` kormányzás-mintája, fordított víz/part szorzóval).
  Kiszállás a part felé (`toggleCar` a tenger közepétől kifelé keres szárazföldet). Rajz: `drawBoat`.
- **Autó elsüllyedése:** a `updateCarPhysics` végén, ha egy **igazi autó** a mély vízben van
  (`inWater` és `inSea(c.x,c.y,-120)`), `c.sinkT` nő; `SINK_TIME` (2,5 mp) után `wreckCar` roncsol, és ha
  a játékos benne ült, kiteszi a vízbe úszni. A hídon (`onRoad` → `inWater` hamis) nincs süllyedés.
- **Úszás-időkorlát:** `player.swimT` az `updatePlayer`-ben a vízben nő, a parton gyorsan csökken;
  `SWIM_TIME` (150 mp) felett a játékos elfullad (`damagePlayer(1000)` → a meglévő `respawn`). HUD:
  úszás-csík (az utolsó negyedben piros).
- **A `car`-t cserélő rendszerek** mostantól a hajót is kezelik: `respawn` (`leaveBoat(false)`),
  menüváltás (`selectCar` és a `!car.horse && !car.plane && !car.boat` guard), elrablás
  (`startAbduction`), `wreckable` (a hajó nem igazi autó, nem törik össze), `trunkCapable` (a hajó
  `rental:true`, így eleve nincs csomagtartója).

## Elvetett alternatívák
- **Hajó a `CAR_MODELS`-ben:** elbontaná az append-only mentés-sorszámot; a ló/repülő is külön modell.
- **Külön jármű-slot a hajónak:** fölösleges; a meglévő `car`-csere minta elég.
- **A tenger azonnali halál süllyedés nélkül:** a kért „elsüllyedés” fokozatos; az azonnali halál kevésbé
  élethű és igazságtalan.

## Következmények
- (+) Új tengeri játékmód (hajózás), élethű süllyedés és úszás-kockázat, a meglévő mintákba illeszkedve.
- (−) Minden új, `car`-t cserélő funkciónál immár **négy** járművet kell kezelni (autó, ló, repülő, hajó).
- (−) A hajóval a szárazföldre felhúzva lassan araszolhatsz; szándékosan nehézkes, hogy a hajó a vízhez
  kössön.
