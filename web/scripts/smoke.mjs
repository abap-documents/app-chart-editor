import {chromium} from "playwright";
import {serve} from "@abap-documents/tools/tools/app/serve.mjs";
import assert from "node:assert/strict";
import {zipSync, strToU8} from "fflate";
import fs from "node:fs/promises";

const server = process.env.DEMO_URL ? null : await serve(0);
const url = process.env.DEMO_URL || "http://127.0.0.1:" + server.address().port + "/app-chart-editor/";
let browser, page;
try {
  browser = await chromium.launch();
  page = await browser.newPage({viewport: {width: 1600, height: 1000}});
  const failures = [];
  page.on("pageerror", error => failures.push(error.message));
  page.on("console", msg => {
    if (msg.type() === "error") console.error(msg.text().slice(0, 400));
  });
  page.on("request", req => {
    if (req.method() === "POST") failures.push("Unexpected network POST " + req.url());
  });
  const click = name => page.getByRole("button", {name, exact: true}).first().click();
  const visible = text => page.getByText(text, {exact: false}).first().waitFor({timeout: 90000});
  await page.goto(url, {waitUntil: "domcontentloaded"});
  await visible("4 categories / 2 series");
  // Every field has the name its label shows.
  for (const [role, name] of [["textbox", "Chart title"], ["combobox", "Chart type"], ["textbox", "First series"], ["textbox", "Second series (clear for one series)"],
    ["textbox", "First colour (#RRGGBB)"], ["textbox", "Category;first;second (pie and donut use the first value)"], ["textbox", "Generated ABAP"]])
    assert.equal(await page.getByRole(role, {name, exact: true}).count(), 1, name);

  async function checkExport(button, filename, signature) {
    const [file] = await Promise.all([page.waitForEvent("download"), click(button)]);
    assert.equal(file.suggestedFilename(), filename);
    const content = await fs.readFile(await file.path());
    assert.ok(content.includes(signature), "Unexpected export content");
    console.log(url, filename, content.length, "bytes");
  }
  await checkExport("ABAP", "chart.abap", "title");
  await checkExport("SVG source", "chart.svg.txt", "<svg");
  await click("Trend example");
  await visible("4 dates / dual axis");
  await checkExport("PDF", "chart.pdf", "%PDF");
  await checkExport("ABAP", "chart.abap", "volume_gap");
  await checkExport("Excel ABAP","workbook.abap","zcl_excel_writer_2007");
  // A CSV file as Excel saves it: UTF-8 with a byte order mark, rows end with CRLF.
  await page.locator("input[type=file]").first().setInputFiles({name: "trend.csv", mimeType: "text/csv",
    buffer: Buffer.concat([Buffer.from([0xEF, 0xBB, 0xBF]), Buffer.from("20270101;10;1.5\r\n20270102;12;1.6\r\n")])});
  await visible("2 dates / dual axis");
  // The same from the plain CSV of Excel: the code page of Windows, with an umlaut and a euro sign.
  await page.locator(".sapMSlt").first().click();
  await page.getByRole("option", {name: "Bar", exact: true}).click();
  await page.locator("input[type=file]").first().setInputFiles({name: "plain.csv", mimeType: "text/csv",
    buffer: Buffer.from("M\xfcnchen \x80;1200.5;1100\r\nK\xf6ln;900;0.004\r\n", "latin1")});
  await visible("2 categories / 2 series");
  const rows = page.getByRole("textbox", {name: "Category;first;second (pie and donut use the first value)", exact: true});
  assert.match(await rows.inputValue(), /^München €;1200\.5;1100\nKöln;900;0\.004/);
  // A label of any length draws a chart; the generated ABAP joins it from parts.
  await page.getByRole("textbox", {name: "Chart title", exact: true}).fill("A `long` title ".repeat(30));
  await checkExport("ABAP", "chart.abap", "title = `A ``long`` title ");
  await rows.fill("Q1;1.200,50;1100");
  await click("Preview");
  await visible("Write the values as numbers like 1200.50 in Q1;1.200,50");
  await click("Trend example");
  await visible("4 dates / dual axis");
  await click("PDF preview");
  await page.locator('iframe[title="Chart PDF"]').waitFor({state:"attached"});
  await page.goto(url+"tools.html");
  assert.equal(await page.locator("svg rect").count(),4);
  await page.selectOption("#kind","Sparkline");
  assert.equal(await page.locator("svg circle").count(),4);
  // A workbook with a header row: texts are shared strings, also in column B.
  const sheet = '<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"><sheetData>'
    + '<row r="1"><c r="A1" t="s"><v>0</v></c><c r="B1" t="s"><v>1</v></c></row>'
    + '<row r="2"><c r="A2" t="s"><v>2</v></c><c r="B2"><v>120</v></c></row>'
    + '<row r="3"><c r="A3" t="s"><v>3</v></c><c r="B3"><v>80</v></c></row></sheetData></worksheet>';
  const strings = '<sst xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">'
    + '<si><t>Region</t></si><si><t>Revenue</t></si><si><t>North</t></si><si><t>South</t></si></sst>';
  await page.setInputFiles("#file", {name: "book.xlsx", mimeType: "application/zip",
    buffer: Buffer.from(zipSync({"xl/sharedStrings.xml": strToU8(strings), "xl/worksheets/sheet1.xml": strToU8(sheet)}))});
  await page.waitForFunction(() => document.querySelector("#rows").value.includes("North;120"));
  assert.equal(await page.inputValue("#rows"), "Region;Revenue\nNorth;120\nSouth;80", "The text of a cell in column B, not its index");
  assert.match(await page.innerText("#kpi"), /label;number/);
  // A row without a value in B is refused; the cell in BA is not taken for it.
  await page.setInputFiles("#file", {name: "wide.xlsx", mimeType: "application/zip",
    buffer: Buffer.from(zipSync({"xl/sharedStrings.xml": strToU8(strings),
      "xl/worksheets/sheet1.xml": strToU8(sheet.replace('r="B3"', 'r="BA3"'))}))});
  await page.getByText("Cannot import", {exact: false}).waitFor();
  // Rows that only have a format are no data, and the phonetic guide is no part of a Japanese label.
  await page.setInputFiles("#file", {name: "japan.xlsx", mimeType: "application/zip",
    buffer: Buffer.from(zipSync({"xl/sharedStrings.xml": strToU8('<sst><si><t>\u6771\u4eac</t><rPh sb="0" eb="2"><t>\u30c8\u30a6\u30ad\u30e7\u30a6</t></rPh></si></sst>'),
      "xl/worksheets/sheet1.xml": strToU8('<worksheet><sheetData><row r="1"><c r="A1" t="s"><v>0</v></c><c r="B1"><v>5</v></c></row>'
        + '<row r="2"><c r="A2" s="1"/><c r="B2" s="1"/></row></sheetData></worksheet>')}))});
  await page.waitForFunction(() => document.querySelector("#rows").value === "\u6771\u4eac;5");
  await page.fill("#rows", "North;120\nSouth;80");
  assert.match(await page.innerText("#kpi"), /Sum 200\.00/);
  // A file dialog closed without a file changes nothing.
  await page.locator("#file").evaluate(input => {input.value = ""; input.dispatchEvent(new Event("change"))});
  await page.waitForTimeout(200);
  assert.match(await page.innerText("#kpi"), /Sum 200\.00/);
  await page.evaluate(app => sessionStorage.setItem("adoc.transfer." + app, JSON.stringify({
    project: {name: "Smoke"}, title: "Smoke", buyer: "Example", number: "42", rows: "Pump;2;", source: "Hello", until: Date.now()+60000
  })), "z2ui5_cl_chart_editor");
  await page.goto(url, {waitUntil: "domcontentloaded"});
  await page.getByText("Return snapshot to Studio", {exact:true}).waitFor({timeout:90000});
  await page.getByText('Tools · Alt+M',{exact:true}).waitFor();
  await page.keyboard.press('Alt+m');
  await page.locator('details[open] nav a[href="/app-branding-editor/"]').waitFor();
  await page.keyboard.press('Alt+m');
  // On a Mac the Option key turns M into the character µ: the menu opens all the same.
  const option = key => page.evaluate(key => document.dispatchEvent(
    new KeyboardEvent("keydown", {altKey: true, key, bubbles: true, cancelable: true})), key);
  assert.equal(await page.locator("details[open] nav").count(), 0);
  await option("µ");
  await page.locator('details[open] nav a[href="/app-branding-editor/"]').waitFor({timeout: 5000});
  await option("µ");
  assert.equal(await page.locator("details[open] nav").count(), 0);
  assert.deepEqual(failures, []);
} catch (error) {
  console.error(await page?.locator("body").innerText({timeout: 3000}).catch(() => ""));
  throw error;
} finally {
  await browser?.close();
  server?.close();
}
