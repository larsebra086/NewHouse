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
| K | Åpne og lukke gårdskontoret |

## Status

Fase 1: en spiller som går rundt på et flatt testområde med en kube på 1 × 1 × 1 m og en vegg på 4 × 2,4 m for å kjenne på målestokken.

## Gårdsøkonomi

Gården er også en bedrift. Trykk **K** for gårdskontoret, der du planlegger jordene, regner på maskiner og bygg, tar opp lån og ser regnskapet. Se [okonomi/README.md](okonomi/README.md).

## Mapper

- `scenes/` scener (`main.tscn` er startscenen)
- `scripts/` spillkode i GDScript
- `okonomi/` gårdsøkonomien: tall, regnestykker og gårdskontoret
- `tests/` automatiske tester
- `arkiv/` den forrige versjonen (nettleserutgave og gammelt Godot-prosjekt), ikke i bruk

## Tester

```sh
godot --headless --path . --import
godot --headless --path . --script res://tests/run_tests.gd
```

Testene kjører også automatisk på GitHub ved hver endring.
