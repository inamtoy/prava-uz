/* Mashq va imtihon ekranlari uchun umumiy yordamchilar. */
(function () {
  "use strict";

  function getCookie(name) {
    const match = document.cookie.match(new RegExp("(?:^|; )" + name + "=([^;]*)"));
    return match ? decodeURIComponent(match[1]) : null;
  }

  async function postJSON(url, data) {
    const resp = await fetch(url, {
      method: "POST",
      credentials: "same-origin",
      headers: {
        "Content-Type": "application/json",
        "X-CSRFToken": getCookie("csrftoken"),
        "X-Requested-With": "XMLHttpRequest",
      },
      body: JSON.stringify(data),
    });
    let body = {};
    try { body = await resp.json(); } catch (e) { /* JSON bo'lmagan javob */ }
    return { status: resp.status, ok: resp.ok && body.ok, body: body };
  }

  function showAlert(el, text) {
    if (!el) return;
    el.textContent = text;
    el.classList.remove("d-none");
    clearTimeout(el._timer);
    el._timer = setTimeout(function () { el.classList.add("d-none"); }, 4000);
  }

  // Klaviatura: input/textarea ichida yozilayotganda tutmaslik
  function isTyping(e) {
    const t = e.target;
    return t && (t.tagName === "INPUT" || t.tagName === "TEXTAREA" || t.isContentEditable);
  }

  // Javobdan keyin: tanlangan xato — qizil, to'g'ri javob — yashil, izoh chiqadi
  const reduceMotion = window.matchMedia && window.matchMedia("(prefers-reduced-motion: reduce)").matches;

  // Telefonda qisqa titrash (qo'llab-quvvatlansa): to'g'ri — bitta yengil, xato — ikki marta
  function buzz(ok) {
    if (reduceMotion || !navigator.vibrate) return;
    try { navigator.vibrate(ok ? 18 : [40, 60, 40]); } catch (e) { /* ruxsat yo'q */ }
  }

  function revealAnswer(card, data) {
    card.dataset.answered = "1";
    buzz(data.is_correct);
    if (!data.is_correct && !reduceMotion) {
      card.classList.remove("is-shake");
      void card.offsetWidth; // animatsiyani qayta ishga tushirish
      card.classList.add("is-shake");
      card.addEventListener("animationend", function () { card.classList.remove("is-shake"); }, { once: true });
    }
    card.querySelectorAll(".answer-option").forEach(function (btn) {
      const id = parseInt(btn.dataset.answerId, 10);
      btn.disabled = true;
      btn.classList.toggle("is-selected", id === data.selected_answer_id);
      if (id === data.correct_answer_id) btn.classList.add("is-correct");
      else if (id === data.selected_answer_id) btn.classList.add("is-wrong");
      else btn.classList.add("is-dimmed");
    });
    const box = card.querySelector(".explanation");
    if (!box) return;
    box.classList.remove("d-none", "explain--success", "explain--danger");
    box.classList.add(data.is_correct ? "explain--success" : "explain--danger");
    box.innerHTML = "";
    const icon = document.createElement("i");
    icon.className = "bi " + (data.is_correct ? "bi-check-circle-fill" : "bi-lightbulb-fill");
    icon.setAttribute("aria-hidden", "true");
    const body = document.createElement("div");
    const head = document.createElement("strong");
    head.className = "explain__title";
    head.textContent = data.is_correct ? "Toʻgʻri!" : "Xato — toʻgʻri javob yashil bilan belgilangan";
    body.appendChild(head);
    if (data.explanation) {
      const text = document.createElement("span");
      text.textContent = data.explanation;
      body.appendChild(text);
    }
    box.appendChild(icon);
    box.appendChild(body);
  }

  function modalOpen() {
    return !!document.querySelector(".modal.show");
  }

  /* ---- Savolni saqlash va xato haqida xabar (mashq, imtihon, qidiruv, saqlanganlar) ---- */
  const NETWORK_ERROR = "Internet aloqasi bilan muammo. Qayta urinib koʻring.";
  const toastEl = document.getElementById("action-toast");
  function toast(text) {
    if (!toastEl) return;
    toastEl.textContent = text;
    toastEl.classList.add("is-visible");
    clearTimeout(toastEl._timer);
    toastEl._timer = setTimeout(function () { toastEl.classList.remove("is-visible"); }, 2200);
  }

  async function toggleSaved(btn) {
    const saved = btn.getAttribute("aria-pressed") !== "true";
    btn.disabled = true;
    try {
      const res = await postJSON(btn.dataset.saveUrl, { saved: saved });
      if (!res.ok) { toast(res.body.error || "Saqlanmadi. Qayta urinib koʻring."); return; }
      btn.setAttribute("aria-pressed", String(saved));
      btn.classList.toggle("is-on", saved);
      btn.querySelector(".bi").className = "bi " + (saved ? "bi-bookmark-fill" : "bi-bookmark");
      toast(saved ? "Savol saqlandi" : "Saqlanganlardan olib tashlandi");
    } catch (e) {
      toast(NETWORK_ERROR);
    } finally {
      btn.disabled = false;
    }
  }

  const reportModal = document.getElementById("reportModal");
  const reportForm = document.getElementById("report-form");
  document.addEventListener("click", function (e) {
    const save = e.target.closest("[data-save-url]");
    if (save) { toggleSaved(save); return; }
    const report = e.target.closest("[data-report-url]");
    if (report && reportModal) {
      if (toastEl) toastEl.classList.remove("is-visible"); // oyna tugmalarini yopib qolmasin
      reportForm.reset();
      reportForm.dataset.url = report.dataset.reportUrl;
      document.getElementById("report-error").classList.add("d-none");
      window.bootstrap.Modal.getOrCreateInstance(reportModal).show();
    }
  });
  if (reportForm) reportForm.addEventListener("submit", async function (e) {
    e.preventDefault();
    const errorEl = document.getElementById("report-error");
    const button = reportForm.querySelector("[type=submit]");
    const data = new FormData(reportForm);
    button.disabled = true;
    try {
      const res = await postJSON(reportForm.dataset.url, { reason: data.get("reason"), comment: data.get("comment") });
      if (!res.ok) { showAlert(errorEl, res.body.error || "Yuborilmadi. Qayta urinib koʻring."); return; }
      window.bootstrap.Modal.getOrCreateInstance(reportModal).hide();
      toast("Rahmat, xabaringiz yuborildi");
    } catch (err) {
      showAlert(errorEl, NETWORK_ERROR);
    } finally {
      button.disabled = false;
    }
  });

  window.PravaQuiz = { modalOpen: modalOpen, getCookie: getCookie, postJSON: postJSON, showAlert: showAlert, isTyping: isTyping, revealAnswer: revealAnswer };
})();
