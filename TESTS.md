# Verification record

Local Windows build and a separately installed KLayout. The original files were retained. The available historical notes describe save synchronization, paired launch, direct edits and orbit controls. Prior release ZIPs were unavailable for individual execution. The v0.8 submission source matched the selected native build inputs apart from project path cleanup before adding a log flush.

| Check | Result and boundary |
| --- | --- |
| Build | Release x64 compiled. Existing conversion warnings remain. Camera test swept 4,753 orientations, maximum eye-space drift 0.000357, and checked seven preset directions. |
| Startup | START-HERE.cmd self-test and form construction passed. These do not click the picker or run a fresh Windows installation. |
| File handling | Test-LiveSession passed direct editing, cache reuse, reopening, stable reads, partial-write rejection and simulated undo by replacement. |
| Live reload | check.ps1 started the actual viewer on a temporary preview. KLayout batch Python added a box and saved. Two explicit calls to the production update function produced a byte-identical preview. The same running viewer logged 216 triangles, "GDS has been updated, reloading..", then 228 triangles and normal exit. Hidden-window attempts were inconclusive. The test needs a graphical session and uses fixed waits. |
| Render | An isolated instrumented build invoked F5, left drag, wheel, F2 and the F8 renderer with automatic paths instead of modal dialogs. Four decoded 3840×2160 PNGs are included. Before/after captures use separate runs at the same orientation. |
| Earlier user trials | The developer previously exercised paired editing, undo, reopening, orbit, view shortcuts, PNG save and automatic naming. The original lab examples are excluded. |

Still manual in this edition: clean-machine dependency installation, file picker and timer together, physical mouse feel, right pan, Shift, cancel/overwrite dialogs and non-ASCII paths. No automated test of clinical applicability. Test scripts leave temporary files for inspection.
