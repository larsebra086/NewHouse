# Nyhus

Et gårdsspill i Godot 4.8 som foregår på Nyhus gård, Nyhusgutua 56 på Ridabu i Hamar kommune. Målet er realistiske jobber med traktor, anleggsmaskiner og håndverktøy, og bygg som må bygges riktig for å stå.

Planen med alle faser ligger i [Claude-dokumentet for prosjektet](https://claude.ai/artifact/QKx8g2QBKiowbbjaBgJSrM).

## Spille

1. Last ned Godot 4.8, standardutgaven (ikke .NET), fra [godotengine.org](https://godotengine.org/download).
2. Åpne Godot, velg **Importer** og pek på `project.godot` i denne mappen.
3. Trykk **F5** for å starte.

| Tast | Funksjon |
| --- | --- |
| Klikk | Styr med musen |
| W A S D | Gå |
| Shift | Løp |
| Mellomrom | Hopp |
| Esc | Slipp musen |
| O | Oversikt fra lufta av/på (Q/E snur, R/F opp/ned) |
| T / G | Klokka en time fram / tilbake |
| Y / H | Datoen en uke fram / tilbake |
| 1–9 | Slå utviklingsalternativ av/på |
| Tab | Vis gården slik den er i dag |
| M | Terrengmodus av/på |

## Digital tvilling

Tvillingen skal vise hvordan tunet kan utvikles. Sola står der den står på Ridabu for valgt dato og klokkeslett (NOAAs solformler, sommertid regnet med), så skygger fra nye bygg kan vurderes gjennom dagen og året. Jorder og plen skifter med årstiden, fra pløyd jord om våren og modent korn i august til snø fra desember til mars.

Nye bygg og endringer beskrives i `data/alternativer.json`. Hvert alternativ har en liste med tiltak:

- `nytt_bygg`: senter (meter øst og sør for adressepunktet), vridning, lengde, bredde, gesims- og mønehøyde, farge og porter, dører og vinduer per fasade (`x+`, `x-`, `z+`, `z-`).
- `riv`: skjuler et av dagens bygg (`Vaaningshus`, `Kaarbolig`, `Laave`, `Redskapshus`, `Uthus`) når alternativet er på.

Alternativene er av når programmet starter, og slås av og på med tallene 1–9. Panelet øverst til høyre viser hvilke som er på og hvor mye nytt bebygd areal de gir. Maskinhallen som ligger der nå, er et oppdiktet eksempel og merket med EKSEMPEL.

### Terrengmodus

Trykk **M** for å se terrenget ovenfra og endre det med en rund pensel. Venstreklikk og dra for å bruke verktøyet.

| Tast | Funksjon |
| --- | --- |
| 1 / 2 | Heve / senke |
| 3 | Jevne ut til høyden der du startet strøket |
| 4 | Glatte ut ujevnheter |
| 5–8 | Male plen, grus, asfalt eller åker |
| 9 | Male tilbake til slik kartet har det |
| Hjul / Shift+hjul | Penselstørrelse / styrke |
| WASD, Q/E, R/F | Flytte, snu og heve kameraet |
| Ctrl+Z (Cmd+Z) | Angre siste strøk |
| Backspace to ganger | Slette hele terrengplanen |

Endringene er en plan oppå dagens terreng, som aldri endres. Planen dekker 512 × 512 m rundt tunet med 1 m oppløsning og lagres etter hvert strøk i `data/terrengplan.plan`. Tab viser dagens terreng uten planen. Kollisjonen og underlaget for kjøretøy følger planen.

## Status

Fase 2: ekte terreng for 2 × 2 km rundt gården fra Kartverkets høydemodell med 1 m oppløsning. Jorder, skog, myr, veier og tun er farget etter NIBIOs arealressurskart AR5. Bygninger med saltak og over 8 000 trær er funnet i Kartverkets overflatemodell, med høyden de har i virkeligheten. Du starter på tunet, og øverst til venstre ser du hvor du er, meter over havet og arealtypen du står på.

De fire byggene på tunet er modellert for hånd etter bilder fra alle sider: hovedbygningen (`scripts/bygg/vaaningshus.gd`), kårboligen mot sør, låven mot nord med tårn, solceller og låvebru, og redskapshuset mot øst. Felles kode ligger i `gardsbygg.gd`, og målene står øverst i hver fil så de kan justeres. Bygningene fra kartdataene fjernes der et eget bygg står.

Fase 1 (ferdig): en spiller som går, løper og hopper.

## Terrengdata

`assets/terreng/nyhus_dtm.hoyde` er høydemodellen, komprimert, og `nyhus_dtm.json` beskriver den. Kilde: © Kartverket, Nasjonal detaljert høydemodell, lisens CC BY 4.0.

`nyhus_ar5.klasse` er arealtypen per kvadratmeter (© NIBIO, AR5, CC BY 4.0). `nyhus_objekter.json` er bygninger og trær funnet ved å trekke terrengmodellen fra overflatemodellen. Bygningene er tilnærmet som rektangler med saltak, så små tilbygg og vinkelbygg blir forenklet.

`Terreng.underlag_pa(x, z)` gir underlaget for kjøretøy: asfalt på vei, grus på tunet, jord på dyrket mark, gjørme i myr og ellers gress. Origo i spillet er adressepunktet for Nyhusgutua 56 (UTM 33: 291939 Ø, 6748635 N). X går mot øst, -Z mot nord.

## Mapper

- `scenes/` scener (`main.tscn` er startscenen)
- `scripts/` spillkode i GDScript
- `tests/` automatiske tester
- `arkiv/` den forrige versjonen (nettleserutgave og gammelt Godot-prosjekt), ikke i bruk

## Tester

```sh
godot --headless --path . --import
godot --headless --path . --script res://tests/run_tests.gd
```

Testene kjører også automatisk på GitHub ved hver endring.
