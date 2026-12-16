# Subtitle Edit 5: batch AI review

> **Unofficial add-on.** This is not part of Subtitle Edit and not supported by its developers. Please don't report problems with it to the Subtitle Edit project; open an issue here instead. Subtitle Edit is © Nikolaj Olsson, MIT license.

Adds **AI review (proofread)** to **Tools → Batch convert**, so a whole folder of subtitles can be proofread unattended with the same engine, model and prompt as **Tools → AI review**.

## What it does

- Each file is reviewed exactly as the AI review window would review it. Every fix the window ticks by default is applied.
- Left unapplied (and written to the tools log):
  - fixes the window flags as a large change, or as barely resembling the line (usually a misnumbered reply)
  - fixes that only change the capitalization inside `[sound descriptions]`
- A file the engine could not fully review is reported as **failed** and is not saved half done. Causes: unreachable engine, timeout, or no usable reply after a retry.
- It runs after the other text functions (Fix common errors, Remove formatting, …) and before timing functions such as Beautify time codes.
- The AI review window gains an **Extra request JSON** box for OpenAI-compatible engines. Whatever you put in it is merged into every request (see the setup tips).
- Each file gets a line like this in `%AppData%\Subtitle Edit\tools-log.txt`:
  `Batch AI review: <file>: applied N fix(es), left M flagged fix(es) unapplied`

## Install

You need **Windows**, **Git** (`winget install Git.Git`) and the **.NET 10 SDK** (`winget install Microsoft.DotNet.SDK.10`), plus a normal Subtitle Edit 5 install.

1. Put this folder anywhere, for example `C:\SE-batch-ai-review`. Keep the `.patch` file next to the scripts.
2. Close Subtitle Edit.
3. Run `install-batch-ai-review.cmd` and approve the Windows prompt.

The script downloads the Subtitle Edit source, applies the patch to the newest Subtitle Edit 5 release or beta, builds it the way the official installer does, and copies it over `C:\Program Files\Subtitle Edit`. Your previous `SubtitleEdit.exe` is kept in `backup\`. Settings, models and downloads in `%AppData%\Subtitle Edit` are not touched.

- `install-batch-ai-review.cmd -BuildOnly`: build into `publish\` only, install nothing.
- `install-batch-ai-review.cmd -InstallDir "D:\Apps\Subtitle Edit"`: install somewhere other than Program Files.
- **Updating:** run the script again when a new Subtitle Edit comes out. `Help → Check for updates` installs the official build, which does not have this function.
- If the patch no longer fits a new version, or the build fails, the script stops and **installs nothing**. Details are in `install.log` and `build.log`.

## Use

1. Set up the engine once in **Tools → AI review**, and run it on one file to check the results. Batch uses whatever that window last used: engine, URL, model, prompt, Context and Extra request JSON.
2. In **Tools → Batch convert**, tick **AI review (proofread)**, add the files and convert.
3. Try 2–3 files first, compare them with the originals, then do the rest. Batch saves over the source files if Batch convert is set up that way, so keep copies of the originals.

## Setup tips from testing (Qwen on vLLM, OpenAI-compatible)

- **Prompt.** The built-in prompts ask the model to fix grammar, so a model will "correct" natural spoken dialogue ("You going to hell" → "You're going to hell"). For subtitles that must match what is said, a stricter prompt worked much better. This one took a test episode from 15 suggested edits to 1, the real one:

```
You are proofreading {language} SDH subtitles. They are a verbatim record of what is spoken: the words must stay exactly as said.

Fix only:
- misspelled words and obvious typos
- missing or wrong punctuation
- a missing capital at the start of a sentence, or a lowercase "i" used as a word

Never:
- add, remove, reorder or replace words, even when the speech is informal, ungrammatical or dialect ("That his stuff?", "You going to hell", "So's you know" stay as they are)
- change names or nicknames
- change stutters or cut-off words ("I'll tea… I'll teach you" stays)
- change the "- " dialogue dash at the start of a line, or speaker labels like [John]
- change the capitalization of sound descriptions in [brackets]; inside brackets fix spelling only
- change the capitalization of any other word: names, groups, gangs, drugs and products stay exactly as written
- split one sentence into two across a line break, or capitalize a line that continues the SAME speaker's sentence from the previous line (a "- " dash means a new speaker, whose sentence starts with a capital)

Keep all formatting tags and line breaks exactly as they are. If a line has no real error, leave it unchanged.
```

- **Thinking models.**
  - With thinking fully on, an occasional request ran past Subtitle Edit's 15-minute limit.
  - With thinking off (`{"chat_template_kwargs": {"enable_thinking": false}}`), it was fast but ignored the prompt rules.
  - What worked: thinking on with a cap, `{"max_tokens": 8192}` in **Extra request JSON**. A full TV season ran with no timeouts.
- **Context** (in AI review → Edit prompt): list unusual names and spellings for the show. The **Generate** button can draft the list. Clear it before reviewing a different title.
- **Still spot-check.** In testing, about 1 in 5 accepted fixes was wrong or debatable.
