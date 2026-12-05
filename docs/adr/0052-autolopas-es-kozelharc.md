# ADR-0052: Autólopás és közelharc (ütés)

- **Státusz:** Elfogadva
- **Dátum:** 2026-12-05

## Kontextus
A felhasználó autólopást kért (gyalog egy AI autóhoz menve `E`-vel kirántani a sofőrt és elhajtani,
**következmény nélkül**), és közelharcot (egy ütés gomb, hogy fegyver nélkül is lehessen embert leütni).
A játéknak egy saját autója van (`car`), amit a ló/hajó/repülő átmenetileg cserél (ADR-0032/0038/0051); az
AI autók az `aiCars`-ban vannak; a gyalogosok az `npcs`-ben, haláluk `killNpc`.

## Döntés
- **Autólopás** (`nearestAiCar` + `stealCar`, `E` a `toggleCar`-ból a saját autó beszállása UTÁN): az AI
  autó „átvétele” a meglévő egyautós `car`-ba – a `car` felveszi a lopott autó kinézetét/paramétereit
  (`color/len/wid/r/accel/maxRoad/maxSand/sandDrag/fuelUse/type/x/y/angle/vx/vy/fuel`), `car.rental = true`
  (mint a bérautó: nem a megvett autóid egyike, halálkor a `respawn` a sajátot hozza vissza, az Esc-menü
  `selectCar`-ral választható a saját). A lopott autó kikerül az `aiCars`-ból, a **sofőr** menekülő
  gyalogossá válik (`spawnNpc('ped', …)`, `flee` beállítva). **Nincs körözés** (a kérés szerint a
  `raiseWanted`-et nem hívjuk). `interactionPrompt`: „🚗 E: autólopás”.
- **Közelharc** (`punch`, `C` billentyű): csak gyalog és `controllable()` alatt; `player.punchT`
  (`PUNCH_CD`) újratöltéssel – amíg fut, nem lehet újra ütni. A játékos **előtt** (a `player.angle`
  irányában, `PUNCH_REACH` sugárban) a legközelebbi, nem halott `npcs`-gyalogost üti meg (`killNpc`,
  az NPC-k egy életűek). Csak gyalogosra hat (cápa/űrlény/katona nem). Rajz: rövid ököl-kinyúlás.

## Elvetett alternatívák
- **Második autó-slot** a lopott autóhoz: fölösleges; a meglévő `car`-csere minta (rental) elég, és az
  egyautós modell így sértetlen marad.
- **A lopott autó a `CAR_MODELS`-be**: elbontaná az append-only mentés-sorszámot; a rental mintát követjük.
- **Körözés autólopásért**: a felhasználó kifejezetten következmény nélkülit kért.
- **A közelharc a katonákra is**: a háború külön rendszer; a közelharc a városi gyalogosokra korlátozódik.

## Következmények
- (+) Autólopás és közelharc a meglévő rendszerekbe illeszkedve (rental-minta, `killNpc`), kis felülettel.
- (−) A lopott autó, mint a bérautó, halálkor elveszik (a saját autód jön vissza) – ez szándékos.
- (−) A közelharc a `C`-re kerül; új, gyalogos közeli NPC-támadás, amit a jövőbeli NPC-életerőnél (ha
  egynél több életű lesz) a `punch`-ban is kezelni kell.
