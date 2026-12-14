# Cleaner Menus - source

Dark glass textures for Minecraft 1.21.11 inventory and container menus.

- `build.ps1` generates the textures, text shaders and `pack.mcmeta`.
- `icon.ps1` draws `icon.png` and `pack.png`.

Minecraft's own files are not included. Extract `assets/minecraft/textures/gui` and
`assets/minecraft/shaders/core` from your own 1.21.11 client jar into a `vanilla` folder, then run:

    powershell -ExecutionPolicy Bypass -File build.ps1 -Vanilla .\vanilla -Out .\pack
    powershell -ExecutionPolicy Bypass -File icon.ps1 -Out .\pack

Delete `pack\icon.png` and zip the contents of `pack`.

Modrinth link: https://modrinth.com/resourcepack/cleanermenus
