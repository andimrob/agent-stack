## This cloud machine

- A startup hook runs `cloud-bootstrap`, which installs each repo's tools and packages through mise and prints a summary that starts with "cloud-bootstrap". If you have no such summary, run `cloud-bootstrap` yourself, with a 10 minute timeout, before you build, test or run code.
- Run it again when a tool or package is missing, or after you add a repo.
- If it skips a repo because of its owner, ask before you set that repo up.
- If a tool has the wrong version, put `mise exec --` in front of the command.
- Never install a package or tool release that is less than 24 hours old, and never add an exception to a repo's minimum release age. Ask first.
