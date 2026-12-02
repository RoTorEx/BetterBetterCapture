# Capture and Voxray ownership

The recorder captures in its own process. The sandboxed application owns its
writer, source containers, lossless system/microphone CAF fragments, serial
final-audio processing, and session history. The nonsandboxed, Apple
Development-signed embedded XPC service owns only a fixed adapter to
`~/.toolbelt/voxray/bin/voxray`. It launches programs directly with arguments,
never through a shell. Its fixed CLI commands are version, profiles, submit, status and run. The
bridge can also verify the profile copy returned by a completed run.
The version adapter reads the CLI's existing JSON version command and normalizes
it into the bridge envelope. The UI labels the Voxray block with that installed
version; failure to discover it does not prevent profile loading or capture.
The bridge supplies a fixed PATH with Homebrew and standard command directories,
followed by MacWhisper's bundled CLI directories in `/Applications` and
`~/Applications`. Transcription therefore works without a shell alias or a
separately installed `mw` symlink when MacWhisper is in either location.
No XPC operation can stop capture or delete an original.

The Integrations page inside the menu-bar panel offers a name and a Voxray profile, including an
unassigned local recording. The name and profile remain editable during capture in both
recording modes. Stop freezes their current values before asynchronous shutdown
and finalization; subsequent menu changes apply to later captures. Clearing the
profile before Stop keeps that capture local, even if a profile is selected
while it finalizes. It can be filed later through the standalone Voxray CLI.
After Stop, the controls reset to an empty name, Unassigned destination,
Transcript on and Delete original recording off. Unassigned keeps the finished
file in BetterBetterCapture's output folder. A selected profile always receives
the recording, including a retained video copy for screen captures. Transcript
controls whether Voxray also creates `transcript.txt` in the same call folder.
The deletion choice applies only to recorder-owned files and is independent of
transcription. Both choices are saved with the session for retries after restart.
Profile discovery follows TOML declaration order, with default first; the UI
keeps that sequence and places Unassigned before it. Discovery failure never disables recording. Each
capture keeps its technical files in `_CaptureData/<UUID>` under the selected
output directory, separate from the eventual call name. Finished audio or video
appears directly in the output directory with a unique timestamp and capture ID.
Recovery exports also appear there. Existing UUID folders directly under the
output directory remain readable. If that output folder cannot be created, capture
falls back to the app's Application Support/Recordings and shows that path.
If neither destination works, Start fails visibly. Metadata failures do not
prevent media capture in an otherwise writable folder.

Starting is distinct from recording: the UI waits for capture startup and the
first successful audio-journal checkpoint (or first synchronized video write
when no audio source is enabled). Disk errors are polled during capture and
surface immediately. The first audio write is checkpointed; subsequent CAF
fragments close and synchronize at approximately two seconds of source audio,
with a final checkpoint at Stop. Hardware synchronization and directory-entry
synchronization are requested; unsupported hardware flush falls back to fsync.
An app crash stops capture and leaves the captured portion. It cannot continue
capturing after its own process dies, and no software can guarantee recovery
from failed storage hardware or preserve an uncommitted tail during power loss.

By default, the recorder retains its raw container, PCM fragments and finished
file after Voxray completes. Delete original recording opts into cleanup for
that capture. A failed
container-preservation rename does not invoke AVAssetWriter cancellation that
would delete the original.

Session records live in Application Support/CaptureSessions, with a second
`session.json` inside each recording folder. The folder bookmark preserves
access after relaunch. Restart marks unfinished captures as interrupted. The Integrations page shows only Voxray settings, with no recording list or
per-recording actions. Recovery support is retained internally and can export a new `Recovered-UUID.m4a` using the
separate source fragments and their recorded offsets, preserving originals.
Malformed registry entries are retained; folder metadata can rediscover missing
registry entries. Older loose recordings are not migrated automatically.

After a finalized audio/video file is synchronized, a separate task submits its
UUID, exact path, capture time in Europe/Warsaw, profile and name to Voxray.
Capture and the serial audio-processing queue do not await transcription.
Persistent session states distinguish original captured, final recording saved and transcript
ready. Failed jobs remain saved and can be retried with `voxray jobs run`. Accepted jobs can retry from
Voxray's snapshot even after its current config changes. Unassigned recordings
can be imported later with the standalone Voxray CLI.
Feedback remains an explicit separate Voxray command.

For an assigned profile, the Transcript checkbox chooses import-only or import
plus transcription. Import-only completes with the `stored` job stage and a
persisted `filed` state. Voxray extracts canonical audio from screen recordings
and saves the video alongside it. Transcription runs only when requested.
Refresh reconciles completed jobs by their capture ID. A pending original
deletion also rechecks the filed media. The standalone
Voxray CLI can import without transcription; it is a separate workflow.

The XPC adapter bounds short requests at 30 seconds and processing at two hours
plus shutdown margin. A client timeout, malformed response, unavailable binary,
helper interruption or unsupported contract leaves recorder originals intact.
Automatic filing requires the Voxray native job contract with video retention.
Voxray 0.7.2 extracts audio before storing a video. Importing a video with
no audio track fails at that step, even with Transcript off. The recorder
keeps the original and recovery media.

## Verification

`make check` runs SwiftLint, Xcode unit tests and a finite crash test. The crash
test compiles the production journal, records distinct nonzero PCM source
signals, SIGKILLs that bounded child before Stop, and decodes both sources with
ffmpeg. All child processes terminate, and test files are removed. Unit tests
cover raw retention, destination conflicts, recovery to a new M4A, restart,
metadata failure, synchronization failure, failed handoff/retry, malformed
contracts and timeout/reply races. They do not assert physical disk failure or
live microphone/remote-call capture.

A signed sandbox/XPC feasibility probe verified access to a test recording,
Voxray config, Voxray, MacWhisper CLI and ffmpeg. The full signed application
build and embedded helper pass strict codesign verification. Automated gates
passed 129 application tests and the finite two-source journal SIGKILL test.
Voxray's separate gates passed 81 Rust tests and its real CLI media workflow.

With explicit authorization to launch it, an isolated signed application was
exercised through its actual menu. It used a distinct bundle identifier and
preferences; its helper pointed to a private new CLI with profile destinations
redirected to a test library. Live system audio and MacBook microphone fragments
contained nonzero audio. Killing the XPC helper during capture did not stop the
recorder. Stop produced a playable AAC M4A; real MacWhisper WhisperKit
transcription reached the ready state and the menu displayed transcript ready.
Named Thira and default-named Aveni recordings reached their respective folders
with the capture date converted to Europe/Warsaw.

Killing the recorder during another live capture, then relaunching, displayed
the interrupted state. Recover audio produced a playable 10.47-second M4A while
all 13 original CAF/container files retained their SHA-256 hashes. Temporarily
removing the private CLI made handoff fail visibly while the recovered recording
remained saved. Restoring it and choosing Retry completed real transcription.
The tests used synthetic spoken audio, not a remote meeting; they do not certify
every device, screen/video mode, filesystem or power-loss condition. Self-review
checked capture ownership, atomic publication, source retention and retry.
No release or normal local installation was performed in this stage.

## Local filing and original deletion

For each new submission, the recorder looks up the current destination's
capabilities. Voxray 0.6 and later can inherit a global Google Drive setting,
so the recorder sends `google_drive: false` when `drive_supported` is advertised.
Older CLIs reject unknown request fields and receive the local-only request.
New requests always retain profile media and omit `transcript_only`.
Legacy recorder settings do not opt a capture into original deletion.
Unfinished Voxray jobs with immutable upload or media-discard settings are
left for manual import in Voxray. The recorder keeps their original files.

**Delete original recording** requires a completed import for the same capture
ID, source file and profile. The XPC service checks the call-folder ownership
marker, nonempty canonical audio and any requested transcript. It compares the
retained recording with the recorder's finished file byte for byte, using the
retained video for screen captures. Verification also runs when a completed
job is revisited after restart. The recorder then removes only its own media
and preserves session metadata. A failure before cleanup leaves the original
available. Retry Voxray repeats the check.
