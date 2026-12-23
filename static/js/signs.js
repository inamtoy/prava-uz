/* Yo'l belgilari: raqam yoki nom bo'yicha qidiruv (sahifadagi kartalar ustida). */
(function () {
  "use strict";
  const input = document.getElementById("sign-search");
  const cards = Array.from(document.querySelectorAll(".sign-card"));
  const groups = Array.from(document.querySelectorAll(".sign-group"));
  const empty = document.getElementById("sign-empty");
  const count = document.getElementById("sign-count");

  // quiz/utils.py search_text bilan bir xil: kichik harf, tutuq belgilarisiz
  const normalize = (s) => s.toLowerCase().replace(/[\u02bb\u02bc\u2018\u2019'`\u00b4]/g, "").replace(/\s+/g, " ").trim();

  function matches(text, word) {
    // "3.2" — 3.2 va 3.20 ni topadi, lekin 5.13.2 ni emas: raqam so'z boshidan mos kelishi kerak
    return /^\d/.test(word) ? (" " + text).includes(" " + word) : text.includes(word);
  }

  function filter() {
    const words = normalize(input.value).split(" ").filter(Boolean);
    let shown = 0;
    cards.forEach((c) => {
      const ok = words.every((w) => matches(c.dataset.search, w));
      c.hidden = !ok;
      if (ok) shown += 1;
    });
    groups.forEach((g) => { g.hidden = !g.querySelector(".sign-card:not([hidden])"); });
    empty.hidden = shown > 0;
    count.textContent = words.length ? shown + " ta belgi topildi" : "";
  }

  input.addEventListener("input", filter);
  if (input.value) filter(); // "Orqaga" bosilganda brauzer matnni tiklaydi
})();
