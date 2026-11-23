#!/data/data/com.termux/files/usr/bin/bash
# Save and upload your PULSE project in one step.
# Usage:  ~/avatar/git_sync.sh "what you changed"
# First time only: see the setup steps in the chat.

cd "$HOME/avatar" || { echo "Folder ~/avatar not found."; exit 1; }
if [ ! -d .git ]; then echo "Git is not set up yet. Follow the setup steps first."; exit 1; fi

MSG="${1:-Update $(date '+%Y-%m-%d %H:%M')}"

echo "== Changes:"
git status --short
if [ -z "$(git status --porcelain)" ]; then
  echo "Nothing to save."; exit 0
fi

git add -A
git commit -q -m "$MSG" && echo "Saved: $MSG"

if git remote get-url origin >/dev/null 2>&1; then
  git push -q origin HEAD && echo "Uploaded to GitHub." || echo "Upload failed. Check your internet and token, then run: git push"
else
  echo "No GitHub link yet. Saved on the phone only."
fi
echo "== Last 5 saves:"
git log --oneline -5
