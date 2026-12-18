# Security

EasyNewFile has two parts:

- **The Finder extension** runs sandboxed inside Finder's extension host. It can't read or write your files.
  It builds the right-click and toolbar menus, and for each click opens an `easynewfile://run` link with the
  entry's id, the folder and the selected items.
- **The app** (in the menu bar, not sandboxed) does the work: it creates the new file, copies paths to the
  clipboard or opens items in the app the entry names.

## What stops other apps from using the link

Any app can open an `easynewfile://` link. The app runs one only if it carries a random token that the app
creates and stores in the shared app-group settings, which macOS keeps from other apps unless you allow
them access. A link without the right token is ignored. Even with the token, a link can only run one of the
entries you set up in Settings, on the folder and items it names: creating a new file (empty or a copy of
the entry's template, never replacing an existing file), copying paths, or opening the items in the app
that entry names.

## Permissions

- **Automation (Control Finder):** used for keyboard shortcuts and the toolbar button, to ask Finder which
  folder is open and what is selected, and to select a new file.
- **Accessibility (optional):** used only to press Return in Finder after creating a file, so its name is
  ready to edit.

## Reporting a problem

Report security problems privately through GitHub's private vulnerability reporting:
https://github.com/S4kr0s/EasyNewFile/security/advisories/new. Please don't open a public issue for them.
Other bugs go to the issue tracker.
