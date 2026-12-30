# whisper.cpp

**Category:** Utilities / Media

**Homepage:** <https://github.com/ggml-org/whisper.cpp>

**Vendor:** ggml-org

**License:** [MIT License](https://github.com/ggml-org/whisper.cpp/blob/master/LICENSE)

**Source:** GitHub Release

**Profiles:** Full (not included in Basic profile)

**File Extensions:** `.wav`, `.mp3`, `.flac`, `.ogg`, `.aiff`, `.m4a`, `.aac`, `.opus`, `.wma`, `.amr`, `.mp4`, `.avi`, `.mkv`, `.mov`, `.m4v`, `.webm`, `.3gp`, `.wmv`

**Tags:** audio, conversion

**Needs:** ffmpeg

Speech to text that runs offline. Uses the models selected with WHISPER_MODELS in dfirws-config.ps1.

## Tips
The transcript is a lead, not evidence. Whisper can miss speech and add words that were never said, so listen to the important parts. Models are in C:\Tools\whisper-models. Names with kb- are trained for Swedish by the National Library of Sweden.

## Usage
Invoke-Transcription.ps1 sv <file> (or en, auto, or another language code)

## Sample Commands
- `Invoke-Transcription.ps1 sv recording.m4a`
- `Invoke-Transcription.ps1 auto recording.m4a`

## Right-click Actions

| Action | File types |
| --- | --- |
| Whisper (transcribe English) | `.wav`, `.mp3`, `.flac`, `.ogg`, `.aiff`, `.m4a`, `.aac`, `.opus`, `.wma`, `.amr`, `.mp4`, `.avi`, `.mkv`, `.mov`, `.m4v`, `.webm`, `.3gp`, `.wmv` |
| Whisper (transcribe, detect language) | `.wav`, `.mp3`, `.flac`, `.ogg`, `.aiff`, `.m4a`, `.aac`, `.opus`, `.wma`, `.amr`, `.mp4`, `.avi`, `.mkv`, `.mov`, `.m4v`, `.webm`, `.3gp`, `.wmv` |
