# Chart Editor

[Open the browser demo](https://abap-documents.github.io/app-chart-editor/) · No SAP login required. Reload to reset the example.

Choose a bar, line, area, pie or donut chart. Enter data or open a UTF-8
CSV file without a header. Use one category per line
with one or two semicolon-separated numbers (dot decimal, two decimals).
Preview the SVG and export its source or the ABAP that builds it. A filled second
series needs a third column except on pie and donut charts.

**SVG source** downloads `chart.svg.txt` as plain text. abap2UI5 blocks direct SVG downloads.

![Example screen](docs/example.png)

## Run in SAP

Install the following dependencies with abapGit, then this repository in its
own package. The links point to the revisions used for verification.

- [abap2UI5](https://github.com/abap2UI5/abap2UI5/tree/24a7703b76542c03cdf1b88826843f39f2b34adf)
- [ui-toolkit](https://github.com/abap2UI5-addons/ui-toolkit/tree/c5ce28796af47fb71d4bfbec6ece95b40ee49ef9)
- [abap-pdf](https://github.com/abap-documents/abap-pdf/tree/e4b918752381bdd4ea283829914822ae45dd4fc0)
- [abap-chart](https://github.com/abap-documents/abap-chart/tree/e635606e3e493f63810d200a80b1438b027c3655)

Open `?app_start=z2ui5_cl_chart_editor` on your abap2UI5 endpoint.
Choose **Example** to replace the current work with the sample. Edits live
in the current app session. Download your work before leaving. Uploaded files
are processed on your ABAP system. Use trusted inputs only.

## Development

Run `npm ci` and `npm test` with Node.js 22 and Git. The scripts fetch
the revisions in [.github/upstream.json](.github/upstream.json) under
`.deps`, check Standard ABAP 7.50 syntax and UI5 controls, and run the
app's ABAP Unit tests on the transpiled framework. Run `npm run test:unit`
to repeat just the ABAP tests.

## Browser demo

The [PDF editor](https://github.com/abap-documents/app-pdf-form-editor) provides
the browser bootstrap and webpack configuration (MIT, see web/LICENSE).
The ABAP runs in the tab using an in-memory database. OpenUI5 loads from
its CDN. Use sample data and download any results before refreshing.

With Node.js 22 and Git installed, run the following from the repository root.

```sh
cd web
npm ci
npm run build
npx playwright install chromium
npm test
npm run serve
```

## Document tools

[Studio](https://abap-documents.github.io/app-document-studio/) · [Guides](https://abap-documents.github.io/docs/) · [Templates](https://github.com/abap-documents/templates)

The shared workflows check Standard ABAP 7.50 syntax, transpiled unit tests and Chromium. SAP runtime compatibility and physical output remain unverified.

Use Trend example for two axes. Enter YYYYMMDD, volume and rate separated by semicolons. Leave gaps empty. Palette switches the primary color in standard charts. Open the exported PDF to check the vector rendering. Use CSV from Excel or [abap2xlsx](https://github.com/abap2xlsx/abap2xlsx) to prepare data.

### ABAP versions

The compatibility workflow checks Cloud syntax and rewrites a copy for Standard ABAP 7.02. Run `npm ci && npm run prepare:deps && node scripts/compat.mjs` locally. Use the generated `702` branch with the corresponding [dependency revisions](.github/702.json) on older systems. Syntax checks do not verify SAP activation, UI5 runtime or platform-specific APIs.

PDF preview embeds the chart as a vector PDF. Excel ABAP downloads a program fragment for the chart data including missing measurements. Install [abap2xlsx](https://github.com/abap2xlsx/abap2xlsx/tree/ec592a416f3876d96f9d815f6478cce267297d16) separately and handle its exceptions in your application. The browser does not run abap2xlsx.

Open this editor from a [Studio project](https://abap-documents.github.io/app-document-studio/projects.html) on the same origin. The editor consumes the transfer once in the same tab. Use synthetic data only. Return to Studio to change the source project.

Use numeric X values for scatter. [Additional browser charts](https://abap-documents.github.io/app-chart-editor/tools.html) import simple XLSX data and export SVG. ABAP workbook creation still uses abap2xlsx.
