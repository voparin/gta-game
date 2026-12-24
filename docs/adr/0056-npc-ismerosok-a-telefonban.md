# ADR-0056: NPC-ismerősök a telefonban (hívás, chat, X–O a gép ellen)

- **Státusz:** Elfogadva
- **Dátum:** 2026-12-24

## Kontextus
A felhasználó azt kérte, hogy az NPC-kkel is lehessen telefonálni és chatelni (az ADR-0055 az online játékosok közti
hívást adta). A játék nagy része hálózat nélkül (GitHub Pages, egyjátékos mód) fut, ezért az NPC-hívásnak
nem szabad a szerverre támaszkodnia.

## Döntés
- **Fix ismerőslista** (`NPC_CONTACTS`: Mama, Alex, Taxis Laci, Pista őrmester, Béla a bankár), nem a világban
  járkáló konkrét járókelők: a Hívás app „Ismerősök” lapján számgombbal (1–5) vagy kattintással hívhatók, bármikor, bárhol.
  A világ járókelőinek nincs azonosítójuk / telefonszámuk; egy lista egyszerű, tesztelhető és determinisztikus.
- **Ugyanaz a `phone.call` állapot és hívás-képernyő**, mint az online hívásnál (ADR-0055), `npc` mezővel és
  `with: null`-lal. A hálózati küldő függvények NPC-nél nem küldenek (`callSend`), a `tickCall` külön ágon viszi az NPC-t:
  felveszi (`pick`), késleltetve válaszol (`reply`), lép (`npcMove`). Nincs lejáró csörgés és nincs „vonal megszakadt” ellenőrzés.
- **Válaszok: kulcsszavas, tiszta függvény** (`npcChatReply(who, raw, rand)`, mint a `robiReply`, ADR-0037): közös
  köszönés / búcsú, ismerősönként szerep (Mama az életed miatt aggódik, Laci taxit hív `callTaxi`, Pista a körözésről,
  Béla a pénzedről tájékoztat), egyébként a saját mondataiból válaszol (Alexé az `ALEX_LINES`). Nem MI.
- **X–O az NPC ellen**: `tttAi` tiszta függvény (nyer, blokkol, közép, sarok, oldal). Nem tévedhetetlen, de
  determinisztikus és tesztelhető; a lépés kis késéssel jön, hogy ne tűnjön azonnalinak.
- A Hívás app két lapra oszlik (←→ vagy kattintás): „Online játékosok” (legfeljebb 8) és „Ismerősök”; a számgombok az aktív
  lap sorait választják. Egy lap sorai a telefonba férnek (nincs túlcsorduló lista). Aki épp hívásban van, annak a többi sor szürke, Enter: vissza a híváshoz.

## Elvetett alternatívák
- **A világban látott konkrét járókelők hívása**: nincs stabil azonosítójuk, eltűnnek / újra létrejönnek (ADR-0035
  spawn), „ismerőssé” tenni mentést és sok állapotot igényelne.
- **Valódi nyelvi modell**: külső szolgáltatás, kulcs és költség; a játék függőség nélküli (ADR-0002).
- **Szerver végzi az NPC-t**: felesleges terhelés, és hálózat nélkül nem működne.

## Következmények
- A szerver nem változott: a kiadáshoz nem kell felhő-frissítés.
- Új ismerős: bővítsd a `NPC_CONTACTS`-ot (a lapon legfeljebb ~8 sor fér el) és az
  `npcChatReply`-t; a sorrend nem mentett, szabadon bővíthető.
