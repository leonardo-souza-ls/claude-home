---
name: tldr
description: Summarize the last message or given text as a cowsay-style mascot bubble
disable-model-invocation: true
allowed-tools: Read
---

# tldr

Compress a message or text into a **tiny paragraph** (1-2 short sentences) that combines a TLDR and an ELI5: what it is + why it matters, in plain language anyone can understand. Render it as a cowsay-style speech bubble spoken by the mascot.

## Input

- `$ARGUMENTS` empty → summarize the **last assistant message** in this conversation.
- `$ARGUMENTS` is text → summarize that text.
- `$ARGUMENTS` is a file path → Read the file and summarize its content.

## Instructions

1. Identify the target content (per Input rules above).
2. Write the summary text (1-2 short sentences, max ~45 words) answering both:
   - **TLDR**: the core point or outcome, no detail lost that changes the takeaway.
   - **ELI5**: phrased so someone with zero context gets it — no jargon, no acronyms unless universally known.
3. Wrap the text to **max 54 chars per line**. Break on word boundaries only.
4. Output ONLY the bubble + mascot block, inside a plain fenced code block. No preamble, no bullets, no follow-up detail, no text after the block.

## Render format

Exact layout. Bubble width = longest wrapped line + 2 spaces of padding. Top and bottom rules are `_` repeated to that width. Every content line is padded with spaces to align the right border.

Single line of text:

```
 ________________________________________________________
< Nothing to summarize. Paste text or run after a reply. >
 --------------------------------------------------------
        \
         \
     _-----_
    |       |
    |--(o)--|
   `---------´
    ( _´U`_ )
    /___A___\
     |  ~  |
   __'.___.'__
 ´   `  |° ´ Y `
```

Two or more lines of text:

```
 _____________________
/ first wrapped line  \
| middle wrapped line |
\ last wrapped line   /
 ---------------------
        \
         \
     _-----_
    |       |
    |--(o)--|
   `---------´
    ( _´U`_ )
    /___A___\
     |  ~  |
   __'.___.'__
 ´   `  |° ´ Y `
```

The mascot art is fixed — copy it byte for byte, never redraw or "improve" it.

## Rules

- 1-2 sentences. If it does not fit, the summary is too ambitious — cut secondary detail, keep the takeaway.
- Plain words over technical terms; if a technical term is the subject itself, keep it but explain it inline in a few words.
- No em dashes.
- Keep the user's language (Portuguese in → Portuguese out).
- No backticks or code spans inside the bubble — they break the frame. Plain words only.
- Borders must line up. Count characters; do not eyeball it.

## Error handling

- No previous assistant message and no arguments → print the bubble saying: "Nothing to summarize. Paste text or run after a reply."
- File path given but unreadable → print the bubble naming the path and asking for text instead.

## Example

Input: a long technical explanation of why a React component re-renders due to inline object props.

Output:

```
 ____________________________________________________
/ The component keeps redrawing because it gets a    \
| brand-new object every render. Wrap that object in |
\ useMemo and React stops the waste.                 /
 ----------------------------------------------------
        \
         \
     _-----_
    |       |
    |--(o)--|
   `---------´
    ( _´U`_ )
    /___A___\
     |  ~  |
   __'.___.'__
 ´   `  |° ´ Y `
```
