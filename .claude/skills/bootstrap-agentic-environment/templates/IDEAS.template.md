# IDEAS.md – nápady projektu {{PROJECT_NAME}}

Jediný zdroj pravdy pro **nápady, které dosud nejsou požadavkem ani úkolem**.
Zápis ani posouzení nápadu nejsou souhlasem s realizací. Pravidla viz
[`AGENTS.md`](AGENTS.md), sekce 4.4 a 5.

## Pravidla evidence

- Nadpis záznamu je pouze ID (`## IDEA-001`); název je v poli `Název`.
- Nové ID = nejvyšší existující + 1. ID nepřečíslovávej a nepoužívej znovu.
- Nápad se stává úkolem až po schválení rozsahu člověkem. Pak má stav
  `v-task` a nápad i úkol se navzájem odkazují v poli `Vazby`.

## Vzor záznamu (není nápad, nevyčerpává ID)

```markdown
## IDEA-001

- Název: Stručný lidský název.
- Popis: Co navrhuje a proč.
- Původ: Kdo/co nápad vzneslo (člověk, agent v T-xxx, Q-xxx), datum.
- Dopad: Na co by měl vliv; co by vyžadoval (schválení, rozsah, riziko).
- Stav: k-posouzeni
- Vazby: (volitelné; při stavu v-task povinné) T-xxx, DEC-xxx
```

## Záznamy

_Žádné nápady._
