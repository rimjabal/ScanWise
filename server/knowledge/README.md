# Knowledge base: reference documents

This folder holds the documents the AI is allowed to use. The server answers **only** from
passages of these documents, and every answer shows where it comes from (title, organisation,
date). If no passage matches a question, the server says it doesn't know instead of guessing.

**The team supplies the documents.** Nothing here was written by the AI. Before adding a
document, check its licence: prefer public sources (WHO, ministry of health, public food
composition tables).

## File format

One document = one `.md` or `.txt` file, UTF-8, anywhere in this folder (sub-folders are fine).
The file starts with a metadata block between two `---` lines, then the text:

```markdown
---
title: <title of the document>
organisation: <WHO, ADA, ESC/EAS, HAS…>
date: <year>
url: <link to the original document>
diseases: [hypertension]
language: en
---
First paragraph of the text, copied from the document…

Second paragraph…
```

| Field | Required | Meaning |
|---|---|---|
| `title` | yes | Title of the document, as shown to the user under the answer. |
| `organisation` | yes | Who published it (WHO, ADA, ESC/EAS, HAS, Ministère de la Santé…). |
| `date` | yes | Publication year or date (`2019` or `2019-03-01`). |
| `url` | no | Link to the original document. |
| `diseases` | yes | One or more of `diabetes`, `hypertension`, `cholesterol`, or `general` for the three. Example: `[diabetes, cholesterol]`. |
| `language` | yes | `fr`, `en` or `ar`: the language of the text. |
| `sample` | no | `true` only for test files. They are skipped unless `--include-samples` is given. |

`README.md` files are never indexed.

## Writing the text

- Keep only the useful parts: the recommendations and their explanations. Remove menus, page
  numbers, references lists.
- Separate ideas with an empty line. Each block of paragraphs (about 900 characters) becomes
  one passage; the shorter and clearer the paragraphs, the more precise the answers.
- A table (for example a food composition table) works best as one line per food:
  `<food> (100 g): <kcal> kcal, <protein> g protein, <carbs> g carbohydrates, <fat> g fat, <salt> g salt`,
  with the values copied from the source table.

## Adding, updating, removing a document

From the `server` folder, with the virtual environment active and Ollama running:

```powershell
python ingest.py
```

- **Add:** put the new file here, then run the command.
- **Update:** edit the file, then run the command. Its old passages are replaced.
- **Remove:** delete the file, then run the command. Its passages are removed.
- **Start again from zero:** `python ingest.py --reset`.

The app doesn't need any change or rebuild: the next answers use the new passages.
