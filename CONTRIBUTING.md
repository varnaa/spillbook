---
tags: [writing, spillbook, contributing]
---
# Contributing

You need a Mac with Apple's command line tools (`xcode-select --install`). There is no Xcode project.

| Command | What it does |
| --- | --- |
| `scripts/build.sh` | builds `build/Spillbook.app` |
| `scripts/test.sh` | runs every test without showing a window or making a sound |
| `scripts/package.sh` | makes the disk image, zip and checksums in `dist/` |

- App code is in `Sources/`, one file per job. Tests are in `Tests/`.
- Format with `swift format format -i -r Sources Tests`.
- To try the app without touching your own pages, set `SPILLBOOK_DATA_DIR` to an empty folder.
- A change comes with a test. Run the tests before you open a pull request.
- A new sound needs a licence that allows sharing. Add it to `THIRD-PARTY-NOTICES.md`.
