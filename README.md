# Subtitle Edit 5 add-ons

> **Unofficial add-ons.** These are not part of Subtitle Edit and are not supported by its developers. Please don't report problems with them to the Subtitle Edit project; open an issue here instead. Subtitle Edit is © Nikolaj Olsson, MIT license.

Two add-ons for Subtitle Edit 5. The installer asks which you want: one, the other, or both.

| Add-on | What you get |
|---|---|
| **AI review in Batch convert** | **AI review (proofread)** in Tools → Batch convert: proofread a whole folder of subtitles unattended |
| **Improve time codes add-ons** | **Improve time codes (forced alignment)** in Batch convert, plus **Accept all** and a **Show** filter in the Improve time codes window, plus a CPU / Vulkan / CUDA prompt before Crisp ASR is first downloaded |

## Install

You need **Windows**, **Git** (`winget install Git.Git`) and the **.NET 10 SDK** (`winget install Microsoft.DotNet.SDK.10`), plus a normal Subtitle Edit 5 install.

1. Download this repository (**Code → Download ZIP**) and unzip it anywhere, for example `C:\SE-addons`. Keep all the files together.
2. Close Subtitle Edit.
3. Run `install-addons.cmd`, pick **1**, **2** or **3**, and approve the Windows prompt.

The installer downloads the Subtitle Edit source and adds your add-ons to the newest Subtitle Edit 5 release or beta. It builds it the way the official installer does and copies it over `C:\Program Files\Subtitle Edit`. Your previous `SubtitleEdit.exe` is kept in `backup\`. Settings, models and downloads in `%AppData%\Subtitle Edit` are not touched.

- **Skip the question:** `install-addons.cmd -Addons ai`, `-Addons timecodes` or `-Addons both`.
- **Build without installing:** add `-BuildOnly`. The build goes into `publish\`.
- **Other install folder:** add `-InstallDir "D:\Apps\Subtitle Edit"`.
- **Want both add-ons?** Pick **3**. Each run rebuilds Subtitle Edit from scratch, so running the installer once for each add-on leaves you with only the last one.
- **Updating:** run the installer again when a new Subtitle Edit comes out. `Help → Check for updates` installs the official build, which has none of these add-ons.
- **If something fails:** when the add-ons no longer fit a new version, or the build fails, the installer stops and **installs nothing**. Details are in `install.log` and `build.log`.
- **Older instructions:** `install-batch-ai-review.cmd` still works. It is the same as `install-addons.cmd -Addons ai`.

---

## AI review in Batch convert

Adds **AI review (proofread)** to **Tools → Batch convert**. Each file is reviewed exactly as the **Tools → AI review** window would review it, with the engine, model, prompt and context last used there.

**What gets applied:**
- Every fix the window ticks by default is applied.
- Left unapplied (and written to the tools log):
  - fixes the window flags as a large change, or as barely resembling the line (usually a misnumbered reply)
  - fixes that only change the capitalization inside `[sound descriptions]`
- A file the engine could not fully review is reported as **failed** and not saved half done. Causes: unreachable engine, timeout, or no usable reply after a retry.
- It runs after the other text functions (Fix common errors, Remove formatting, …) and before timing functions.

**Also new:** the AI review window gets an **Extra request JSON** box for OpenAI-compatible engines. Whatever you put in it is merged into every request.

**Tools log:** each file gets a line in `%AppData%\Subtitle Edit\tools-log.txt` like
`Batch AI review: <file>: applied N fix(es), left M flagged fix(es) unapplied`

**Use:**
1. Set up the engine once in **Tools → AI review** and run it on one file to check the results.
2. In **Batch convert**, tick **AI review (proofread)**, add your files and convert.
3. Do 2–3 files first and compare them with the originals.

Batch convert can save over the source files, so keep copies of the originals.

### Setup tips from testing (Qwen on vLLM, OpenAI-compatible)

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

---

## Improve time codes add-ons

### Batch convert: Improve time codes (forced alignment)

Re-times every subtitle in a batch against the **video with the same name** (`Movie.srt` + `Movie.mkv`), unattended. It's meant for a whole season of SDH subtitles extracted from Blu-ray or DVD, or for speech-to-text output.

- It uses the **settings last used in Tools → Improve time codes**: aligner, Isolate speech first, Check with speech to text, and so on. Set those up once in the window first. This also downloads the engine and models.
- It accepts every suggested change, including the lines the window would ask you to check, with one exception: **"Heard where it was"** lines keep their time. On those lines speech-to-text heard the line where it already was, which contradicts the aligner.
- It never stops to ask anything. A missing engine, model or video, or failed audio extraction, becomes that file's error, and the rest of the batch carries on.
- It uses cached shot changes for a video if there are any.
- It runs after the text functions (and after AI review, if you have both), so the aligner works from corrected text. It runs before Beautify time codes and Snap to frames.

### Improve time codes window

- **Accept all**: ticks every line with a proposed move, including the lines left unticked for checking. "Heard where it was" lines are left alone.
- **Show:** filter: buttons with counts that list only the lines in the groups you pick: `All · Large move · Heard where it was · Kept – shift too large · Kept – aligner failed`. Previous/next and Shift+F7/F8 step through the listed lines only.
- **Crisp ASR build prompt**: when Improve time codes downloads Crisp ASR for the first time, it now asks for CPU, Vulkan or CUDA, as Speech to text does. Without this, the download quietly takes the default, the Vulkan build.

**Tested:** Windows 11, Crisp ASR with Check with speech to text and Isolate speech first on, whole TV seasons of English SDH extracts at a time.
