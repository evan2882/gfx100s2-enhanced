# Open Gate and 8K research

These findings apply to the GFX100S II on firmware 1.20. Open Gate has reached moving preview on the camera. The 8K results come from running the camera's mode-selection routines in a host model. UHD50 1.0 is the feature that this repository currently builds.

## 4∶3 Open Gate

The first target is **3840 × 2880 at 24.00p**, 10-bit H.265 4∶2∶0 in a MOV on Slot 1. At the same 3840-pixel output width, this adds 720 vertical pixels over UHD.

| Test | What we observed | What remains open |
| --- | --- | --- |
| S24C on camera | Moving 4∶3 preview with extra vertical coverage. The post-press SD log showed sensor mode **359**, descriptor **74086**, and the same descriptor in the cache. The recorder logged zero accepted commands, starts, and picture notices. There was no REC timer or saved Open Gate clip. Manual shutdown worked on this run. | The log sampled the state after the press. It missed the button event and the UI state at the instant of the press. |
| S24D queued-press replay | With the native queued path supplied in the model, the same queued full press left S24C waiting and moved S24D from waiting to admitted. | The earlier on-camera log had empty command history. The queued-path difference may be a separate issue. S24D has no confirmed physical recording result. |
| S24D MOV assembly | The camera's MOV-writing code produced a 48-frame **3840 × 2880** HEVC Main 10 file at **24/1** from host-encoded pictures, with simulated file replies. | Physical encoding, card writes, file closure, and reliable return to live view remain unverified. |

### Useful contribution

Compare one complete press and release in stock UHD 24p with the attempted Open Gate start, using the same body firmware and settings. Follow the half-press, full-press, and release through command submission, recorder admission, and the first picture. Record the UI state, event arguments, and any pending reply at each transition. Report the first missing event. This separates a missing start command from a later encoder, storage, or live-view problem. An emulator trace with a stock control is a useful first step.

For a candidate recording, verify decoded dimensions, bit depth, frame cadence, and moving picture content. Report whether the file closed, whether live view resumed after Stop, and whether manual shutdown completed. Some earlier experiments froze at REC zero, so a moving preview or a menu label alone is insufficient evidence of a recording.

## 8K UHD

In the host model, a supplied 8K UHD selection reached the S II's movie-mode routines. They selected a **7680 × 4320** active window, with a 4,442-line outer window, timing row **78**, and sensor bank **12**. A simulated SD lookup and an independent ProRes LT parameter lookup agreed on size and rate.

| Requested rate | Sensor mode / descriptor | Calculated spare lines | SD format ID | ProRes LT record ID |
| --- | --- | ---: | ---: | ---: |
| 29.97p | 312 / 7950 | 212 | 83 | 86 |
| 25p | 313 / 7948 | 1,138 | 88 | 89 |
| 24p | 314 / 7946 | 1,370 | 93 | 92 |
| 23.98p | 315 / 7944 | 1,376 | 98 | 95 |

The line margin is the modeled frame length minus the outer window height. It estimates whether the window fits the selected timing. It says nothing about measured readout speed or encoder throughput. The stock menu permission check in this fixture exposed FHD and UHD 4K. The 8K settings were supplied after the menu stage, and no sensor frames reached an encoder.

Two details may help narrow the next experiment.

- **Gain selection.** The stock lookup returned **65535** for these modes. In a disposable emulator run, supplying gain slot **12** matched the GFX100 II 2.51 gain codes and calibration-key accesses on **102 of 102** test inputs per UHD 8K mode. The comparison used firmware defaults. Per-camera calibration and physical gain behavior are still open.
- **Image processing.** The modeled image signal processor lookup returned an ordinary 4K row with **3868 × 2176** fields. One candidate working allocation was approximately **58–77 MB**, depending on packing. The next question is which dimensions and strides actually reach the frame buffers and encoder, and how many buffers must coexist. A matching format ID alone cannot answer that.

### Useful contribution

Start with **mode 314 at 24.00p** and use ordinary UHD 24p as a control. Trace the selected dimensions and strides through the image processor, buffer allocation, frame delivery, and recording task. Record the first point where the dimensions disagree or an allocation fails. A software-only trace can help resolve the 4K lookup before anyone attempts 8K recording on a camera.

**8K-to-4K oversampling is a separate experiment.** The same 7680 × 4320 window is a candidate input. The S II geometry test kept 7680 × 4320 at both ends, so a verified scaling path to 3840 × 2160 is still needed.

## Share a result

Open a GitHub issue with **Open Gate** or **8K** in the title. Include the body and firmware version, build or commit, stock control, settings, observed event order, and whether the evidence came from a camera or an emulator. Any events supplied by the test harness should be identified. Small decoded traces and media metadata are enough for an initial report. Keep proprietary firmware, boot images, and private footage local. [Repository issues](https://github.com/evan2882/gfx100s2-enhanced/issues/new)

For a saved clip, this read-only command prints the format and counted frames. Check picture motion and frame timestamps separately when verifying capture cadence.

```sh
ffprobe -v error -select_streams v:0 -count_frames \
  -show_entries stream=codec_name,profile,pix_fmt,width,height,avg_frame_rate,duration,nb_read_frames \
  -of json /path/to/clip.MOV
```
