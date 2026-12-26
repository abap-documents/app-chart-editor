# Changes

## 0.5.2

The workbook import skips rows that only have a format. Excel keeps such rows below the data, and the whole file was refused with "Cannot import".

The phonetic guide of a Japanese text is no longer read as a part of the label.

A screen reader names every field by its label, and a click on a label goes to its field. The labels stood above the fields without a connection.

Built with abap-pdf 0.11.1.

## 0.5.1

English only. The tools menu has no language button and no German texts. Its HTML link opens the email frame of the Text Block Editor.

An uploaded CSV file that starts with a byte order mark - as Excel saves "CSV UTF-8" - is read without it. In a trend chart the mark made the first date nine characters long, and the file was refused with "Use YYYYMMDD;volume;rate"; in the other charts it stayed in the first category.

The workbook import of the tools page reads a text cell in column B as its text. It took the index of the shared string instead, so a sheet with a header row gave a first row like `Region;1` and a chart with one bar too many. The header now arrives as `Region;Revenue` and the page asks for label;number rows.

The tools package is taken at the commit where the menu also opens with the Option key of a Mac (Option+M, Z and Y arrive there as µ, Ω and ¥), where `adoc-app-deps` stops when `package.json` and `web/package.json` name it at different commits, and where the unit tests no longer run the copy of `src` a page build left in `.deps`.

Built with abap-chart 0.6.1 and abap-pdf 0.11.0.

A blank row in a trend chart with Windows line ends is skipped, as in the other charts. It was refused with "Use YYYYMMDD;volume;rate". The limit of 500 points holds for the trend chart as well, and blank rows do not count.

The workbook import of the tools page takes the cells of the columns A and B only. In a row with an empty A or B it read AA or BA instead.

Closing the file dialog of the tools page without a file says nothing. It said "Cannot import". The same workbook can be imported again.

abaplint 2.120.154 with every rule that fits the code. The README lists the ones that are off and why.

## 0.5.0

Add an explicit return option for the most recently rendered chart.svg in a Studio session. Use Preview first. The ordinary snapshot stays available without the file.

## 0.4.0

Add a bilingual tools menu, navigation between editors and local text undo and redo.

## 0.3.1

Mount the Studio return button after UI5 document replacement. Check the button after a project transfer in Chromium.

## 0.3.0

Add browser color themes and an optional abap2xlsx reader example for the active worksheet. Return processed editor fields to the originating Studio project.

## 0.2.0

Accept temporary project data from Document Studio in the same browser tab.

Use numeric X values for scatter. [Additional browser charts](https://abap-documents.github.io/app-chart-editor/tools.html) import simple XLSX data and export SVG. ABAP workbook creation still uses abap2xlsx.
