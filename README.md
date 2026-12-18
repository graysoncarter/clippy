# Clippy

A small personal clipboard manager for macOS that lives in the menu bar.

- Keeps your last 50 copied text items, saved locally (`~/Library/Application Support/Clippy/clips.json`, readable only by you).
- Pin favourite snippets (with optional labels), copy with one click, delete anything sensitive.
- Search, Clear History, Open at Login.
- Open with the 📎 menu bar icon or **⌃⌥V**.
- Ignores clipboard writes marked temporary, auto-generated or concealed (dictation tools like Rhino, password managers like 1Password), and text that's pasted then immediately restored.

## Build

Needs only Apple's Command Line Tools (no Xcode):

```bash
./build.sh            # builds build/Clippy.app
./build.sh --install  # also copies it to /Applications and launches it
```
