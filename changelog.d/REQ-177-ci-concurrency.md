### Changed
- The workflows `xaden project adopt` generates (`.github/workflows/xaden.yml` and `xaden-settings.yml`) cancel the older run of a pull request when a newer push or label event arrives; a push to the default branch is never cancelled. Projects that adopted earlier get the change from `xaden project pin` (REQ-177, issue 142).
