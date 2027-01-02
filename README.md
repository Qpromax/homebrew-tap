# Qpromax Tap

## How do I install packages?

`brew install qpromax/tap/<package>`

You can also run `brew tap qpromax/tap` and then install by name.
If a formula and a cask share a name, use `brew install --cask` to select the cask.

Or, in a `brew bundle` `Brewfile`:

```ruby
tap "qpromax/tap"
brew "<formula>"
cask "<cask>"
```

## Documentation

`brew help`, `man brew` or check [Homebrew's documentation](https://docs.brew.sh).

## Updating formulae

For formulae that download GitHub Release assets, the version to sync is stored in
`.github/versions/<formula>` (for example `.github/versions/title` or
`.github/versions/emboss`).

Change the version in that file and push to `main`. The `Update Formulas` workflow
fetches the matching GitHub Release, updates every platform URL and `sha256` in
`Formula/<formula>.rb`, then commits and pushes the changes to the current branch.

You can also run the `Update Formulas` workflow manually and provide a `formula`
name and an optional `version`. If a formula has an explicit `version "..."` stanza,
the workflow uses that value and keeps it in sync. Prefer `.github/versions/<formula>`
when the release URLs already contain the version, because Homebrew treats a
matching explicit `version` as redundant.

Formulae without GitHub release asset URLs, such as `head`-only formulae, are skipped.
