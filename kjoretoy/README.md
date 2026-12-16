# Kjøretøy

Traktor med frontlaster og egen hjulmodell, og en testbane å kjøre på.

## Prøve

Åpne `kjoretoy/scener/testbane.tscn` i Godot (dobbeltklikk i FileSystem nede til venstre) og trykk **F6** for å kjøre akkurat den scenen.

| Tast | Funksjon |
| --- | --- |
| E | Gå inn i eller ut av traktoren (stå ved venstre side av kabinen) |
| W / S | Gass frem / bak (S bremser først hvis du kjører fremover) |
| A / D | Styr |
| Mellomrom | Brems |
| R / F | Løft / senk frontlasteren |
| T / G | Vipp gaflene tilbake / frem |
| C | Bytt mellom kamera bak og i kabinen |
| Mus | Se rundt (klikk først) |

## Hvordan fysikken virker

- Traktoren veier 6 tonn med 40 % på framakselen. Hvert hjul har en fjær, og grepet er friksjonstallet for underlaget ganger vekten på hjulet.
- Motoren gir 90 kW. Opp bakker og med last blir farten lavere, fordi effekten må løfte mer vekt.
- Brems holder traktoren igjen så langt grepet rekker. I 20° gjørme glir den, i 20° gress står den.
- Pallegaflene er en del av traktorens kollisjonsform, så lasten trykker der den ligger. Last foran letter bakhjulene.
- Frontlasteren løfter 2000 kg. Tyngre paller blir stående, og hydraulikken går saktere jo tyngre lasten er.

## For andre deler av spillet

- **Underlag:** merk en flate med `set_meta("underlag", "grus")`, eller gi kollideren metaen `terreng` med en node som har `underlag_pa(x, z)`, slik terrenget gjør. Typer: asfalt, grus, gress, jord, gjorme, sno, is (se `skript/underlag.gd`). Umerket regnes som gress.
- **Last:** en `RigidBody3D` i gruppen `last` regnes som last på gaflene. `scener/pall.tscn` er en pall med valgfri vekt og innhold.
- **Fører:** spilleren må være i gruppen `spiller` for å kunne gå inn i et kjøretøy.
