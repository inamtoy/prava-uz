/* Prava Quiz — Dark / Light theme toggle (localStorage bilan saqlanadi). */
(function () {
  "use strict";
  var STORAGE_KEY = "pq-theme";
  var root = document.documentElement;

  function currentTheme() {
    return root.getAttribute("data-theme") === "dark" ? "dark" : "light";
  }

  function applyTheme(theme, persist) {
    if (theme === "dark") root.setAttribute("data-theme", "dark");
    else root.removeAttribute("data-theme");
    var meta = document.querySelector('meta[name="theme-color"]');
    if (meta) meta.setAttribute("content", theme === "dark" ? "#0B1120" : "#F4F7FB");
    if (persist) {
      try { localStorage.setItem(STORAGE_KEY, theme); } catch (e) { /* private mode */ }
    }
    syncButtons(theme);
  }

  function syncButtons(theme) {
    var isDark = theme === "dark";
    document.querySelectorAll("[data-theme-toggle]").forEach(function (btn) {
      btn.setAttribute("aria-pressed", isDark ? "true" : "false");
      btn.setAttribute("aria-label", isDark ? "Yorugʻ rejimga oʻtish" : "Tungi rejimga oʻtish");
      btn.setAttribute("title", isDark ? "Yorugʻ rejim" : "Tungi rejim");
      var icon = btn.querySelector(".bi");
      if (icon) icon.className = "bi " + (isDark ? "bi-sun-fill" : "bi-moon-stars-fill");
    });
  }

  document.addEventListener("click", function (e) {
    var btn = e.target.closest("[data-theme-toggle]");
    if (!btn) return;
    applyTheme(currentTheme() === "dark" ? "light" : "dark", true);
  });

  if (document.readyState === "loading") {
    document.addEventListener("DOMContentLoaded", function () { syncButtons(currentTheme()); });
  } else {
    syncButtons(currentTheme());
  }
})();
