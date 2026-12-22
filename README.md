# Clippy

A small personal clipboard manager for macOS that lives in the menu bar.

<p align="center">
  <img src="docs/dropdown.png" alt="Clippy dropdown with pinned snippets and recent clipboard history" width="380">
  &nbsp;&nbsp;
  <img src="docs/snippet-editor.png" alt="Editing a pinned snippet in Clippy" width="380">
</p>

<p align="center"><sub>The dropdown (left) and editing a pinned snippet (right). Sample data.</sub></p>

- Keeps your last 50 copied text items, saved locally (`~/Library/Application Support/Clippy/clips.json`, readable only by you).
- Name or edit any item with the pencil button, whether you copied it or typed it in.
- Pin favourite snippets, copy with one click, delete anything sensitive.
- Search, Clear History, Open at Login.
- Open with the 📎 menu bar icon or **⌃⌥V**.
- Ignores clipboard writes marked temporary, auto-generated or concealed (dictation tools like Rhino, password managers like 1Password), and text that's pasted then immediately restored.

## Build

Needs only Apple's Command Line Tools (no Xcode):

```bash
./build.sh            # builds build/Clippy.app
./build.sh --install  # also copies it to /Applications and launches it
```
