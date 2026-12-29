# Open source libraries used by V-Player

V-Player is a video player for Windows. This repository holds the exact source code of the open source libraries it ships with, plus the scripts that build them, as their licenses ask. V-Player itself is not here.

| Folder | What it is | Used in |
| --- | --- | --- |
| `windows/libmpv-vplayer-fontes.tar.xz` | mpv, FFmpeg, libplacebo, FriBidi and the other libraries inside `libmpv-2.dll` | V-Player for Windows 0.19.1 and later |
| `windows/vapoursynth-R82-fontes.tar.xz` | VapourSynth R82, zimg, libp2p and glslang, for the files `rife/libvapoursynth*.dll` | V-Player for Windows 0.19.1 and later |
| `licencas/` | Full license texts of all components | |

**Build for Windows.** Extract `libmpv-vplayer-fontes.tar.xz` on Linux and run `./montar.sh`. The top of the script lists what it needs. `FONTES.txt` lists each upstream project and commit. These are also in `windows/`, so you can read them without extracting. The VapourSynth DLLs are the official build, unmodified.

**Use your own build.** Replace `libmpv-2.dll` or the VapourSynth files in the program folder. You may modify these libraries and reverse engineer V-Player to debug those changes.

Each library keeps its own license and copyright. Nothing here is under a V-Player license.

---

## Português

O V-Player é um player de vídeo para Windows. Aqui está o código exato das bibliotecas abertas que o acompanham e os roteiros para montá-las, como pedem as licenças. O código do V-Player não está aqui.

- **Windows:** extraia `windows/libmpv-vplayer-fontes.tar.xz` no Linux e rode `./montar.sh`. As origens e os commits estão em `windows/FONTES.txt`.
- **Para usar a sua montagem:** troque os arquivos das bibliotecas na pasta do programa. É permitido modificá-las e fazer engenharia reversa do V-Player para depurar essas mudanças.
