# Clippy

A small personal clipboard manager for macOS that lives in the menu bar.

<p align="center">
  <img src="docs/desktop.png" alt="Mock-up of a Mac desktop with Clippy open from the menu bar next to a notes window" width="100%">
</p>

<p align="center"><sub>Clippy open from the menu bar. Desktop mock-up with sample data.</sub></p>

<p align="center">
  <img src="docs/demo.gif" alt="Animated demo: copy a tracking number, paste it, then hours later copy it again from Clippy and paste it into a message" width="100%">
</p>

<p align="center"><sub>Copy something once, then get it back from Clippy hours later. Animated mock-up with sample data.</sub></p>

<p align="center">
  <img src="docs/dropdown.png" alt="Clippy dropdown with pinned snippets and recent clipboard history" width="380">
  &nbsp;&nbsp;
  <img src="docs/snippet-editor.png" alt="Naming a copied item in Clippy" width="380">
</p>

<p align="center"><sub>Up close: the dropdown (left) and naming a copied item (right).</sub></p>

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
