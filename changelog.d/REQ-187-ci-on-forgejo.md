### Changed
- The generated `xaden.yml` runs on Forgejo Actions too: it installs ShellCheck and gitleaks into a folder of the job instead of with `sudo`. `xaden project pin` keeps the runner label of your workflows in its `-dist` candidates (REQ-187).
