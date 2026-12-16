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

## Status

Fase 2 (pågår): ekte terreng for 2 × 2 km rundt gården fra Kartverkets høydemodell med 1 m oppløsning. Du starter på tunet, og øverst til venstre ser du hvor du er og hvor mange meter over havet du står. Jorder, skog, veier og bygninger kommer i neste steg.

Fase 1 (ferdig): en spiller som går, løper og hopper.

## Terrengdata

`assets/terreng/nyhus_dtm.hoyde` er høydemodellen, komprimert, og `nyhus_dtm.json` beskriver den. Kilde: © Kartverket, Nasjonal detaljert høydemodell, lisens CC BY 4.0. Origo i spillet er adressepunktet for Nyhusgutua 56 (UTM 33: 291939 Ø, 6748635 N). X går mot øst, -Z mot nord.

## Bygge vedbod

Byggingen har sin egen scene mens den utvikles: `scenes/bygg/vedbod.tscn`. Dobbeltklikk den i filpanelet nede til venstre i Godot, og trykk **Cmd+R** på Mac (F6 på Windows), eller knappen «Kjør gjeldende scene» øverst til høyre.

Du bygger trinn for trinn: fundamenter, vater, svill, stendere, rem, sperrer og tak. Hver del velges i en ekte trelastdimensjon (36x48 til 98x98) og må spikres med hammeren. Når boden står, trykker du **V** og lar snøen komme. Spillet regner nedbøyning og knekking for C24-virke etter Eurokode 5 (forenklet), og lasten går hele veien ned: snø, tak, sperrer, rem, stendere, svill, fundament. Står et fundament skjevt, blir boden skjev og naboene må bære mer. For tynne deler knekker, og det som hvilte på dem faller ned.

| Tast | Funksjon |
| --- | --- |
| E | Legg delen du ser på på plass |
| Q eller musehjulet | Bytt dimensjon |
| C | Bytt avstand mellom sperrene |
| N | Neste trinn |
| 1 / 2 / 3 / 4 | Hånd / hammer / vater / målebånd, klikk for å bruke |
| R / F | Juster fundamentet du ser på opp / ned 2 mm |
| V / B | La vinteren komme / velg hvor mye snø |
| T | Vår: snøen smelter, og det som knakk må bygges på nytt |
| K | Bygg alt på en gang med valgte dimensjoner |
| G | Riv og start på nytt |
| O | Vis nedbøyning og skjevhet 10 eller 30 ganger større |

Regnestykkene er forenklede og erstatter ikke prosjektering.

## Mapper

- `scenes/` scener (`main.tscn` er startscenen)
- `scripts/` spillkode i GDScript (`scripts/bygg/` er byggingen)
- `tests/` automatiske tester
- `arkiv/` den forrige versjonen (nettleserutgave og gammelt Godot-prosjekt), ikke i bruk

## Tester

```sh
godot --headless --path . --import
godot --headless --path . --script res://tests/run_tests.gd
```

Testene kjører også automatisk på GitHub ved hver endring.
