// On a phone the filters cover the charts. Keep hidden controls out of the
// tab order, and return to the chart when a different section is chosen.
(() => {
  const mobile = window.matchMedia("(max-width: 575.98px)");
  const panel = () => document.querySelector(".bslib-sidebar-layout > .main");
  const filters = () => document.querySelector(".collapse-toggle[aria-controls='filters']");
  const menu = () => document.querySelector(".navbar-toggle:not(.collapsed)");

  function closeFilters() {
    const button = filters();
    if (mobile.matches && button?.getAttribute("aria-expanded") === "true") {
      button.click();
      return button;
    }
  }

  document.addEventListener("bslib.sidebar", event => {
    if (event.target.id !== "filters") return;
    const overlay = mobile.matches && event.detail.open;
    panel().inert = overlay;
    if (overlay && filters()?.matches(":focus-visible")) {
      event.target.querySelector("input:checked")?.focus({preventScroll: true});
    }
  });
  mobile.addEventListener("change", () => {
    if (panel()) panel().inert = false;
    closeFilters();
  });

  // Bootstrap also activates tabs with arrow keys, without a click.
  document.addEventListener("shown.bs.tab", event => {
    if (event.target.matches(".navbar .nav-link")) panel().scrollTop = 0;
  });
  document.addEventListener("click", event => {
    if (!event.target.closest(".navbar .nav-link")) return;
    panel().scrollTop = 0;
    closeFilters();
    const button = menu();
    if (button?.offsetWidth) {
      button.click();
      button.focus({preventScroll: true});
    }
  });
  document.addEventListener("keydown", event => {
    if (event.key !== "Escape" || event.defaultPrevented) return;
    const button = menu();
    if (button?.offsetWidth) {
      button.click();
      button.focus();
    } else {
      closeFilters()?.focus();
    }
  });
})();
