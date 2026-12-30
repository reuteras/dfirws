# ffmpeg

**Category:** Utilities / Media

**Homepage:** <https://github.com/BtbN/FFmpeg-Builds>

**Vendor:** BtbN

**License:** [MIT](https://github.com/FFmpeg-Builds/FFmpeg-Builds/blob/master/LICENSE)

**Source:** GitHub Release

**Profiles:** Full (not included in Basic profile)

**File Extensions:** `.mp4`, `.avi`, `.mkv`, `.mov`, `.mp3`, `.wav`, `.flac`, `.ogg`, `.aiff`, `.m4a`, `.aac`, `.opus`, `.wma`, `.amr`, `.m4v`, `.webm`, `.3gp`, `.wmv`

**Tags:** audio, conversion

ffmpeg is a free and open-source multimedia framework for processing video and audio files. It can be used to convert between different formats, extract audio from video files, and perform various other multimedia processing tasks.

## Tips
Convert media or extract audio and frames from video evidence (ffmpeg -i in.mp4 -vf fps=1 frame%04d.png). ffprobe prints container and stream metadata. Convert a recording to WAV to open it in Audacity. A spectrogram can show edits, silence and hidden signals.

## Usage
ffmpeg -i input.mp4 output.wav

## Sample Commands
- `ffprobe recording.mp4`
- `ffmpeg -i recording.mp4 recording.wav`
- `ffmpeg -i video.mp4 -vf fps=1 frame-%04d.png`

## Right-click Actions

| Action | File types |
| --- | --- |
| ffprobe (container and streams) | `.mp4`, `.avi`, `.mkv`, `.mov`, `.mp3`, `.wav`, `.flac`, `.ogg`, `.aiff`, `.m4a`, `.aac`, `.opus`, `.wma`, `.amr`, `.m4v`, `.webm`, `.3gp`, `.wmv` |
| ffmpeg (sound to WAV in readwrite) | `.mp4`, `.avi`, `.mkv`, `.mov`, `.mp3`, `.wav`, `.flac`, `.ogg`, `.aiff`, `.m4a`, `.aac`, `.opus`, `.wma`, `.amr`, `.m4v`, `.webm`, `.3gp`, `.wmv` |
| ffmpeg (spectrogram PNG to readwrite) | `.mp4`, `.avi`, `.mkv`, `.mov`, `.mp3`, `.wav`, `.flac`, `.ogg`, `.aiff`, `.m4a`, `.aac`, `.opus`, `.wma`, `.amr`, `.m4v`, `.webm`, `.3gp`, `.wmv` |
