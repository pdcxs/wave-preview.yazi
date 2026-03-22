# wave-preview.yazi

Preview waveforms of audio files in [Yazi](https://github.com/sxyazi/yazi).

**Only Support Windows Platform!**

Inspired by [audio-preview.yazi](https://github.com/gesellkammer/audio-preview.yazi), but this plugin view waveforms and only requires `ffmpeg`.

## Requirements

- `ffmpeg`
- `Timew New Roman` Font

## Installation

```bash
ya pkg add "pdcxs/wave-preview"
```

## Usage

Add this to your `yazi.toml`:

```toml
[plugin]
prepend_previewers = [
    { mime = "audio/*", run = "wave-preview" },
]
prepend_preloaders = [
    { mime = "audio/*", run = "wave-preview" },
]
```
