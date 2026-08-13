# Renaming for a Future Release

The current module is deliberately `localdev/moon-http-range` at version
`0.1.0-dev`. A future owner can prepare a public release by:

1. selecting the final namespace and version;
2. changing `name` and `version` in `moon.mod`;
3. updating imports in the CLI and four examples;
4. updating the module and status text in `README.md`;
5. updating the CLI version text and `library_version()`;
6. running `scripts/verify_all.ps1` again.

Identity, repository, homepage, and publishing fields should only be added after
their final values are known. This MVP intentionally contains none of them.
