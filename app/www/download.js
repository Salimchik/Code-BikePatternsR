// Browser-hosted Shiny serves session files through a service worker.
// Fetch the native downloadHandler response before handing it to the browser.
document.addEventListener("click", async function (event) {
  const button = event.target.closest("a.wasm-csv");
  if (!button) return;
  event.preventDefault();
  if (!button.getAttribute("href") || button.getAttribute("aria-busy") === "true") return;
  button.setAttribute("aria-busy", "true");
  try {
    const response = await fetch(button.href);
    if (!response.ok || !response.headers.get("content-type")?.startsWith("text/csv")) {
      throw new Error("Missing CSV response");
    }
    const filename = response.headers.get("content-disposition")?.match(/filename="?([\w-]+\.csv)"?/i);
    const link = document.createElement("a");
    link.href = URL.createObjectURL(await response.blob());
    link.download = filename?.[1] || "summary.csv";
    document.body.append(link);
    link.click();
    link.remove();
    setTimeout(() => URL.revokeObjectURL(link.href), 5000);
  } catch {
    Shiny.notifications.show({html: "Could not download the table. Please try again.", type: "error"});
  } finally {
    button.removeAttribute("aria-busy");
  }
});
