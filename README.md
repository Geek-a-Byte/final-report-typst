# Final report

## Install Typst

On macOS with Homebrew, run:

```sh
./install-typst.sh
```

You can also install directly with `brew install typst`.

On Windows, run this in PowerShell or Command Prompt with WinGet:

```powershell
winget install --id Typst.Typst
```

For other installation options, see the [official Typst installation guide](https://github.com/typst/typst#installation).

## Build locally

After installing the Typst CLI, build the PDF and the HTML webpage with:

```sh
./build.sh
```

The outputs are `build/main.pdf` and `build/site/index.html`. The HTML export
uses Typst's experimental HTML feature, so its web layout differs from the
IEEE-style paged PDF and may change as Typst develops HTML support.

## Publish the report

The `Publish report PDF` workflow runs when `releases` advances. It builds both
formats, attaches the PDF to a dated GitHub Release, and deploys the HTML page
to GitHub Pages. To publish the current `main` branch, commit all changes and
run this Bash script on macOS or Linux:

```sh
./publish.sh
```

The script pushes `main` to `origin/main`, then fast-forwards
`origin/releases` to that same commit. A non-fast-forward push stops safely;
merge the desired `main` changes into `releases` and push that branch to
trigger the workflow manually.

Once GitHub Pages is enabled for the repository, the webpage will be at
https://cs6341-robotics-group5.github.io/final-report-typst/.

**Pages prerequisite:** this repository is private, and GitHub currently
rejects Pages enablement for it on the connected plan. GitHub Free supports
Pages for public repositories; private repositories require an eligible paid
plan. A Pages site is publicly accessible, so making this repository public
would also expose its full Git history. Resolve this in the repository or
organization settings before running `./publish.sh`.

The script searches the repository's `fonts/` directory, so the report's
fonts are available without a system install.
