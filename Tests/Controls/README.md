# Frozen comparison inputs

The converter, asset and clipboard tests retrieve these exact historical blobs by Git ID. They remain available in a full-history, single-branch clone of the candidate. They are never compiled into the shipped app. Use `git ls-tree HEAD:Tests/Controls` to check the pins. The live capture harness applies `input-main.patch` only to the original `6090f82` checkout to observe the baseline.

The separate `releases` benchmark additionally checks out the earlier optimization `b2012aa8b7b4486831ee4e6dcfe49cc6db526b74`. The Mac review workflow fetches full history across branches. No pull request checkout is required.
