# NewHouse · Nyhus 0.5

Privat gårdssimulator under utvikling. Terreng, grenser og bygninger er omtrentlige. Planløsninger, maskinverdier, priser og butikk er spillforslag.

## Spill

Åpne `index.html` i en nettleser med WebGL. Filen fungerer lokalt. For Godot 4 kan du importere `godot/project.godot` og trykke F5.

| Tast | Funksjon |
| --- | --- |
| V | Bytt visning |
| WASD | Gå eller kjør |
| 5 / 6 / 7 | Våningshus, kårhus og minilager |
| M | Eiendomsgrenser |
| G | Gressklipper |
| L | Traktor og bygdehandel |
| C | Bytt maskinmerke ved stillstand uten last |
| J | Automatikk i kjøretøy |
| I / K | Hev eller senk frontlasteren |
| E / F | Åpne butikken ved stopp eller last og loss |

Prøv L og deretter J. Velg en vare med talltastene når butikken åpner. Traktoren kjører pallen hjem automatisk. Godot-versjonen lagrer kun i økten.

## Utvikling

Nettleserversjonen inneholder egen JavaScript-kode og geometri. Godot bruker `Tun.gd` og `tun.json`. Når du endrer `godot/scene.js`, kjør `node build.cjs` fra godot-mappen og ta med oppdatert JSON. Endringer i nettleserutgaven må samordnes separat.

Kjør fra prosjektroten med Node.js uten ekstra pakker.

```sh
node tests/test.cjs
node tests/manual.cjs
```

Testene simulerer nettleseren og sjekker spillogikk. Grafikk, ytelse og Godot må testes separat. Kartgrunnlaget er tolket fra brukerens skjermbilder, blant annet fra Kartverket. Originalfoto, takst og skjermbilder følger ikke med.
