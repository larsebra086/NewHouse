# Gårdsøkonomi

Nyhus gård som bedrift. Trykk **K** i spillet for å åpne gårdskontoret, eller åpne `okonomi/kontor/kontor.tscn` i Godot og trykk **F6** for å kjøre bare kontoret.

## Hva du kan gjøre

- **Jordene:** velg vekst (bygg, havre, vårhvete) og om du pløyer om høsten eller våren. Se dekningsbidraget for hvert jorde.
- **Maskiner:** kjøp kontant eller på lån, eller selg. «Regn på» viser hva maskinen koster per år og om det lønner seg mot å leie inn en leiekjører.
- **Bygg:** maskinhall, korntørke og gjødsellager, med investeringstilskudd der det finnes.
- **Lån:** annuitet eller serie, med terminer i juni og desember.
- **Regnskap:** resultatregnskap per år, gruppert som i NIBIOs driftsgranskinger.
- **Neste måned / Spol til nyttår:** tiden går, og hver måned har sitt arbeid. Været avgjør avlingen.

## Mapper

- `data/` alle tall som JSON. Endre priser og satser her, ikke i koden.
- `skript/` logikken: `gard.gd` (gården og tiden), `kalkyle.gd` (regnestykkene), `lan.gd`, `regnskap.gd`, `okonomi_data.gd`.
- `kontor/` skjermen.
- `okonomi.gd` autoload som gjør gården tilgjengelig som `Okonomi.gard` overalt.

## For resten av spillet

```gdscript
Okonomi.gard.bruk_maskin("traktor", 0.5)           # spilleren kjørte en halvtime: diesel og vedlikehold trekkes
Okonomi.gard.kjop("Materialer til vedbod", 12400)  # returnerer "" hvis det gikk, ellers grunnen
Okonomi.gard.inntekt("Brøytet for naboen", 1500)
Okonomi.gard.kan_betale(25000)
Okonomi.endret.connect(min_funksjon)               # saldo eller noe annet er endret
```

Tallene og hvor de kommer fra står i [kilder.md](data/kilder.md).
