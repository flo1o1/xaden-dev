### Fixed
- `xaden project adopt --plan` in a repository without a commit no longer fails now and then with exit 141 on macOS: the working tree is copied through a file, not a tar-to-tar pipe.
