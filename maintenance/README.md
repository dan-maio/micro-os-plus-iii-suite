# Maintenance

This folder holds the resources used to maintain the suite itself; they are
not part of the µOS++ runtime.

- `config/` - the configuration of the generated common files
  (`top-templates.json`), read by the `npm-packages-helper` templates
- `scripts/` - the maintenance scripts, written in Node.js, such as
  `update-submodules.mjs`, `update-changelog.mjs`, and the formatters; most
  are generated from the `npm-packages-helper` templates and must not be
  edited by hand
