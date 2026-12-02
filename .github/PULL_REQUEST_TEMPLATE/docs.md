## What changes in the docs

<!-- Which pages, and what a reader gets from them now. -->

## Evidence

- [ ] `make docs` builds clean in strict mode (no warnings, no broken links)
- [ ] New pages are in the `nav` of `mkdocs.yml`
- [ ] Links work both on GitHub and on the site (`tools/docs_stage.sh` rewrites repo paths)
- [ ] Mermaid diagrams and images render (checked on the built site, or in the PR's docs build)
- [ ] Facts match the code: names, keys, numbers and file paths checked

## Checklist

- [ ] Plain, specific language; the project says openly that it is made with Claude
- [ ] No secrets or personal data (the hooks and CI leak scan check this)
- [ ] Squash-merge title is one line: `docs(scope): summary`
