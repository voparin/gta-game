# Sivatagi GTA – fejlesztési útmutató

Felülnézetes, GTA-szerű böngészős játék. Tiszta HTML + JavaScript (Canvas 2D), nincs build lépés és nincs függőség.

- Repó: https://github.com/voparin/gta-game (nyilvános)
- Élő játék: https://voparin.github.io/gta-game/

## Felépítés

| Fájl | Szerep |
|---|---|
| `index.html` | betölti a canvas-t és a `game.js`-t |
| `game.js` | a teljes játék: világ, karakter, autó, nappal/éjszaka, fények, HUD |
| `server.js` | többjátékos szerver (ADR-0044): kiszolgálja a játékot, `/ws` – a játékosok helyzete; függőség nélkül |
| `Dockerfile`, `.gcloudignore` | a szerver a Google Cloud Runon (ADR-0046): projekt `sivatagi-gta`, régió `europe-west1`, alvó üzemmód (min 0, max 1 példány); a `NET_SERVER` (game.js) a felhős cím. Kiadáskor a felhőt is frissítsd: `gcloud run deploy sivatagi-gta --source . --region europe-west1 --project sivatagi-gta --quiet` |
| `tests/server.test.js` | a szerver tesztje két valódi WebSocket-klienssel (Node 22) |
| `tests/smoke.test.js` | füstteszt kamu böngészőkörnyezetben (Node, függőség nélkül) |
| `.github/workflows/deploy.yml` | CI: teszt, majd publikálás GitHub Pages-re |
| `CHANGELOG.md` | változásnapló, verziónként |
| `docs/ATVITEL.md`, `scripts/setup.sh` | új gépre költözés: a Claude-nak szóló útmutató és az ellenőrző szkript (`bash scripts/setup.sh`) |
| `docs/adr/` | architekturális döntések naplója (ADR), lásd lent |

Fontos állandók a `game.js` elején: `WORLD` (pályaméret, a régi 10 000 px-es pálya 30-szoros területe), `CHUNK`, `ROAD_SPACING`, `HALF_CYCLE` (30 perc nappal / 30 perc éjszaka), `FADE` (alkonyat hossza).

Felépítés a `game.js`-en belül:
- **Világ chunkokban**: a pálya 1000×1000 px-es darabokból áll (`getChunk`), amelyek menet közben, determinisztikusan generálódnak (akadályok, villanyoszlopok, dűnék). Ütközésnél és rajzolásnál mindig csak a közeli chunkokat nézd (`chunksAround`, `chunksIn`) – soha ne járd be az egész világot.
- **Tenger** (ADR-0045): `inSea(x, y, pad)` / `inWater` (víz és nem híd) tiszta függvények, `seaRadius`, `SEA_X/Y/R`; a generálók (házak, kutak, megállók, troli, ló, állomás, kaktusz, dűne) szűrnek – a sorsolás UTÁN, hogy a többi változatlan maradjon; az utak hidakon kelnek át (`drawBridges`). Új generált dolgot a vízből szűrj ki. Cápák: `sharks`, `updateSharks` (csak `inWater` pontokra lép; az úszó játékost üldözi: `playerSwimming`), `hurtShark`; tesztben `sharksEnabled` kikapcsolható (a halakat is: `fish`, `spawnFishSchool`, `updateFish`).
- **Utak**: rácsban, `ROAD_SPACING` távolságra (`nearestRoad`, `onRoad`, `roadsIn`).
- **Autók**: egy közös fizika (`updateCarPhysics`) a játékos és az AI autók számára; az AI a `aiCarInput`-ban dönt (sáv követése, kereszteződésben fordulás).
- **Szereplők**: `npcs` (gyalogos / csöves), `aiCars`, `bullets`; a játékostól messze lévőket a `spawnAround` eltünteti, a közelben újakat hoz létre.
- **Időjárás**: `storm` (homokvihar), napszak: `nightAmount`.
- **Benzinkutak**: `stationFor(i, j)` kereszteződésenként determinisztikusan; `stationsIn`, `nearPump`, `nearestStation`. Benzin: `car.fuel`, `updateFuel`.
- **Előrehaladás**: `progress` (pénz, XP, megvett autók, rekordok – localStorage), `earn()` minden jutalomhoz, `levelOf`. Küldetés: `mission`, `updateMission`; drift-kombó: `drift`, `updateDrift`; autóbolt: `buyCar`.
- **Végtelen pálya** (ADR-0019): nincs `WORLD` határ; „egész pályás” keresés helyett mindig korlátos sugarú keresés (pl. `nearestStation`).
- **Versenyek** (ADR-0020): `race` állapot, `planRace`, `startRace`, `updateRace`, `racerInput`; versenyzők az `aiCars`-ban `racer` jelzővel.
- **Buszok** (ADR-0021): `busStopsIn` (analitikus megállók), `spawnCityBus` (`citybus` jelző), `player.riding` (utas), `BUS_FARE`; menetrend (ADR-0027): `busSchedule`, `dispatchBus`, `BUS_INTERVAL`, `BUS_LEAD`. A zöld busz (`BUS`) csak a játékosé.
- **Trolibusz** (ADR-0043): `trolleyRoad(R)` (minden 3. vízszintes út), `trolleyStopsIn`, `nearestTrolleyStop`, `spawnTrolley` (`citybus` + `trolley` jelző: a saját megállóinál áll meg, nem fordul), `dispatchTrolley` / `trolleySchedule` (`TROLLEY_INTERVAL`), `TROLLEY_FARE` ($3), `drawTrolleyWires`, `drawTrolleyStop`.
- **Parkolók, bérlés** (ADR-0022): `parkingLot`, `lotsIn`, `rentCar`, `RENT_PRICE`, `rentedLots`; zászló: `HU_FLAG`. Bérléskor a `car` veszi fel a `RENTAL_MODEL`-t (nincs második játékosautó).
- **Házak**: `housesIn` (analitikus, 420 px-enként, nincs a kereszteződések/kutak 650 px-es körzetében és a parkolóknál), ütközés: téglalap-akadály (`rect`, ADR-0023, `pushOutOfRect`, `OB_REACH`), `insideHouse`.
- **Tornádó** (ADR-0024): `tornado`, `spawnTornado`, `updateTornado`; lerombolt házak: `destroyedHouses` (az egyetlen kivétel a változatlan chunk-tartalom alól). Tesztben a `tornadoEnabled` kikapcsolható.
- **Házak belseje** (ADR-0025): `player.inHouse`, `doorOf`, `furnitureOf`, `updateInterior`, `drawInterior`. Új világszintű rendszernél döntsd el, hat-e a házban lévő játékosra.
- **Rádió** (ADR-0026): `radio`, `makeSong(seed)`, `startRadio`, `stopRadio`, `updateRadio` (Web Audio, előre ütemezve); tesztben kamu `AudioContext` számolja a hangokat.
- **Kocsmák, részegség**: a ház `pub` jelzője (a sorsolás a ház tulajdonságai UTÁN, hogy a meglévők ne változzanak), `PUB_FURNITURE`, `atBar`, `buyDrink`, `player.drunk` (0–100, `DRUNK_DECAY`), `drunkK()`, `passOut`/`wakeUp`, ittas vezetés `DRUNK_DRIVE` felett.
- **Iskola**: a ház `school` jelzője (`schoolRoll`, a bolt sorsolása után), `SCHOOL_FURNITURE`, `atBlackboard`, `school` ablak (matekóra), `makeQuestion(r)` tiszta függvény, `answerQuestion` / `resolveAnswer`, `LESSON_LEN`, `ANSWER_PAY`, `LESSON_BONUS`. Gonosz tanár: `player.inHouse.teacher`, `updateTeacher` (Shift-es rohanásra üldöz, elkapva `RUN_FINE` + kidobás), `tickSchool` (a `frame`-ből, a modális ablak alatt is: `QUESTION_TIME`), `WRONG_FINE`, `fine()` (sosem megy mínuszba).
- **Étterem, autószerelő**: a ház `restaurant` / `mechanic` jelzője (`restaurantRoll`, `mechanicRoll`). A bolt, az étterem és a szerelő közös pult-ablak: `STORES`, `storeKind`, `shop.items`; hatások mezőkkel (`heal`, `sober`) vagy id szerint. Szerelő (ADR-0031): `progress.tuning` / `progress.paint` modell-indexenként, `applyCarModel` alkalmazza (`TUNE_SPEED`, `TUNE_ACCEL`, `PAINTS` – csak a végén bővíthető), `MECHANIC_REACH`.
- **Tévé**: `tv` (modális), `atTv`, `TV_CHANNELS`, `drawTv` (menet közben rajzolt műsor, `tv.t`).
- **Alex**: járókelő `alex` jelzővel (`ALEX_CHANCE`, `ALEX_LOOK`), `nearestAlex`, `talkToAlex` (E).
- **Bicikli**: `CAR_MODELS` elem `type: 'bike'`, `fuelUse: 0` (ezért `??` és nem `||`), `drawBike`.
- **Profilok** (ADR-0047): szerver: `accounts(store)` (`register` / `login` / `resume` / `save`, scrypt, HMAC-jegy), `firestoreStore` (Cloud Run, REST) / `fileStore` (helyben, `data/`); kliens: `account` (modális profil-ablak, `accountKey` / `accountClick` / `drawAccount`), `applyProfile`, `netSaveSoon` / `netSaveNow` (a `saveProgress` hívja), `progress.skin`, `logout` (Esc menü, L).
- **Google-belépés** (ADR-0048): kliens: `GOOGLE_CLIENT_ID`, `loadGoogle` (csak `googleAllowed()` címen), `syncGoogleButton` (DOM-gomb a vászon fölött, `account.gRect`), `googleCredential`, `account.mode === 'gname'` (játékbeli név); szerver: `googleVerifier` (RS256, `aud`, `iss`, `exp`; tesztben kamu kulccsal), `accounts.google` (`gsub_<sub>` → profil), `auth_need`.
- **Súgó** (F1): `help` (modális), `HELP_PAGES` (oldalak: [billentyű, leírás] párok), `toggleHelp`, `helpKey`, `helpClick`, `drawHelp`. Új irányítás / funkció esetén a `HELP_PAGES`-t is bővítsd.
- **Játékos a játékos ellen** (ADR-0049): kliens: `pvpShot` (golyó), `pvpBlast` (bomba / rakéta), `pvpReceive` (kapott találat), `PVP_*`; szerver: `combatHit` / `combatFrag` (`HIT_RANGE`, `HIT_MAX`, `HIT_PER_SEC`); üzenetek: `hit`, `frag`.
- **Beszólás** (ADR-0054): `SHOUTS`, `SHOUT_TIME`, `shout` (`Z`, `player.shout`), `shoutSound` (Web Audio), `drawBubble`; `alertPeds` a közeli NPC-kre; a `netState` viszi a `shout`/`shoutT` mezőt, a `netReceive` a fogadónál is `alertPeds` (egyszer), `drawOthers` rajzolja a buborékot; a szerver `cleanState`-je `str(…,24)`-gyel engedi át.
- **Aktív játékosok** (Tab nyomva): `onlinePlayers` (tiszta lista a `net.others`-ből), `drawPlayerList`, `drawOnlineCount`; nem modális, a játék megy tovább.
- **Többjátékos mód** (ADR-0044): `net` (`ws`, `id`, `online`, `others`), `netConnect` (csak saját szerverről, a GitHub Pages-en nem), `netReceive`, `netState`, `updateNet` (küldés `NET_SEND`-enként, interpoláció), `drawOthers`. Csak a játékosok helyzete utazik; a világ képletből egyezik.
- **Fegyvertár** (ADR-0042): `WEAPONS`, `arsenal` (`sel`, `ammo`, `regen`, `latch`), `cycleWeapon` (G / görgő), `fireWeapon` (az `updatePlayerShooting` hívja), `updateArsenal` (újratöltés, `nukeDevices` visszaszámlálás → `nuke`), rakétavető: `bullets[].rocket` → `explode`; saját bombázó: `callOwnPlane` (J, `planes[].own`).
- **Saját sereg** (ADR-0036): `side: 'P'` a `soldiers`-ben, `callArmy` (a háború `ARMY_JOIN` körzetében, egyszer), `spawnArmySoldier`; a háborús lövedék (`from: 'war' + oldal`) minden más oldalt talál, `P` nem sebzi a játékost / polgárt; a játékos lövése és bombája a `P`-t kíméli.
- **Felhőkarcoló** (ADR-0039): ház-típus `hs.sky` (`skyRoll`, `floors`), `downtown(x, y)`, `drawSkyTop` (parallaxis, a cars után), `nearestDoor` kiszűri, a repülő nekirepülve `planeCrash`.
- **Repülők** (ADR-0038): `planes` (leparkolt gépek), `bombers` (AI), `airBombs`, `mountPlane` / `leavePlane` / `playerPlaneExit`, `updatePlane` (`car.plane`, nem autófizika), `dropAirBomb` (B; fegyverek: bomba / ballisztikus rakéta / atombomba, V váltja: `cyclePlaneWeapon`), `sendBomber`, `updateAirforce` (a `missiles` és `airBombs` is itt halad); a körözésnek csak 2 szintje van (`raiseWanted` max. 2); a `car`-t cserélő rendszer, mint a ló (`car.planeSnap`). Új, a `car`-t cserélő funkciónál a lovat és a repülőt is kezeld.
- **Telefon-appok** (ADR-0041): `phone.app` (`home` / `chat` / `games` / `snake` / `flappy` / `videos` / `news`), `PHONE_APPS`, `openApp`, `phoneBack`, `phoneClick` (kattintás a `phone.hits`-re), tiszta játéklépések (`snakeStep`, `flappyStep`, véletlen-forrással), `recordScore` (`progress.phoneScores`), `drawTvScreen` (a tévé és a videók közös rajza), `newsLog` / `addNews` (a játék eseményei – új esemény: `addNews(...)` a helyén), `newsLive`.
- **Telefonhívás** (ADR-0055): `phone.call` (`state` out / in / on, `log`, `game`), `phonePeers`, `startCall` / `acceptCall` / `hangUp` / `sendCallMsg` / `startGame` / `playCell`, `phoneReceive` (a `netReceive` `ph` üzenete), `tickCall` (a `frame`-ből, zárt telefonnál is), X–O: `tttWinner` / `tttNew` / `tttPlay`; szerver: `phoneRelay` / `cleanPhone` (`PH_PER_SEC`), állapotmentes továbbító. NPC-ismerősök (ADR-0056): `NPC_CONTACTS`, `startNpcCall` (`phone.call.npc`, `with: null`), `npcChatReply` (tiszta, kulcsszavas), `tttAi` (X–O ellenfél), a `tickCall` NPC-ága (`pick` / `reply` / `npcMove`); a `callSend` NPC-nél nem küld hálózatra. Új telefonos funkciónál a `HELP_PAGES`-t is bővítsd.
- **Eldobható telefon** (ADR-0040): `dropPhone` (O) / `pickUpPhone` (E), `progress.droppedPhones` (mentett, max. `DROPPED_PHONE_MAX`), `progress.phoneCracked` (repedt: `crackText`, javítás a telefonboltban), `drawDroppedPhone`.
- **Telefon, Robi** (ADR-0037): ház `phoneShop` (`phoneRoll`), `PHONE_ITEMS`, `progress.phone` (0/1/2), `phone` (modális, P), `robiReply(raw)` (tiszta: `{ text, pin?, taxi? }`), `tickPhone` (a mellékhatásokat hajtja végre), `phoneKey` (gépelés `e.key`-vel). Nem valódi MI: kulcsszavas, a játék állapotát ismeri.
- **Háború** (ADR-0036): `war` (csatatér), `soldiers` / `fallen`, `updateWar`, `startWar` / `endWar`, `shell(x, y, spare)` (gránát, tanklövedék), `spawnSoldier(side, dist, tank)` (a tankok is a `soldiers`-ben, `tank: true`), `warShells`, `missiles` (`launchMissile` / `missileImpact`, ballisztikus rakéta), `occupation` + `garrison` (megszállás a háború után: `startOccupation`, `updateOccupation`), `nuke` (atombomba a háború végén: `craters`, `nukeFx`, `destroyHouse`), `killSoldier`; a katonák lövedéke a `bullets`-ben `warA` / `warB` jelzővel (`updateBullets`). Tesztben `warsEnabled` kikapcsolható.
- **Élő város** (ADR-0035): AI autók: `c.fuel`, `updateAiFuel`, `ai.pit` (behajtás a kúthoz az `aiCarInput`-ban), `AI_REFUEL_BELOW`. Gyalogosok: `pickErrand` (tiszta), `p.errand`, `indoor` lista (a bent lévők nincsenek az `npcs`-ben!), `updateIndoor`, `houseService`. Tesztben `errandsEnabled` kikapcsolható.
- **Vonatok** (ADR-0034): `trainPose(k, dir, i, t)` tiszta függvény (a vonat helye képletből, `clock + trainShift`; minden állomásra `TRAIN_PERIOD` = 30 mp-enként ér vonat), `getTrain` (tartós objektum, `train: true`, a busz `player.riding` ágát használja), `trainsIn`, `railStopsIn`, `onPlatform`, `nextTrainIn`, `nearestBoardableTrain` (a `nearestBoardableBus` része), `updateTrains` (elgázolás), `drawRail`. `TRAIN_FARE` = $4.
- **Űrlények** (ADR-0033): `aliens` lista, `alienClock` (`ALIEN_INTERVAL`), `updateAliens`, `startAbduction` → `player.abduct` → `player.moon` (Hold-börtön, `updateMoon`, `drawMoon`); a `controllable()` ezek alatt hamis. Szökés: `nearEscape`, `enterHorror`, `updateHorror` / `drawHorror` (külön aréna, saját lövedékek), `leaveMoon`. Tesztben `aliensEnabled` kikapcsolható.
- **Hajók, úszás, süllyedés** (ADR-0051): `BOAT_MODEL`, `boatsIn`/`nearestBoat`/`mountBoat`/`leaveBoat` (a ló mintájára, `car.boat`/`boatSnap`), `updateBoat` (vízen gyors), `drawBoat`; autó-süllyedés a `updateCarPhysics` végén (`sinkT`/`SINK_TIME` → `wreckCar`, a játékos kiúszik); úszás-időkorlát `player.swimT`/`SWIM_TIME` az `updatePlayer`-ben (fulladás → `respawn`), HUD-csík. Új, a `car`-t cserélő funkciónál a hajót is kezeld (ló/repülő/hajó).
- **Autólopás, közelharc** (ADR-0052): `nearestAiCar`/`stealCar` (az AI autó átvétele a `car`-ba `rental:true`-val, a sofőr menekülő gyalogos, nincs körözés), `toggleCar`-ban a saját autó beszállása után; `punch`/`PUNCH_REACH`/`PUNCH_CD` (`C`, csak `npcs`-re, `player.punchT` újratöltés).
- **Lovak** (ADR-0032): `horsesIn` (cellánként, képletből), `usedHorses`, `droppedHorses`, `mountHorse` / `leaveHorse` (a `car` pillanatképe: `horseSnap`; `car.horse`), `HORSE_MODEL` (`type: 'horse'`, `fuelUse: 0`, `rental: true`), `drawHorse`. Új, a `car`-t cserélő rendszernél figyelj a lóra.
- **Csomagtartó** (ADR-0050): `progress.trunks[modellindex] = [{id,n}]`, `sanitizeTrunks`; `STORABLE`, `TRUNK_SLOTS`, `trunkOf`/`trunkAdd`/`trunkTake`/`trunkFullFor`; közös hatás `applyItem` (a `buyItem` is ezt hívja). Elérés: `atCarTrunk`/`carRear` (saját autó hátulja, 26 px), ablak: `trunk`/`openTrunk`/`drawTrunk`. Boltban a 🧳 gomb: `buyItem(i, roll, toTrunk=true)`.
- **Bolt**: a ház `shop` jelzője (`shopRoll`, a meglévő sorsolások után), `SHOP_ITEMS`, `shop` ablak, `atShopCounter`, `buyItem` (`shopBlocker`: felesleges vásárlást nem enged), sorsjegy: `lotteryPrize(roll)` tiszta függvény.
- **Bank, gyár**: a ház `bank` / `factory` jelzője (`bankRoll`, `factoryRoll` – a meglévő sorsolások után). Bank (ADR-0028): `bank` ablak, `takeLoan`, `repayLoan`, `progress.debt`, automatikus törlesztés az `earn()`-ben. Gyár: `newFactory`, `updateFactory`, `factoryAction` (Space), fizetés `FACTORY_WAGE` / `WAGE_PERIOD`, ha abban a percben dolgozott.
- **Autószalonok** (ADR-0053): `dealerAt`/`dealersIn`/`nearestDealer` (a parkoló mintájára, a megálló ELŐTTI részen, determinisztikus ~1/4 szűrés, `inSea` kiszűrve), `dealer` modális (`openDealer`/`dealerKey`/`dealerClick`/`drawDealer`), a `buyCar`-t hívja; világrajz `drawCarLot`. Az autóválaszték CSAK a `CAR_MODELS` VÉGÉRE bővíthető (append-only).
- **Taxi** (ADR-0029): `taxi` (`taxicab` jelző az `aiCars`-ban), `callTaxi` (X), `taxiInput`, `taxiDestinations`, `startTrip`, `taxiTrip` (rövid elsötétítés, utána a célnál), `TAXI_FARE`.
- **Térkép** (ADR-0030): `mapView` (M), `poisIn` (képletből: kutak, gyárak, bankok, kocsmák), `mapClick` → `progress.pins` (max `PIN_MAX`, mentett), `radarPois` (gyorsítótárazott), `drawBigMap`; új helytípus: `POI_TYPES` + `poisIn`.
- **Bomba**: `bombs`, `bombInv` (max `BOMB_MAX`, `BOMB_REGEN` mp-enként +1), `dropBomb`, `explode` (autó roncs, NPC, `destroyHouse(hs, üzenet)`, játékos sebzése), `updateBombs`, `drawBombs`.
- **Csövesek** (`homeless` NPC): `homelessSpot`, `donate` (modális ablak, mint a menü), `DONATE_MIN`–`DONATE_MAX`; az összeg a `progress.donated`-ben.
- **Rendőrség**: `wanted` (körözési szint), `updateWanted` (gyorshajtás `SPEED_LIMIT` felett, lerázás, letartóztatás), `policeInput` (üldözés). A rendőrautók az `aiCars`-ban vannak `police`/`chasing` jelzővel. Tesztben a `policeEnabled` kikapcsolható.
- Tesztekben a `spawnEnabled`, `policeEnabled`, `missionsEnabled`, `racesEnabled` és `tornadoEnabled` kikapcsolható, hogy determinisztikus legyen a futás; a teszt szereplőit a játékos közelében, akadálymentes helyen (az úton) helyezd el. Ne írj olyan tesztet, ami véletlen szóráson vagy időzítési szerencsén múlik. A homokvihar a tesztben ki van kapcsolva (`storm.timer = 1e9`), mert a szél minden járművet sodor. Ha egy hely vagy döntés helyességét kell ellenőrizni, ne véletlen szimulációval teszteld, hanem emeld ki tiszta függvénybe (pl. `homelessSpot`), és azt teszteld.

## Architekturális döntések (ADR)

Minden architekturális döntést a `docs/adr/` mappában naplózunk. A meglévők listája: [docs/adr/README.md](docs/adr/README.md).
**Mielőtt a kódban egy meglévő döntéssel ellentétes irányba mennél, olvasd el a vonatkozó ADR-t.**

Mi számít architekturális döntésnek (ilyenkor ADR kell):
- technológia, könyvtár, fájlszerkezet, build vagy futtatási mód megválasztása vagy cseréje
- adatszerkezet, állapotkezelés, mentés formátuma (pl. `progress` mezők jelentése)
- világgenerálás, koordináták, mértékegységek, időkezelés
- közös rendszerek kialakítása (fizika, AI, spawnolás, fények, rendőrség, jutalmak)
- teszt-, CI-, publikálási vagy verziózási folyamat
- olyan termék- vagy tervezési elv, ami a későbbi fejlesztéseket korlátozza

Nem kell ADR: hangolás és beállítás (pl. sebességkorlát értéke, árak), szöveg, apró hibajavítás, új funkció, ami a meglévő döntéseket követi.

Szabályok:
1. Másold a `docs/adr/template.md`-t a következő sorszámmal (`NNNN-rovid-cim.md`), töltsd ki magyarul: Kontextus, Döntés, Elvetett alternatívák, Következmények.
2. Vedd fel a `docs/adr/README.md` táblázatába.
3. Elfogadott ADR tartalmát **nem írjuk át**. Ha egy döntés megváltozik, új ADR készül, a régi státusza pedig `Felváltva: [ADR-XXXX](…)` lesz (a táblázatban is).
4. Az ADR ugyanabban a commitban kerüljön a repóba, mint a döntést megvalósító kód.
5. Ha a felhasználó egy irányt kér, de félbehagyatja (pl. elkezdett, majd leállított átalakítás), és nem került kódba, nem kell ADR.

## Szokásos fejlesztési flow

1. **Megértés** – olvasd el az érintett részt a `game.js`-ben, mielőtt módosítasz. Kövesd a meglévő stílust (magyar kommentek, rövid függvények, `ctx.save()/restore()` párok).
2. **Fejlesztés** – kis, egy célú változtatások. Új funkció esetén bővítsd a `tests/smoke.test.js`-t is egy `check(...)` sorral, ami az új viselkedést ellenőrzi. Ha a változás architekturális döntést tartalmaz, írd meg hozzá az ADR-t (lásd fent).
3. **Ellenőrzés helyben** – kötelező, mielőtt bármit publikálsz:
   ```bash
   node --check game.js && node tests/smoke.test.js && node --check server.js && node tests/server.test.js
   ```
   Csak akkor „működik”, ha mindkettő 0-s kilépési kóddal fut le és minden sor `✓`.
4. **Kódátnézés (code review)** – minden kiadás előtt nézd át a saját változtatásodat (`git diff`) a `code-review` skill-lel (vagy egy független reviewer subagenttel), legalább ezekre: logikai hibák, határesetek (0, üres, nagyon nagy érték, NaN), elfelejtett régi kódhívások, teljesítmény (soha ne járd be az egész világot, ADR-0006), meglévő ADR-ek megsértése. A megerősített hibákat javítsd, és írj rájuk tesztet; utána újra a 3. lépés.
5. **Refaktorálás** – ha a kódátnézés vagy a fejlesztés közben ismétlődő, túl hosszú vagy nehezen érthető kód derül ki, refaktoráld (lásd lent a „Refaktorálás” szakaszt).
6. **Kipróbálás** – `open index.html`, hogy a felhasználó a böngészőben is lássa.
7. **Verzióléptetés** – minden kiadás előtt:
   - új funkció → a középső szám nő (0.8.0 → 0.9.0); hibajavítás / beállítás → az utolsó (0.8.0 → 0.8.1)
   - írd át a `VERSION` állandót a `game.js` elején, és tegyél a `CHANGELOG.md` tetejére egy új bejegyzést (verzió, dátum, változások magyarul)
   - a teszt ellenőrzi, hogy a kettő egyezik
8. **Publikálás (automatikus)** – ha a 3. és 4. lépés sikeres, kérdezés nélkül:
   ```bash
   git add -A
   git commit -m "v<verzió>: <rövid, magyar leírás a változásról>"
   git tag v<verzió>
   git push && git push origin v<verzió>
   ```
   A push után a GitHub Actions újra lefuttatja a tesztet, és csak siker esetén teszi ki a játékot a GitHub Pages-re. Ellenőrizd az eredményt:
   ```bash
   gh run watch --exit-status $(gh run list --limit 1 --json databaseId --jq '.[0].databaseId')
   ```
   Ha a CI elbukik, javítsd és pushold újra – ne hagyd piros állapotban.
9. **Jelentés** – írd meg a felhasználónak magyarul: mi változott, mit talált a kódátnézés és mit javítottál, az új verziószám, a tesztek eredménye, és az élő link.

## Refaktorálás

- A refaktorálás **nem változtat a játék viselkedésén**: előtte és utána is minden tesztnek zöldnek kell lennie, és nem írhatsz át meglévő `check(...)` elvárást azért, hogy átmenjen.
- Külön commitban (és külön verzióban, JAVÍTÁS szám) legyen, ne keverd új funkcióval – így ha valami elromlik, könnyű visszakeresni.
- Tipikus esetek: ismétlődő kód közös függvénybe (pl. sáv/járda koordináták, billentyű-bemenet), mágikus számok elnevezett állandóba, túl hosszú függvény szétbontása, halott kód törlése.
- Ha a refaktorálás szerkezeti döntés (pl. a `game.js` több fájlra bontása, ADR-0002), előbb ADR kell.
- Nagyobb refaktorálás után a kódátnézést is futtasd újra.

## Szabályok

- **Új autót (`CAR_MODELS`) és szkint (`SKINS`) csak a lista végére szabad felvenni**, a meglévők sorrendjét tilos megváltoztatni: a mentés sorszám szerint tárolja őket (`progress.owned`, `activeCar`, `ownedSkins`), átsorolásnál a régi mentések rossz (akár fizetős) elemet kapnának. A teszt rögzíti a sorrendet; új elemnél a tesztben a listát a végén bővítsd.

- Ha a helyi teszt elbukik, **nem szabad** commitolni vagy pusholni – előbb javítsd.
- Csak a `main` ágra dolgozunk; force push tilos.
- A `.claude/` mappa helyi beállítás, nem kerül a repóba (`.gitignore`).
- Git-identitás repó-szinten be van állítva (`voparin`, GitHub noreply e-mail) – ne módosítsd.
- A felhasználóval magyarul kommunikálj, egyszerűen, szakzsargon nélkül.
