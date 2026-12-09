# fish

Rybářská hra v Godot 4.7.

## Spuštění hry

1. Otevři stránku **Releases** (vpravo na GitHubu) a stáhni `Fihs-windows.zip`.
2. Rozbal ho a spusť `Fihs.exe` (soubor `Fihs.pck` musí zůstat ve stejné složce).

## Vývoj

Projekt otevři v Godot 4.7 (`project.godot`).

Export exe z příkazové řádky:

```
Godot_v4.7.2-stable_win64_console.exe --headless --path . --export-release "Windows Desktop" build/Fihs.exe
```
