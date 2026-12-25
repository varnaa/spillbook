<p align="center">
  <a href="https://houseofvarnaa.com/spillbook/">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="brand/logo-on-dark.svg">
      <img src="brand/logo.svg" width="420" alt="Spillbook">
    </picture>
  </a>
</p>

<p align="center">A neurodivergent-friendly sensory writing app for Mac.</p>

<p align="center">
  <a href="https://github.com/varnaa/spillbook/releases/latest/download/Spillbook-1.0.dmg"><strong>Download for Mac</strong></a> |
  <a href="https://houseofvarnaa.com/spillbook/">Website</a> |
  <a href="https://houseofvarnaa.com/spillbook/welcome.html">Read the help</a>
</p>

https://github.com/user-attachments/assets/f70cb903-9f94-4571-8a9c-d05212ef3c4c

Just dump your thoughts and move on. It has sounds, colours, and paper to make writing feel good.

## What it does

- There is nothing to measure. Just spill your thoughts and close it.
- The `/` menu holds 49 things: quotes, rules, highlighters, fonts, ornaments, paper textures and big first letters.
- Eight themes. Fifteen keyboards that soften when you type fast.
- Five tools for when you are stuck: prompts, repeated words, sentence lengths, date and time, reading aloud.

![The / menu opening and changing a page.](media/slash-menu.gif)

Highlighters, chapter ornaments, big first letters, title dividers, quotes and rules, signature:

![Six things from the / menu, one after another.](media/features.gif)

Seven fonts:

![The seven fonts, one after another.](media/fonts.gif)

Eight themes:

![The eight themes, one after another.](media/themes.gif)

## Installing

You need macOS 11 or later, on Apple silicon or Intel.

1. Open the file. Drag Spillbook into Applications.
2. Open Spillbook. macOS blocks it. Click **Done**.
3. Open **System Settings**, then **Privacy & Security**. Scroll down to Security.
4. Find the Spillbook message. Click **Open Anyway**. Confirm with your password or Touch ID.

macOS blocks Spillbook because it is not signed with an Apple developer account. You allow it once, then it opens normally.

## Building from source

Run `xcode-select --install` to get the Xcode command line tools.

```sh
scripts/build.sh
scripts/test.sh
```

## Privacy

There is no account.

## Credits and licence

Writing Examples was part of the inspiration for Spillbook. My friend Aachman introduced me to [Writing Examples](https://writingexamples.com/) and I’m grateful. He is building [Dreamy](https://dreamywriting.com/), so check it out if you want a proper writing tool.

Sounds are by Thomas Lai, Hog Bay Software and others, all listed in [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md). Spillbook is free under GPL-3.0.
