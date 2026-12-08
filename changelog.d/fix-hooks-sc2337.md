### Fixed
- The commit-msg and pre-commit hooks read grep input from a here-string instead of a pipe, so `grep -q` cannot fail them under `pipefail` by a race (ShellCheck 0.12, SC2337).
