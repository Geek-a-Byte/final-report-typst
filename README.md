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

## Compile the report

After installing the Typst CLI, run:

```sh
./watch.sh
```

Pushing to the `releases` branch runs GitHub Actions to compile `main.pdf` and
attach it to a dated GitHub Release. Each successful workflow run creates a
separate release.

The script searches the repository's `fonts/` directory, so the report's
fonts are available on Linux, macOS, and Windows without a system install.
