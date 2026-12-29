# ArcadeData design system

[tokens.json](tokens.json) defines the colours, typography, spacing, radii, focus styles, and contrast pairs for Studio and the docs site. Use the generated [CSS](css/tokens.css) with your own markup and styles.

## Use the tokens in a front end

Run [vendor.sh](scripts/vendor.sh) from a clean checkout with Bash, Git, and either `sha256sum` or `shasum`. For Studio, run

```
scripts/vendor.sh ../arcadedb/studio/src/main/resources/static/css
```

For the docs site, use `../arcadedb-docs/src/css` as the destination. The script writes `arcadedb-tokens.css` with the source repository, commit, and SHA-256 of the CSS body in its header. Add `--json` to also copy `arcadedb-tokens.json` and its `.source` file.

Load the tokens before your own stylesheet and use the CSS custom properties.

```html
<link rel="stylesheet" href="css/arcadedb-tokens.css">
```

```css
body { background: var(--adb-color-bg); color: var(--adb-color-text); }
a { color: var(--adb-color-link); }
.btn-primary { background: var(--adb-color-brand); color: var(--adb-color-on-brand); }
.tab-active { color: var(--adb-color-brand-text); border-bottom: 2px solid var(--adb-color-brand); }
:focus-visible { outline: var(--adb-focus-width) solid var(--adb-color-focus); outline-offset: var(--adb-focus-offset); }
```

Make changes in this repository. The script checks the recorded hash before overwriting a copy. Use `--force` only to discard local edits.

In consumer CI, run `scripts/vendor.sh <dest> --check` against the pinned checkout to verify the CSS and any existing JSON copy without writing files. Use `--check --json` to require both files.

### Light and dark

The CSS follows `prefers-color-scheme`. Set `data-theme="light"` or `data-theme="dark"` on `<html>` for a manual override. Remove the attribute to follow the system again.

Use `--adb-color-brand` for fills, `--adb-color-on-brand` for their labels, and `--adb-color-brand-text` for text and icons on page backgrounds. Use `--adb-color-border-strong` for form fields and `--adb-color-brand-border` for controls filled or outlined in blue. Pair status colours with words or icons.

## Change a token

The [generator](scripts/tokens.py) and [contrast check](scripts/contrast.py) run with `uv` and need no extra packages.

1. Edit `tokens.json`. Static tokens need a value and description. Colours need a description, `light` and `dark` values in `#RRGGBB` format, and a role.
2. Update `pairs` for the intended uses. Each `text` or `ui` colour must appear as a foreground, and each `background` or `fill` colour as a background. Reserve `decoration` for purely decorative details.
3. Run `uv run scripts/tokens.py` to regenerate the CSS and `uv run scripts/contrast.py` to test both themes. The check applies WCAG 2.2 AA minimums of 4.5:1 for body text and 3:1 for large text, control borders, and focus rings.
4. Raise `version` for a change consumers would notice. Commit `tokens.json` and `css/tokens.css` together.

The [CI workflow](.github/workflows/check.yml) checks the generated CSS, runs the contrast check and its self-test, and tests the vendor script.

## Check the rendered pages

When adopting or updating tokens, compare screenshots of the affected pages before and after the change at 360, 768, 1280, and 1920 px in both themes. Test the system setting and both manual overrides.

- Check text and control contrast in context. The script covers only the pairs listed in `tokens.json`. Inspect gradients, images, and canvas content separately.
- Check that the page fits the viewport and that wide tables and code blocks stay usable. In Studio, include the query editor and table, graph, and JSON results.
- Tab through every control. Check that focus stays visible and that keyboard users can leave the editor.

## License

[Apache-2.0](LICENSE).
