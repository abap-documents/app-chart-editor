import {chromium} from "playwright";
import {serve} from "@abap-documents/tools/tools/app/serve.mjs";
import assert from "node:assert/strict";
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
  await click("PDF preview");
  await page.locator('iframe[title="Chart PDF"]').waitFor({state:"attached"});
  await page.goto(url+"tools.html");
  assert.equal(await page.locator("svg rect").count(),4);
  await page.selectOption("#kind","Sparkline");
  assert.equal(await page.locator("svg circle").count(),4);
  await page.evaluate(app => sessionStorage.setItem("adoc.transfer." + app, JSON.stringify({
    project: {name: "Smoke"}, title: "Smoke", buyer: "Example", number: "42", rows: "Pump;2;", source: "Hello", until: Date.now()+60000
  })), "z2ui5_cl_chart_editor");
  await page.goto(url, {waitUntil: "domcontentloaded"});
  await page.getByText("Return snapshot to Studio", {exact:true}).waitFor({timeout:90000});
  await page.getByText('Tools · Alt+M',{exact:true}).waitFor();
  await page.keyboard.press('Alt+m');
  await page.locator('details[open] nav a[href="/app-branding-editor/"]').waitFor();
  await page.keyboard.press('Alt+m');
  assert.deepEqual(failures, []);
} catch (error) {
  console.error(await page?.locator("body").innerText({timeout: 3000}).catch(() => ""));
  throw error;
} finally {
  await browser?.close();
  server?.close();
}
