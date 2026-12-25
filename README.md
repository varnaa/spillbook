<p align="center">
  <a href="https://houseofvarnaa.com/spillbook/">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="brand/logo-on-dark.svg">
      <img src="brand/logo.svg" width="420" alt="Spillbook">
    </picture>
  </a>
</p>

<p align="center">A writing app for Mac that clacks like a real keyboard.</p>

<p align="center">
  <a href="https://github.com/varnaa/spillbook/releases/latest/download/Spillbook-1.6.dmg"><strong>Download for Mac</strong></a> |
  <a href="https://houseofvarnaa.com/spillbook/">Try it in your browser</a> |
  <a href="https://houseofvarnaa.com/spillbook/welcome.html">Read the docs</a>
</p>

<p align="center">
  <a href="https://houseofvarnaa.com/spillbook/#film"><img src="media/demo.gif" width="1000" alt="Typing in Spillbook. The keys speed up, then the same sentence is typed on eight keyboards in eight themes."></a>
</p>

<p align="center"><a href="https://houseofvarnaa.com/spillbook/#film"><strong>Play it with sound</strong></a></p>

For writers with ADHD, AuDHD or autism, and anyone who thinks faster than a blank page allows.

## Install

Spillbook 1.6 needs macOS 11 or later. It runs on Apple silicon and Intel Macs.

1. Open the download and drag Spillbook into Applications.
2. Open Spillbook. macOS blocks it, because it isn't signed with an Apple developer account. Click **Done**.
3. Open **System Settings**, then **Privacy & Security**, and scroll down to Security.
4. Next to the message about Spillbook, click **Open Anyway**. You do this once.

## What's in it

- **Fifteen keyboards.** Backspace has its own sound.
- **Eight themes**, from green terminal to rose letter paper.
- **Controls that fade** while you write. The line you're on stays near the middle.
- **A slash menu** for quotes, rules, highlighters, fonts, paper and ornaments.
- **A Writing Room** with prompts, repeated words, sentence rhythm, time stamps and Read Aloud.
- **Pages that save as you type**, as plain Markdown files.

## Build it from source

You need the Xcode command line tools (`xcode-select --install`).

```sh
scripts/build.sh   # makes build/Spillbook.app
scripts/test.sh    # runs the tests
```

## Privacy

Your pages stay on your Mac. The app has no account, no analytics and no network requests.

## Credits and licence

The sounds are by Thomas Lai, Hog Bay Software and others, listed in [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md). Spillbook is free under GPL-3.0.
