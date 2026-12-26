// Leave the newly selected chart visible, even after scrolling a long table.
document.addEventListener("click", function (event) {
  if (!event.target.closest(".navbar .nav-link")) return;
  const panel = document.querySelector(".bslib-sidebar-layout > .main");
  if (panel) panel.scrollTop = 0;
  const menu = document.querySelector(".navbar-toggle:not(.collapsed)");
  if (menu && menu.offsetWidth > 0) menu.click();
});
