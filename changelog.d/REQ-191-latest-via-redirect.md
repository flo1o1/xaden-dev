### Fixed
- `xaden core upgrade`, `xaden project pin --check`, the update check and the installer read the newest release from the redirect of `github.com/flo1o1/xaden-dev/releases/latest` instead of the GitHub API, whose limit of 60 lookups per hour per network made them fail with a bare `curl: (56) ... 403`. A failed lookup by hand now names the URL and the likely limit (REQ-191).
