### Fixed
- `xaden-settings.yml` on Forgejo sends the job token to the Forgejo instance, so it can fetch the pull request of a private repository, and treats a missing `jq` as "label not accepted" (REQ-187).
