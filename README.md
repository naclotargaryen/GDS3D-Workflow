# Bridge | GDS layout to 3D preview

A personal Windows portfolio edition of **Aureo-GDS3D v0.8**. I built a save-driven inspection workflow around KLayout and the open-source [trilomix/GDS3D](https://github.com/trilomix/GDS3D) viewer. Independent prototype, with no claimed lab endorsement or deployment.

A designer checking a layer change used to have to switch tools and reload files. Here, choose a layout once, keep the preview open, and save a change to inspect it from the same angle. The synthetic Bridge demo uses three illustrative layers. No fabrication accuracy or medical use is implied.

| Original test layout | After adding one central pad in KLayout |
| --- | --- |
| ![Bridge before](images/orbit.png) | ![Bridge with extra pad](images/edited.png) |

These are actual renderer exports from a test build with scripted input and a fixed output destination. [Top view](images/top.png) · [Drag and zoom](images/drag.png) · [Validation details](TESTS.md)

[Download the Bridge walkthrough (MP4)](https://github.com/naclotargaryen/GDS3D-Workflow/releases/download/v0.8/Bridge-Demo.mp4) · [Windows package](https://github.com/naclotargaryen/GDS3D-Workflow/releases/download/v0.8/Bridge-Windows.zip)

## Try the Windows demo

1. Download [Bridge-Windows.zip](https://github.com/naclotargaryen/GDS3D-Workflow/releases/tag/v0.8) and extract the full archive to a writable directory. Use 64-bit Windows with Windows PowerShell, an OpenGL driver and a separate [KLayout installation](https://www.klayout.de/). Source checkout users should build first.
2. Double-click **START-HERE.cmd**. Choose a copy of **app/viewer/gds/Bridge.gds**. Saving edits writes directly to the selected file. No backup is created by this launcher.
3. If prompted, select **klayout_app.exe** from your installation. Find it via the KLayout shortcut's Properties → Target. To correct it, cancel the picker, open Advanced settings and use the bottom Browse button beside KLayout executable. Use Choose GDS and open to remember it locally.
4. Arrange the editor and viewer side by side. Keep the launcher running. In KLayout select layer **3/0**, draw a box across the middle traces and choose File → Save. Wait a few seconds. Edit → Undo followed by Save restores the previous preview while undo history is available.
5. Click the viewer. Use F5, then F8 and accept the suggested PNG name, e.g. Bridge_20261008_213045_123.png. This captures the render, excluding the desktop. The target is 3840×2160 with a window-resolution fallback.

| Viewer input | Effect |
| --- | --- |
| Left drag / right drag / wheel | Orbit the entire layout / pan / zoom |
| Shift with mouse | Fine control |
| F2 / Shift+F2 | Top / bottom |
| F3 / Shift+F3 | Front / back |
| F6 / Shift+F6 | Left / right |
| F5 / R / F1 | Isometric angle in perspective / reframe / help |

Advanced settings also supports viewer-only mode, switching process files and resetting the selection to the sample. Reset does not undo edits. After Save As, close the active viewer and select the new file. If the preview appears empty, check the process mapping and press R. Follow local software policies if Windows blocks scripts. The demo is unsigned.

## Design and tradeoffs

- **Launcher** — WinForms and PowerShell start the editor on the original GDS and the viewer on a per-path cache. The selected basename is passed separately for screenshots.
- **Save detection** — a one-second timer reads record boundaries through ENDLIB. Two consecutive matching SHA-256 samples of changed contents trigger an in-place preview write, preserving the file handle observed by the viewer. This accommodates editor replacement saves. It costs full-file reads and does not guarantee semantic validity or atomicity.
- **Renderer** — the native C++ viewer rebuilds meshes on file modification. Orbit and preset changes compensate camera translation to preserve the pivot in eye space. OpenGL pixels are flipped vertically, converted to BGRA and encoded with Windows GDI+.
- **Limits** — one active layout per launcher, no unsaved synchronization, component folding or mechanical simulation. The default colors and heights apply only to this demo. Local preview copies persist under %LOCALAPPDATA%/Bridge-GDS3D/preview-cache. Avoid sensitive layouts on shared machines.

## My role and AI assistance

I translated user requests into acceptance checks, chose the direct-file workflow after testing duplicate session folders, specified a fixed rotation pivot and timestamped screenshots, and manually exercised the earlier Windows builds. I used Codex to inspect the upstream implementation, draft and revise PowerShell and C++ changes, diagnose save and camera issues, generate tests and package releases. I evaluated the behavior in KLayout and GDS3D and requested changes based on those results. The underlying parser, mesh generation, original camera, framebuffer capture and rendering engine are upstream work.

## Build and verification

From a Windows command prompt with VS 2019 Build Tools (C++ x64, v142) and Windows 10 SDK installed at the default locations:

    native\Build-Orbit.cmd
    if not exist app\viewer\win32 mkdir app\viewer\win32
    copy native\win32\orbit-build\GDS3D.exe app\viewer\win32\
    START-HERE.cmd -SelfTest
    START-HERE.cmd -UiSmokeTest
    powershell -NoProfile -ExecutionPolicy RemoteSigned -File app\Test-LiveSession.ps1
    powershell -NoProfile -ExecutionPolicy RemoteSigned -File check.ps1 -Editor "C:\Program Files\KLayout\klayout_app.exe"

Adjust the editor path for your machine. The source tree intentionally excludes built binaries. See [third-party notices](NOTICES.md) and [GPL v2](LICENSE).


