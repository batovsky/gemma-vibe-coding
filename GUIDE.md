# Vibe Coding with Gemma 4 — Step-by-Step Guide

**GDG Cloud Berlin · Gemma Growth Sprint · July 16, 2026**

Today you'll build your **own browser mini-game**, written entirely by an AI that runs
**locally on your laptop** — no internet, no account, no cloud.

This guide is for absolute beginners. Just work through it step by step.

---

## ⚠️ DO THIS BEFORE THE EVENT (at home, on good Wi-Fi!)

> If 20 people try to download 7 GB on the venue Wi-Fi at the same time, nothing will work.
> **Please do these 2 steps at home beforehand.**

### Step 0.1 — Install Ollama

Ollama is the program that runs the AI locally.

- **Windows / Mac:** Go to https://ollama.com/download, download, and install (double-click, Next, Done).
- **Linux:** Open a terminal and paste:
  ```bash
  curl -fsSL https://ollama.com/install.sh | sh
  ```

### Step 0.2 — Download the AI model (~7 GB)

Open a terminal (Windows: "Command Prompt" or "PowerShell"; Mac: "Terminal") and type:

```bash
ollama pull gemma4:e2b-it-q4_K_M
```

Wait until it says "success". **Done.** You're ready.

**Your laptop needs:** at least 8 GB RAM, ~10 GB free disk. A GPU is NOT required
(it also runs on the CPU alone — tested, ~20 words/second).

---

## AT THE EVENT — Let's go

### Step 1 — Check that everything works

Open a terminal and type:

```bash
ollama run gemma4:e2b-it-q4_K_M "Say hello in 3 words"
```

If you get an answer (e.g. "Hello there friend") → **you're all set.** ✅
(On the first run the model may briefly "think" out loud — that's normal.)

Type `/bye` + Enter to leave the chat.

### Step 2 — Get the helper script

So you don't have to deal with long commands, there's a small script that sends
your wish to Gemma and saves the finished game file.

The organizer team will give you the file **`gen-game.sh`** (link/USB stick). Put it in a
new folder, e.g. `gemma-workshop`, and make it executable:

```bash
cd ~/gemma-workshop
chmod +x gen-game.sh
```

> **Windows without Bash?** Use the interactive path in Step 5 instead.
> **Note:** The script needs `python3` (pre-installed on Mac/Linux). If it's missing, the interactive path always works.

### Step 3 — Generate your first game

```bash
./gen-game.sh "a clicker game with a score counter and a reset button" my-game.html
```

After a few seconds it prints `written: my-game.html`.
**Gemma just wrote the entire code** — HTML, design, and game logic.

### Step 4 — Open the game in your browser

Double-click `my-game.html` — or in your browser press `Ctrl+O` and pick the file.
Your game runs. 🎉

### Step 5 — Iterate (this is the fun part!)

Now you improve your game by giving Gemma new wishes.
Just run the same command with a new wish — **overwrite the same file** and reload the browser (F5):

```bash
./gen-game.sh "same clicker game but add a +5 bonus button and make the score turn green above 10" my-game.html
```

Reload the browser → the change is there.

**Ideas to keep building:**
- "add a timer that counts down from 30 seconds"
- "add sound-like emoji feedback on each click"
- "change the theme to dark mode with neon colors"
- "turn it into a whack-a-mole game"

---

## 🐛 When something doesn't work (important!)

AI code isn't always perfect. That's normal — and fixing it is part of Vibe Coding.

### Problem: Blank page / game doesn't respond
The model may have made a small mistake in the code. **Here's how to find it:**

1. Open the developer console in your browser: press **F12** → "Console" tab.
2. Is there a red error message (e.g. `SyntaxError: missing )`)?
3. **Just hand the error back to Gemma:**

```bash
./gen-game.sh "This game has a JavaScript error: <PASTE ERROR TEXT HERE>. Fix it and keep everything else the same." my-game.html
```

Reload the browser — it's usually fixed then.
*(Tested: a Snake game had a bracket error; Gemma repaired it correctly on request.)*

### Problem: It takes a long time
Bigger games (Snake, Breakout) need some patience on the small model (up to ~1–2 min).
Start with simple games (clicker, reaction test) and grow them step by step.

### Problem: The answer contains text instead of only code
The script normally filters that out. If text still shows up,
add "Output ONLY the HTML code, nothing else." to your prompt.

### Emergency plan B (if Ollama won't run at all)
Open the **Gemma 4 WebChat** in your browser: https://huggingface.co/spaces/tylermullen/Gemma4
— runs without installation. Or team up with a neighbor.

---

## Difficulty levels — pick one

| Level | Game idea | Prompt starter |
|---|---|---|
| 🟢 Beginner | Clicker / reaction test | "a clicker game with a score counter" |
| 🟡 Medium | Snake, Memory, Pong | "a snake game playable with arrow keys" |
| 🔴 Pro | Breakout, small platformer | "a breakout game with paddle, ball and brick rows" |
| ✨ Bonus | Multimodal / agent | ask the organizers — Gemma can also analyze images |

**Want better quality?** There's a larger model (`gemma4:e4b-it-q4_K_M`, ~9.6 GB).
Slower, but often cleaner. Pull it in advance and replace `e2b` with `e4b` in the script.

---

## Show & Tell (last 20 min)

At the end everyone shows their game for **2 minutes**. No pressure — it's about fun and ideas.
Keep your game ready in the browser. 🚀

**Have fun building with Gemma!**
