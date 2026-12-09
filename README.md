# fish

Rybářská hra v Godot 4.7.

## Spuštění hry

1. Otevři stránku **Releases** (vpravo na GitHubu) a stáhni `fish-windows.zip`.
2. Rozbal ho a spusť `fish.exe` (soubor `fish.pck` musí zůstat ve stejné složce).

## Vývoj

Projekt otevři v Godot 4.7 (`project.godot`).

Export exe z příkazové řádky:

```
Godot_v4.7.2-stable_win64_console.exe --headless --path . --export-release "Windows Desktop" build/fish.exe
```
