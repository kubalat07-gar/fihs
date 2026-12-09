# FIHS

Zimní 2D pixel-art hra o rybaření, vytvořená v Godot 4.7. Od studia Carmino.

## Obsah repozitáře

| Co | Kde |
|---|---|
| 1. Zdrojový kód hry | tento repozitář (`project.godot`, `scenes/`, `scripts/`, `assets/`) |
| 2. Spustitelný (exe) soubor se hrou | [Releases → Fihs-windows.zip](https://github.com/kubalat07-gar/fihs/releases/latest) |
| 3. Úvodní a finální prezentace | [prezentace/1-uvodni-prezentace.pptx](prezentace/1-uvodni-prezentace.pptx), [prezentace/2-finalni-prezentace.pptx](prezentace/2-finalni-prezentace.pptx) |

## Spuštění hry

1. Stáhni [Fihs-windows.zip](https://github.com/kubalat07-gar/fihs/releases/download/v1.0/Fihs-windows.zip) ze stránky Releases.
2. Rozbal ho a spusť `Fihs.exe` (soubor `Fihs.pck` musí zůstat ve stejné složce).

Exe je v Releases, protože je větší než 100 MB, což je limit GitHubu pro soubory v repozitáři.

## Tým

- Tobiáš Kubala – manager, programování
- Viktor Nováček – programování
- Marek Němec – sprity, hudba, prezentace

## Vývoj

Projekt otevři v Godot 4.7 (`project.godot`).

Export exe z příkazové řádky:

```
Godot_v4.7.2-stable_win64_console.exe --headless --path . --export-release "Windows Desktop" build/Fihs.exe
```
