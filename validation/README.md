# UHD50 validation

The physical tests used a GFX100S II on body firmware 1.20 with the R25 SD pair. Every frame was decoded and checked against its expected presentation time.

| Camera clip | Duration | Decoded video |
|---|---:|---|
| DSCF1116 | 4 s | 200 progressive UHD frames at 50 fps |
| DSCF1117 | 7 s | 350 progressive UHD frames at 50 fps |
| DSCF1118 | 78 s | 3,900 distinct progressive UHD frames at 50 fps |
| DSCF1119 | 5.005 s | 150 progressive UHD frames at 29.97 fps |
| DSCF1120 | 5 s | 250 progressive UHD frames at 50 fps |

Phone audio matched DSCF1117. The camera displayed 50P during the take, showed 25P briefly after saving and returned to 50P without another menu selection. The 29.97p clip's intended selection is unknown. The clip cadence verifies 50 fps delivery. The sensor scan time was unmeasured on these runs.

UHD50 1.0 keeps the R25 entry, sensor logic and recorder sections byte-identical. Host replay exercised both supported standby paths, explicit stock 25p, recording while return was pending and multiple incomplete-return cases. The display replay kept 50P visible across the successful return. The 1.0 display remains unverified on the camera.

The standalone build was compared with the original 1.0 compiler output. All six allocated sections matched byte for byte.

The public SD boot builder reproduced both UHD50 1.0 files byte for byte from a clean source copy and the local 1.20 updater on Apple Silicon. It rejected a wrong updater and refused to overwrite an existing output folder. This was a computer-side reproduction of the existing release.
