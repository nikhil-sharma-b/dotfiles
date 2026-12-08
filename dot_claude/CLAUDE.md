# Git
- Commit messages: single-line subject only. No body, no trailers.

# Context gathering
- Delegate searches that span many files to an Explore subagent with `model: "haiku"`; read single known files directly.

# Reading output
- Return excerpts, not whole files: search with `rg -n`, then read the line ranges you need. Short files and files you are about to edit can be read whole.
- Run `git diff --stat` before a full diff, then diff only the files you need.
- Read the section of a reference doc you need, not the whole doc.
