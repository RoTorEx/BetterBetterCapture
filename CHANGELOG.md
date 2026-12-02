# Changelog

## [Unreleased]

## [2026.5.5] - 2026-12-02

- Remove Google Drive archiving from the recorder. Selecting a Voxray profile
  files the recording, including captured video, and any requested transcript in
  the same local call folder. A separate **Delete original recording** option
  removes the recorder's copies only after the profile copy is verified.

## [2026.5.4] - 2026-11-03

- Clarify that Transcript only retains text on this Mac and in Google Drive;
  Voxray owns the synced retention intent and previously uploaded media cleanup.

## [2026.5.3] - 2026-11-03

- Mirror Voxray's configured local call hierarchy in Google Drive. Show the
  derived destination instead of an editable folder ID or per-call route.

## [2026.5.2] - 2026-11-02

- Find MacWhisper's bundled `mw` CLI for Voxray transcription when launched
  from the menu-bar app, without requiring a separate CLI symlink.

## [2026.5.1] - 2026-10-30

- Use a persistent self-signed local identity for `make install-local`, without
  an Apple account, to keep signing requirements stable across personal builds.
  Register and reopen the installed app; preserve sandbox permissions and avoid
  hardened-runtime library validation failures in local builds.
- Apply Voxray profile video-retention defaults, explain media-only Drive archiving, and keep transcript-only deletion off for each new recording.

## [2026.5.0] - 2026-10-27

- Add compact Google Drive and Transcript only integration choices with profile
  defaults, per-call folder routing and choices frozen at Stop (Voxray 0.6+).
- Retry failed uploads without losing recordings. Explicit transcript-only calls
  remove recorder media and recovery audio only after verified transcription
  and any requested upload; default calls retain all media.

- Show finished recordings directly in the output folder and keep capture
  originals, recovery audio, and metadata under `_CaptureData/<UUID>`.

- Reset Voxray name, destination, Transcript and Keep video after Stop freezes
  the completed recording's choices, so the next recording starts unassigned.

## [2026.4.5] - 2026-10-14

- Put Destination before Call name and clearly explain why the dimmed name
  field is unavailable, while preserving editing during assigned recordings.

## [2026.4.4] - 2026-10-13

- Keep Voxray profiles in configuration order, with Unassigned first.

- Remove recording history and per-recording actions from Integrations, leaving
  only Voxray settings while preserving recordings and session metadata.

## [2026.4.3] - 2026-10-13

- Disable call name and processing options for unassigned local recordings,
  keeping destination selection and recording history available.

- Place Transcript and Keep video on one row when they fit, with a vertical
  fallback for narrower layouts.

- Show Keep video only for video capture and remove panel-wide mode-switch
  animation so mode changes do not slide menu sections through resizing.

- Allow editing call names during capture and freeze the final name at Stop.
- Add Keep video to file video alongside audio in Voxray call folders.
- Reconcile saved history entries with completed Voxray jobs on refresh.

## [2026.4.2] - 2026-10-12

- Focus the menu-bar panel when opened through Toggle Window so Escape closes
  the main menu immediately and the shortcut continues to open/close it.

- Label the Voxray integration with its installed CLI version and separate its
  settings from recording history in a dedicated block.

- Move call settings and recording history to an Integrations page in the
  existing menu-bar panel. Back or Escape returns to capture controls without
  activating a separate window or switching Spaces.

## [2026.4.1] - 2026-10-12

- Add a per-recording Transcript checkbox; clearing it files audio without
  launching transcription. Freeze its value at Stop and retain it across retry.

- Allow profile changes during audio/video capture and freeze routing at Stop.
  Keep unassigned captures local when another recording changes the menu profile.

## [2026.4.0] - 2026-10-10

- Added optional call name/profile selection and a native embedded XPC adapter
  for durable Voxray jobs. Failed integration preserves recordings and supports retry.
- Store captures in UUID folders with persistent history, interrupted-session
  discovery and audio recovery into a new copy. Retain originals after success.
- Distinguish capture startup from recording, surface disk errors, and fall back
  to app-local recording storage when the configured folder is unavailable.


- Added elapsed processing/waiting timers for individual recordings and a serial
  background processing queue. A new capture can start after the previous stream
  stops, without waiting for its audio processing.
- Preserve visible originals and independently readable raw CAF fragments during
  capture and finalization. Audio checkpoints synchronize about every two seconds
  and at Stop; failed processing or cancellation retains recovery material.
- Avoid overwriting existing recordings during rapid starts or final installation.

## [2026.3.6] - 2026-09-14

- Fixed the sine-wave recording icon resizing the macOS menu-bar item; its
  transparent renditions now match the idle icon's fixed dimensions.

## [2026.3.5] - 2026-09-14

- Menu-bar recording status now uses the shared sine-wave icon for both video
  and audio-only recordings.

## [2026.3.4] - 2026-09-12

- Fixed a race where hundreds of thousands of queued audio-progress updates
  could starve the main UI and leave the menu-bar panel permanently busy after
  a recording had saved. Audio finalization now runs on a concurrent executor
  and publishes at most about one hundred ordered progress updates.
- Recording toggles are now ignored during stopping and processing, the Stop
  action remains visible while shutdown is underway, and Quit is disabled while
  a recording is active or being finalized.

## [2026.3.3] - 2026-09-10

- Menu-bar panel: keep the primary recording button visible but disabled while
  audio is processing, and reserve the end of the progress bar for file
  finalization so it no longer appears stuck at 100%.

## [2026.3.2] - 2026-09-09

- Menu-bar panel: added a quiet footer showing the installed app version.

## [2026.3.1] - 2026-09-09

- Audio: replaced the noise-amplifying 0.75-second Auto gain calibration with
  default WebRTC voice processing (AEC3, noise suppression, AGC2), a Raw mode
  for fixed gain, lossless intermediates, one final encode, a -1 dBFS limiter,
  processing progress, and recoverable failed finalization.
- Audio-only capture: added a 2x2, 1 fps discard screen consumer to prevent the
  ScreenCaptureKit missing-output error loop.

- Menu-bar panel: Escape now explicitly dismisses the panel without affecting
  an active recording.
- Shortcuts: added a configurable global Toggle Window action to show or hide
  the menu-bar panel, with shortcut registration available from launch.
- Visual identity: adopted the selected screen-and-sound mark for both the teal
  application icon and the adaptive monochrome menu-bar icon.
- Local installation: added `make install-local` to install a verified,
  Apple Development-signed Release build in `~/Applications`, preserving macOS
  privacy permissions while removing the confusing Spotlight-visible Debug
  product.
- Build hygiene: moved Xcode DerivedData into a `.noindex` directory so local
  debug app bundles do not appear in Spotlight.
- App icon: replaced the legacy concentric-circle artwork with the film-reel
  mark used in the menu bar.
- Operations: adopted Vibecoding Kernel 1.3.3, routed product and engineering
  rules into focused modules, added stable local verification/release commands,
  and moved Xcode build state under `~/construction_side/better-better-capture`.
- Release metadata: normalized the Xcode marketing version to `2026.3.0`, the
  semantic-version equivalent of the latest stable `v2026.3` release line.
- CI: stopped masking Xcode build/test failures and captured the pre-existing
  SwiftLint debt in a baseline so new violations fail verification immediately.
- Tests: isolated recorder settings so repeated verification cannot leak
  persisted audio-only state between test cases or runs.
