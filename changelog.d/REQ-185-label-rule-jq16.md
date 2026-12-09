### Fixed
- The label `xaden-settings-accepted` never counted on runners with jq 1.6 (Ubuntu 22.04 images, common on self-hosted Forgejo runners): `label` is a jq keyword there, so the label rule did not compile, and the error was hidden. The rule now works with jq 1.6, and a missing jq or a jq error shows as a `WARNING: label rule:` line in the job log (REQ-185).
