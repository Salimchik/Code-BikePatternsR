// Optional browser regression for both Shiny and the exported Shinylive site.
// Run from the project root using the local HTTP address printed by R.
const { chromium } = require("playwright");
const assert = require("node:assert/strict");

async function check(page, address) {
  const errors = [];
  page.on("pageerror", error => errors.push(error.message));
  page.on("response", response => {
    if (response.status() >= 400) errors.push(response.status() + " " + response.url());
  });
  await page.goto(address);
  await page.locator("#daily, iframe.app-frame").first().waitFor({ state: "attached" });
  const frame = page.locator("iframe.app-frame");
  const app = await frame.count() ? await (await frame.elementHandle()).contentFrame() : page.mainFrame();
  const panel = app.locator(".bslib-sidebar-layout > .main");
  const tab = name => app.locator('.navbar a[data-value="' + name + '"]');
  const menu = app.locator(".navbar-toggle");
  const sidebar = app.locator('.collapse-toggle[aria-controls="filters"]');
  const visible = selector => app.locator(selector).first().waitFor({ timeout: 90000 });

  // Moving past the last card must never move the page or the iframe host.
  async function checkBounds(name) {
    for (const root of new Set([page.mainFrame(), app])) {
      const overflow = await root.evaluate(() => {
        const doc = document.scrollingElement;
        window.scrollTo(doc.scrollWidth, doc.scrollHeight);
        return [doc.scrollWidth - doc.clientWidth, doc.scrollHeight - doc.clientHeight,
          window.scrollX, window.scrollY];
      });
      assert.deepEqual(overflow, [0, 0, 0, 0], name + " extends the document");
    }
    const bounds = await panel.evaluate(main => {
      const rect = main.getBoundingClientRect();
      return [main.scrollWidth - main.clientWidth, rect.bottom - innerHeight,
        document.querySelector("nav.navbar").getBoundingClientRect().top];
    });
    assert.ok(bounds.every(n => Math.abs(n) <= 1), name + " escaped the application frame");
  }

  for (const [name, last] of [
    ["overview", "#monthly .main-svg"], ["weather", "#joint_table table"],
    ["riders", "#rider_table table"], ["peaks", "#top_table table"],
    ["methods", "#summary_table table"]
  ]) {
    if (name !== "overview") await tab(name).click();
    await visible(last);
    assert.equal(await panel.evaluate(main => main.scrollTop), 0, name + " started scrolled");
    await checkBounds(name);
    await panel.evaluate(main => { main.scrollTop = main.scrollHeight; });
    await panel.hover();
    await page.mouse.wheel(0, 1200);
    await app.waitForFunction(() => {
      const main = document.querySelector(".bslib-sidebar-layout > .main");
      const end = main.querySelector(".tab-pane.active .page-content").lastElementChild;
      return end.getBoundingClientRect().bottom <= main.getBoundingClientRect().bottom + 1;
    });
    await checkBounds(name);
  }

  // At tablet widths the collapsed toggle used to sit on top of the heading.
  await page.setViewportSize({ width: 660, height: 480 });
  await sidebar.click();
  await app.waitForSelector('.collapse-toggle[aria-expanded="false"]');
  const button = await sidebar.boundingBox();
  const title = await app.locator(".tab-pane.active h1").boundingBox();
  assert.ok(button.x >= 0 && button.x + button.width <= title.x, "Filter button overlaps title");
  await checkBounds("tablet");

  // A phone-sized table may scroll horizontally without moving its controls.
  await page.setViewportSize({ width: 360, height: 800 });
  await app.locator("#summary_name").selectOption("season_weather_user_summary");
  await visible("#summary_table .paginate_button.next");
  const table = app.locator("#summary_table");
  assert.ok(await table.evaluate(element => {
    const grid = element.querySelector(".table-scroll");
    grid.scrollLeft = grid.scrollWidth;
    const rect = element.getBoundingClientRect();
    return grid.scrollLeft > 0 &&
      [...element.querySelectorAll("input, .paginate_button")].every(control => {
        const box = control.getBoundingClientRect();
        return box.left >= rect.left - 1 && box.right <= rect.right + 1;
      });
  }), "Table controls are outside the visible area");
  await table.locator(".paginate_button.next").click();
  await table.locator(".dataTables_info").filter({ hasText: "9 to 16" }).waitFor();
  await sidebar.click();
  await app.waitForSelector('.collapse-toggle[aria-expanded="true"]');
  await menu.click();
  await tab("overview").click();
  await app.waitForSelector('.collapse-toggle[aria-expanded="false"]');
  await visible("#daily .main-svg");
  await checkBounds("phone");

  // At either end of the filtered dates the corresponding button must stop.
  await app.locator("#next_day").click();
  await visible("#previous_day:disabled");
  await app.locator("#daily").focus();
  await page.keyboard.press("End");
  await page.keyboard.press("Enter");
  await visible("#next_day:disabled");
  await checkBounds("date controls");
  assert.deepEqual(errors, []);
}

(async () => {
  const address = process.argv[2];
  assert.ok(address, "Provide the HTTP address of a running dashboard");
  const browser = await chromium.launch({
    channel: process.env.BROWSER_CHANNEL || "chrome",
    ignoreDefaultArgs: ["--hide-scrollbars"]
  });
  try {
    const page = await browser.newPage({ viewport: { width: 1536, height: 700 }, deviceScaleFactor: 1.25 });
    await check(page, address);
    console.log("Dashboard layout and navigation checks passed.");
  } finally {
    await browser.close();
  }
})().catch(error => {
  console.error(error);
  process.exitCode = 1;
});
