# Git
- Commit messages: single-line subject, then a blank line and the Claude `Co-Authored-By` trailer. Nothing else in the body.

# FigCraft
- Before committing a `.figcraft` file, delete every saved version (`version.list`, then `version.delete` each) and save. FigCraft autosaves a ~full-document version every 30 minutes and no preference turns it off.

# Context gathering
- Delegate searches that span many files to an Explore subagent with `model: "haiku"`; read single known files directly.

# Reading output
- Return excerpts, not whole files: search with `rg -n`, then read the line ranges you need. Short files and files you are about to edit can be read whole.
- Run `git diff --stat` before a full diff, then diff only the files you need.
- Read the section of a reference doc you need, not the whole doc.
