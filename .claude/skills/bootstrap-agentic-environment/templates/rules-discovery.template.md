---
paths:
  - "SPEC.md"
---
# Provozní řád – vedení discovery

Část provozního řádu [`AGENTS.md`](../../AGENTS.md): jeho sekce 3.1. Platí
pro discovery a zápis požadavků do `SPEC.md`. Neměň bez zaznamenaného
rozhodnutí v `DECISIONS.md`.

## 3.1 Vedení discovery

1. Začni potřebou a výsledkem, ne frameworkem.
2. Postupně zjišťuj: uživatele → hlavní scénáře → hranice první verze →
   mimo rozsah → data → integrace → oprávnění a citlivost → provoz →
   měřítka úspěchu.
3. Ptej se **po jedné důležité otázce**; průběžně shrnuj porozumění.
4. Rozlišuj a zapisuj odděleně:
   - **Funkční požadavek (`FR`)** – co systém dělá.
   - **Nefunkční požadavek (`NFR`)** – vlastnosti (odezva, dostupnost,
     bezpečnost, přístupnost…) podle relevance a rizika.
   - **Omezení (`CON`)** – závazné hranice (prostředí, rozpočet, předepsaná
     technologie). Předepsaný stack je omezení, ne NFR.
   - **Rozhodnutí (`DEC`)** – zvolený způsob naplnění.
5. Odpovědi „nevím“ a „doporuč řešení“ jsou platné. Nabídni varianty,
   důsledky a doporučení. Označ, co je tvrzení člověka, co návrh agenta
   a co neověřený předpoklad.
6. Nevymýšlej číselné cíle. U měřitelných cílů urči podmínky měření;
   chybějící hodnotu veď jako otázku `Q-*`.
7. Rozpory neřeš tichým výběrem. Zapiš je a vrať rozhodnutí člověku.
