---
name: readable-bulk-text
description: >-
  Makes feeds, lists, tables, dashboards, cards, titles, changelogs, and
  notification summaries easy to scan in bulk. Use when generating or editing
  3+ parallel text items for humans to skim (e.g., session titles, issue
  summaries, review theme cards, status feeds, release notes, UI copy lists),
  or when writing LLM prompts and schemas that produce repeated text at scale.
  Does not apply to single long-form prose documents or essays.
---

# Readable bulk text

Apply these five principles whenever you generate, rewrite, or build prompts
for a set of parallel text items that humans will scan in bulk.

## Step 1: Lock the item contract before writing

Before writing any item (or any prompt that generates items), define this
five-line contract for the entire set:

1. **Subject and tense:** Keep active Subject -> Verb -> Object (NVN). If every
   item shares the same subject (e.g., the agent, the user, the system), drop
   the subject and start with the verb. Pick one tense for the whole set:
   - Continuous (`-ing`) for active/ongoing work (e.g., session titles)
   - Past (`-ed`) for completed logs or changelogs
   - Present for live state, headlines, or ongoing user sentiment
   - Imperative for checklists or next actions
2. **First two words:** Identify what distinguishes each item from its siblings
   and put it in the first 1 to 2 words. Strip shared boilerplate prefixes
   (e.g., "The issue reports that", "Your order #1001 has"). If a status label
   is the primary differentiator, place it first as a uniform prefix
   (`Shipped: ...`), then follow active NVN inside the clause.
3. **Slot template:** Define one exact component sequence for every item
   (e.g., `[Users] [sentiment verb] [core claim], e.g., [one concrete example].`)
   and set a tight word-count band (within ~25% across items).
4. **Canonical glossary:** Pick one term per concept and reuse it everywhere
   (never alternate "issue" / "ticket" / "page", or "app" / "client" / "tool").
5. **Fixed verb palette:** Match verb connotation to the artifact's purpose
   using a small, fixed set of clearly valenced verbs instead of neutral
   openers or varied synonyms:
   - Feedback dashboards: `love` / `enjoy` (praise), `complain` (problems),
     `request` (asks)
   - Incident/triage feeds: `blocks`, `breaks`, `degrades`, `slows`, `warns`
   - Changelogs: `Fixes`, `Adds`, `Removes`, `Speeds up`

## Step 2: Apply the five rules

1. **No passive voice or garden-path starts.**
   - Avoid: `Login bug fixed by the agent`
   - Prefer: `Fixing the login bug` (shared subject) or `Agent fixed the login bug`
2. **Never waste the opening on repeated words.**
   - Avoid: `Your order #1001 has shipped` / `Your order #1002 was delivered`
   - Prefer: `Shipped: Bounty Essentials...` / `Delivered: USB-C cable...`
3. **Keep every item structurally identical.**
   - Avoid mixing nouns (`KV persistence`), imperatives (`Fine-tune model`),
     and gerunds (`Switching to main`) in one list.
   - Prefer one form across all rows: `Persisting KV...`, `Fine-tuning model...`,
     `Switching to main...`
4. **Use variation only for real data differences.**
   - Never add an ad-hoc detail (an app version, locale, or side caveat) to
     prose on only one item; readers assume the other items lack it.
   - If a detail genuinely varies and matters, put it in a dedicated structured
     field/column shown on every item.
   - Move numeric comparisons (counts, scores, percentages) out of prose into
     bars, badges, or table columns. Push secondary details to drill-down views.
5. **Signal sentiment in the opening verb.**
   - Avoid burying complaints under neutral or positive leads
     (`Chess is a popular new draw, though users report...`).
   - Prefer leading with the net signal (`Users enjoy chess but complain about...`
     or `Users complain about chess bugs, e.g., ...`).

## Step 3: Batch-audit the whole set at once

After drafting all items, scan the full list vertically (never item by item):

- **First-2-words test:** Read only the first two words of every row. Can you
  tell the items apart immediately?
- **Grammar test:** Do all items share the same subject rule, voice (active),
  and verb tense?
- **Glossary test:** Is every repeated concept named with the exact same word?
- **Slot & length test:** Do all items have the same slots and similar length,
  with no stray one-off metadata tucked into prose?
- **Connotation test:** Do the verbs alone tell a skimmer whether each item is
  good news, bad news, or a request?

Fix every outlier before returning the result.

## When writing prompts or code that generate bulk text

Do not just paste "make it readable" into a system prompt. Bake the contract
into the implementation:

- Specify the exact slot template, allowed verb palette, canonical terms, and
  max word count in the prompt or structured output schema.
- Include 3 parallel few-shot examples that follow the exact template.
- Keep counts, severities, versions, and tags in separate structured fields
  rendered by the UI (bars, badges, columns) rather than inside free-text
  summary fields.
