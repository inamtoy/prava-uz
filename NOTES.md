# NOTES — qabul qilingan qarorlar

- Loyiha ildizi `prava_uz/` emas, shu repo ildizi (`pravauz/`) — tuzilma ichi CLAUDE.md'dagidek.
- `tests` moduli Django'dagi `tests` bilan to'qnashmasligi uchun `quiz` app deb nomlandi.
- Email yoki username bilan kirish — `accounts/backends.py` dagi `EmailOrUsernameBackend`.
- `role` — yagona manba: `role=admin` → `is_staff=True` va `is_superuser=True` (prototipda admin to'liq huquqli). `createsuperuser` avtomatik `role=admin` qo'yadi.
- `gunicorn` Windows'da ishlamaydi — faqat serverda kerak; lokal ishlab chiqishda `runserver`.
- `ExamAnswer.question` CASCADE: savolni o'chirish o'rniga admin `is_active` ni o'chirsin (tarix saqlanadi).
- Dizayn manbasi: `design/` (Stitch, "Asphalt & Signal"). Shrift Manrope + Inter (Stitch bo'yicha), Bootstrap'dan faqat bootstrap-grid.min.css va JS (modal/dropdown); modal/dropdown CSS main.css da.
- Landing'da Stitch'dagi soxta raqamlar (12 000+ o'quvchi, 4.9 reyting), fikrlar va narxlar qo'yilmadi — statistika bazadan olinadi.
- `playwright` faqat dev uchun (`requirements-dev.txt`): `tools/screenshots.py` dizayn skrinshotlari va to'liq oqim tekshiruvi. Lokal Chrome ishlatiladi (`channel="chrome"`).
- Natija sahifasida MM:SS custom template tag'siz `widthratio` bilan hisoblanadi (.py o'zgarmasin deb).
- Chart.js 4.4.1 (jsDelivr) faqat profilda va faqat imtihon ma'lumoti bo'lsa yuklanadi.
- Sahifaga xos stillar `static/css/pages/*.css` da; umumiy tokenlar va komponentlar `main.css` da.
- `accounts/forms.py` xato matnlarida oddiy apostrof (') qolgan — shablonlarda U+02BB (ʻ) ishlatilgan.

## Baza: MySQL o'rniga PostgreSQL (2026-10-20)
- Qaror egasi — loyiha muallifi ("MySQL o'rniga PostgreSQL ishlatamiz"). Universitet hujjatida MySQL yozilgan — himoyada shu almashtirishni izohlash kerak.
- Texnik sabablar: `psycopg[binary]` Windows'da kompilyatsiyasiz o'rnatiladi (`mysqlclient` C kompilyator/wheel muammosi yo'q); lokal kompyuterda PostgreSQL 18 allaqachon o'rnatilgan; `select_for_update()` (results/services.py) Postgres'da haqiqiy qator qulfini beradi (SQLite'da e'tiborsiz qoladi); DDL tranzaksiyali — migratsiya yarim yo'lda buzilsa orqaga qaytadi; standart rejimda qat'iy (MySQL'dagi `STRICT_TRANS_TABLES` sozlamasi kerak emas).
- `manage.py test` sukut bo'yicha SQLite'da (tezlik, CLAUDE.md §12). Postgres'da sinash: `TEST_DB_ENGINE=postgres python manage.py test` (`prava` userda `CREATEDB` bo'lishi kerak).
- Ko'chirish: `dumpdata --natural-foreign --natural-primary ...` → `backup.json` (repoga kirmaydi), Postgres'da `migrate` + `loaddata` + `sqlsequencereset`.

## Admin panel: django-unfold + Stitch (design/admin/)
- `unfold`, `unfold.contrib.filters` — `django.contrib.admin` dan oldin. Sozlamalar: `settings.UNFOLD` (ranglar saytdagi tokenlardan: primary #2457F5, base #0B1B33…#F4F6FA), stillar `static/css/admin.css` (Manrope sarlavhalar, "prava-" klasslari — unfold Tailwind'i oldindan kompilyatsiya qilingan, yangi Tailwind klasslari ishlamaydi).
- Dashboard: `results/dashboard.py` (DASHBOARD_CALLBACK) + `templates/admin/index.html`. Har blok — bitta aggregatsiya so'rovi; test: `AdminPagesTests` (ma'lumot ko'payganda so'rovlar soni o'zgarmaydi).
- Savol formasi 2 ustunli: `templates/admin/quiz/question/change_form.html` ("prava-side" klassli fieldset'lar o'ngga, javoblar inline chap ustunga).
- Unfold o'zbekcha tarjimasiz keladi: `locale/uz/LC_MESSAGES/django.po` (+ `.mo`). Bu muhitda GNU gettext yo'q — `python tools/compile_messages.py` bilan kompilyatsiya qilinadi.
- `role=admin` → `is_staff` va `is_superuser` (to'liq huquq); admin formada bu ikki maydon faqat o'qish uchun.

### Unfold'da qilib bo'lmagan / soddalashtirilgan joylar (Stitch'ga nisbatan)
1. Tepadagi global qidiruv (savol/mavzu/foydalanuvchi bo'yicha) — unfold'da yon menyu qidiruvi faqat menyu bandlarini filtrlaydi; ro'yxatlarda har model o'z qidiruviga ega.
2. Ro'yxat ustidagi tezkor filtr "pill"lari (Hammasi/Faol/Nofaol, Faqat rasmli, Izohsiz) — unfold'da filtrlar "Filtrlar" yon panelida (mavzu dropdown, faol, rasm, izoh).
3. Ro'yxatda qator ichidagi faol/nofaol tugmachasi (toggle) — o'rniga holat belgisi va bulk action'lar (Faollashtirish / O'chirib qo'yish).
4. Javob variantlarini sudrab tartiblash, A–D harflari va "to'g'ri javob" radio tugmasi — oddiy tabular inline (matn + "To'g'ri mi" switch); qoida formset validatsiyasida (aynan 1 to'g'ri, 2–4 javob).
5. Savol formasidagi "O'quvchi ko'rinishi (live preview)", "Qiyinlik darajasi", "Savol bali", "Vaqt chegarasi", "Modda/YHQ havolasi", matn muharriri (bold/italic) — modelda bunday maydonlar yo'q.
6. Import (CSV) / Eksport tugmalari, dashboard'dagi "Oxirgi 7 kun" davr tanlagichi va "Eksport" — qilinmadi (django-import-export kerak bo'lardi; davr 7 kunga qat'iy).
7. Bildirishnomalar (qo'ng'iroqcha), "Adminlar", "Rasmlar", "Statistika" alohida bo'limlari — sahifalar yo'q (statistika = dashboard; adminlar = Foydalanuvchilar, rol filtri).
8. Dashboard KPI'laridagi o'sish foizlari (+14% va h.k.) — o'rniga real "bu hafta +N" va "kecha: N" qiymatlari.
9. Bo'sh holat (empty state) — unfold'ning standart "natija yo'q" bloki.
10. "O'chirish savol" so'z tartibi — Django'ning o'zbekcha katalogidan ("O'chirish %(verbose_name)s").

## Yagona login (rolga qarab)
- Bitta kirish sahifasi `/accounts/login/` (`accounts.views.RoleLoginView`). Manzil `redirect_url_for(user, next)`: admin → `/admin/`, o'quvchi → profil; `next` faqat shu sayt (`url_has_allowed_host_and_scheme`) va rolga ruxsat bo'lsa (o'quvchiga `/admin/...` berilmaydi).
- `/admin/login/` → `admin_login_redirect` (URL admin'dan oldin ulangan): mehmon → `/accounts/login/?next=...`, o'quvchi → profil + "Bu bo'limga faqat administratorlar kira oladi", admin → `next`. Admin'dan chiqish → bosh sahifa (`LOGOUT_REDIRECT_URL`).
- Rol qoidasi: `role` — yagona manba; `is_superuser = role == "admin"`, `is_staff = is_admin_role` (`role == "admin" or is_superuser`). Admin roli to'liq huquq beradi, aks holda unfold'da 403 bo'lardi. `createsuperuser` → role="admin"; `0003_sync_admin_roles` mavjud yozuvlarni tuzatadi.
- Ro'yxatdan o'tish formasida rol maydoni yo'q — POST'da `role=admin` yuborilsa ham o'quvchi yaratiladi (test bor).
- Ro'yxatdan o'tgandan keyin avvalgidek mavzularga (birinchi qadam — mashq); keyingi kirishlarda — profil.

## Imtihonda to'g'ri/xato darrov ko'rsatiladi (2026-10-20)
- Foydalanuvchi so'rovi bilan CLAUDE.md 5-bo'limidagi "imtihon davomida to'g'ri/xato ko'rsatilmaydi" qoidasi o'zgartirildi: xato javob qizil, to'g'risi yashil, izoh chiqadi; savollar xaritasida katak qizil/yashil.
- Shu sababli imtihonda ham **birinchi javob yakuniy** (`save_answer`) — aks holda to'g'ri javobni ko'rib almashtirish mumkin bo'lardi. API imtihonda ham `is_correct`, `correct_answer_id`, `explanation` (+ `time_left`) qaytaradi.

## Keyingi versiya
1. **Kontent admin guruhi (superuser'siz, cheklangan huquqlar).** Hozir `role=admin` = superuser. Keyingi qadam: `role` choices'ga `editor` qo'shish; `editor` → `is_staff=True`, `is_superuser=False` va data migratsiyada yaratiladigan "Kontent muharrirlari" guruhi (`quiz.add/change/view_topic|question|answer`, `results.view_exam`, foydalanuvchilarni ko'rmaydi). `is_admin_role` faqat to'liq admin uchun qoladi, `redirect_url_for` editor'ni ham `/admin/` ga yuboradi; dashboard'dagi "Foydalanuvchilar" KPI va sidebar bandi `permission` callback bilan yashiriladi. Testlar: editor savol qo'sha oladi, foydalanuvchi/imtihonni o'zgartira olmaydi, rolni o'zgartira olmaydi.
2. **CSV import (savollar).** `django-import-export` + `unfold.contrib.import_export` (Stitch'dagi "Import (CSV)" tugmasi). Format: `mavzu_slug, savol, javob1..javob4, togri (1–4), izoh, rasm_fayl`. Import oldidan preview va bir xil validatsiya: aynan 1 to'g'ri, 2–4 javob; xato qatorlar hisoboti. Eksport — natijalar jurnali (imtihonlar) uchun ham.
3. **Unfold'da qilinmagan joylar** (yuqoridagi ro'yxatdan) — imkon bo'yicha:
   - global qidiruv: `UNFOLD["COMMAND"]["search_models"]` + `search_callback` (savol matni, foydalanuvchi email);
   - ro'yxat ustidagi tezkor filtr "pill"lari va faol/nofaol toggle — `list_before_template` + `actions_row`;
   - javoblarni tartiblash (drag) — `Answer.order` maydoni + `ordering_field` (unfold sortable inline);
   - savol formasida "o'quvchi ko'rinishi" preview — `change_form_after_template` + saytdagi `question_card.html`;
   - dashboard davr tanlagichi (7/30 kun) va eksport;
   - qiyinlik darajasi — `Question.difficulty` maydoni yoki xato % dan avtomatik.
4. **Boshqa:** `deploy/` fayllari (nginx, gunicorn.service, `backup.sh` — kunlik `pg_dump` + cron), `ExamAnswer.question` uchun `PROTECT` (savol o'chirilsa tarix saqlansin), Stitch'dagi "Rasmlar" bo'limi (yuklangan belgilar kutubxonasi).

## Deploy (10-bosqich)
- `deploy/`: `nginx.conf` (unix socket, `/static/` 1 yil immutable — `ManifestStaticFilesStorage` hash beradi, `/media/` da skriptlar taqiqlangan), `gunicorn.service` (Type=notify, `RuntimeDirectory=prava_uz`, socket guruhi www-data, `ProtectSystem=strict` + yozish faqat `media/`), `backup.sh` (`pg_dump -Fc` + `pg_restore --list` tekshiruvi + media tar, 14 kun), `prava_uz.cron`, `env.production.example`.
- `DEBUG=False` da `STORAGES.staticfiles = ManifestStaticFilesStorage` (testlarda emas). Tekshirilgan: collectstatic (unfold bilan) va barcha sahifalar hashli statik bilan 200.
- `seed_data` serverda: demo foydalanuvchi yaratilmaydi (`--demo` bilan majburlash mumkin), `--reset` taqiqlangan (imtihon tarixi o'chib ketmasin).
- Bu Windows muhitda Linux/Docker yo'q: `nginx -t` va `systemd-analyze verify` ishga tushirilmagan — birinchi o'rnatishda serverda bajarilsin. `backup.sh` Git Bash'da lokal PostgreSQL'ga qarshi to'liq sinalgan (dump → retention → tiklash, qatorlar soni bir xil).

## Admin dizayni yangilandi (2026-10-27, Stitch maketlari bo'yicha)
- Rang: unfold `primary` — to'q siyoh `#0C1C34` (havolalar, faol menyu), sariq signal `#FCC01D` — asosiy tugmalar ("Saqlash", "Yangi ..."). Qorong'i rejimda primary sariq (`static/css/admin.css`). Sarlavhalar Manrope (maketdagi serif — shrift yuklanmay qolgan skrinshot, `code.html` da Manrope).
- Ro'yxatlar tepasida umumiy sarlavha (`config/admin_ui.py` + `templates/admin/prava/list_head.html`): nom + son, "Yangi ..." tugmasi, KPI kartochkalar, tez filtrlar (Hammasi/Faol/Nofaol, Faqat rasmli, Izohsiz, Qiyin >50% xato), "Filtrlarni tozalash". Hamma raqamlar bazadan.
- Sidebar: "Rasmlar" (= rasmli savollar filtri), "Adminlar" (= rol filtri) — alohida sahifa emas.
- Mavzular: ikonka + nom + tavsif, faol savollar, to'g'ri javob %, tavsiya (15 tadan kam / qiyin mavzu). Ikonka slug bo'yicha tanlanadi (bezak); Topic modelida ikonka/rang maydoni yo'q.
- Foydalanuvchilar: KPI (jami, 7 kunda faol, o'rtacha tayyorgarlik), eng yaxshi natija, oxirgi faollik. Telefon raqami, "Premium", bloklash — modelda yo'q, qo'yilmadi.
- Imtihonlar: KPI (bugun/kecha, o'tish %, o'rtacha vaqt), natija tablari; imtihon sahifasi — xatolar tahlili kartalari (Barchasi/To'g'ri/Xato), inline jadval o'rniga.
- Hali yo'q: global qidiruv, CSV import/eksport, qatordagi faol toggle, javoblarni sudrab tartiblash, savol "o'quvchi ko'rinishi" preview, qiyinlik/ball/vaqt maydonlari.

## Savollar bazasi: Excel fayldan, mavzu = bilet (2026-11-02)
- Foydalanuvchi so'rovi bilan namuna ma'lumotlar (`quiz/fixtures/questions_uz.json`, 54 savol, Pillow bilan chizilgan belgilar `quiz/signs.py`) olib tashlandi. `seed_data` endi `savollar/avtotest_savollar_javoblar.xlsx` ni o'qiydi (CLAUDE.md 10-bo'limidan farq).
- Faylda mavzu ustuni yo'q, faqat bilet raqami — foydalanuvchi qarori: **bilet = `Topic`** («N-bilet», slug `bilet-N`, `order=N`). Keyin foydalanuvchi so'rovi bilan biletlar **15 savollik** qilindi: fayl tartibida har 15 ta faol savol bitta bilet (`TICKET_QUESTION_COUNT`), nofaollari o'z o'rnidagi biletga qo'shiladi, lekin hisobga kirmaydi → 91 bilet, oxirgisida 7 ta. Manbadagi bilet raqami saqlanmaydi. Jadval nomi `mavzular` saqlandi; saytda va admin'da "Biletlar" deb ataladi (`verbose_name`, migratsiya `0003_topic_as_ticket`).
- Excel kutubxonasiz o'qiladi (`quiz/xlsx_import.py`, zipfile + ElementTree) — `openpyxl` qo'shilmadi. Rasmlar varaqdagi joylashuvi (drawing anchor qatori) bo'yicha savolga bog'lanadi, nomi "Rasm fayli" ustunidan.
- 2–4 javobli savollar bor (219 ta 2 javobli, 747 ta 3 javobli). "Izoh" ustuni — PDF haqidagi ichki eslatma, `explanation` ga yozilmaydi; izohlar keyin admin'da to'ldiriladi.
- "Rasm PDFda yo'qolgan" — 24 ta savol nofaol (rasmsiz ma'nosiz). 95-bilet 4-savolda to'g'ri javob yo'q — import qilinmaydi.
- Mavzular sahifasi katta kartochkalar o'rniga ixcham bilet katakchalari; admin dashboard'da faqat eng past foizli 6 bilet; "kam savol" chegarasi = `TICKET_QUESTION_COUNT`.
- Mashq ekraniga imtihondagidek savollar xaritasi qo'shildi (`.q-nav .nav-num`, bosilsa o'sha savolga o'tadi; to'g'ri — yashil, xato — qizil). Telefonda savol kartasidan keyin chiqadi.
- Bilet foizi va profildagi "Biletlar bo'yicha" / "Kuchsiz biletlar" endi **faqat mashq** javoblaridan (`topic_progress`, `user_stats`). Avval imtihon javoblari ham qo'shilardi: imtihon 20 savolni barcha biletlardan tasodifiy oladi, shuning uchun ochilmagan biletlarda ham 7–13% chiqib qolardi. Profilda faqat mashq qilingan biletlar ko'rsatiladi. Admin dashboard'dagi "Eng qiyin biletlar" barcha javoblar bo'yicha qoladi (savol qiyinligi).

## Admin qulayligi (2026-11-02)
- Savol formasi: tepada "N-bilet · k/15-savol", «Oldingi» / «Keyingi» (bilet chegarasida qo'shni biletga o'tadi) va «Saqlash va keyingisi» (`_savenext` → `response_change`) — 1357 savolga izoh yozishda ro'yxatga qaytish shart emas. Matn 3 qator, izoh 4 qator.
- Savollar ro'yxati: sana o'rniga «To'g'ri javob» ustuni (Subquery, N+1 yo'q); qidiruv bilet nomi («12-bilet», aniq moslik) va ID bo'yicha ham; 30 tadan.
- Biletlar ro'yxati: tartib maydoni (list_editable) olib tashlandi, 30 tadan sahifalanadi.
- Qiyinlik shovqini: savol foizi/«Qiyin» filtri kamida 3 ta javobdan (`MIN_QUESTION_ANSWERS`), dashboard'dagi «Eng qiyin biletlar» va «Qiyin bilet» belgisi kamida 10 ta javobdan (`MIN_TOPIC_ANSWERS`). Avval bitta javob "100% xato" deb ko'rsatilardi.

## Takroriy savollar va ma'lumot tuzatishlari (2026-11-12)
- 17 xil savol bir necha biletda takrorlanadi (matni va rasmi bir xil). Qaror: biletlarda **qoladi** (nofaol qilinmaydi); `start_exam` bitta imtihonda ulardan faqat bittasini tanlaydi (`quiz/utils.py: question_key`). `dedupe_questions` — faqat hisobot.
- #6613 (48-bilet): C va D javoblari bir xil edi ("Notekis yoʻl."). D (Answer #21148) o'chirildi, 3 ta javob qoldi, to'g'ri — B. Hech bir imtihon javobi unga bog'lanmagan edi. O'chirishdan oldingi zaxira: `backups/prava_20261112_2253.dump`.
- Rasmlar: bazadagilar Excel'dan olingan 160x120 kichik nusxalar. To'liq o'lchamlilarni moslash uchun `match_images` (dry-run, dHash + fayl nomi + ixtiyoriy PDF matn manifesti). #5910, #5911 da rasm savol matniga mos emas deb gumon.

## Rasmlar to'liq o'lchamga o'tkazildi (2026-11-13)
- 901 ta savol rasmi Excel'dagi 160x120 kichik nusxadan PDF'dagi to'liq o'lchamli rasmga (asosan 520x390) almashtirildi: `python manage.py match_images --apply`. Moslash: savol matni + javoblar to'plami → manba Excel qatori → "Rasm fayli" → dHash tekshiruvi; 901/901 "aniq". Yangi fayllar `media/questions/<eski_nom>_asl.jpeg`, eski kichik nusxalar o'chirilmagan. Manba rasmlar `savollar/rasmlar_asl/` (gitignore). Almashtirishdan oldingi zaxira: `backups/prava_20261113_0006.dump`.
- #5910 va #5911 (1-bilet; Excel 2/2, 2/3) **nofaol**: PDF'ning o'zida xato rasm — savollar yo'l belgisi va ko'rsatkich yozuvi haqida, rasmda esa chorrahadagi avtomobillar (xuddi shu rasmlar 110/9 va 111/4 chorraha savollarida). Manbada to'g'ri rasm yo'q — qo'lda hal qilinadi. 1-biletda 13 ta faol savol.
- Savol rasmi endi barcha ekranlarda savol matni ustida, karta kengligida (`.qc-media img` max-height 390px); natija sahifasidagi xatolar tahlilida rasm ustuni kengaytirildi (max-height 330px). Avval kompyuterda rasm 176–240px katakka siqilgan edi.
- Tekshiruv uchun demo foydalanuvchida 2 ta mashq va 2 ta imtihon yaratilib yakunlandi (#92–#95).
- 1-bilet izohlari import qilindi (2026-11-13): 8 ta savol (#5900, #5901, #5902, #5906, #5908, #5909, #5912, #5914) — `import_explanations savollar/izohlar/bilet_001.json --apply`. #5903, #5904, #5905, #5907, #5913 — "tekshirish kerak", izohsiz.

## Kaliti tekshirilishi kerak (rasmiy manbadan)
Bazadagi kalit manba Excel/PDF'ga mos, lekin mazmunan shubhali. 2026-11-25 da ko'rib chiqildi (foydalanuvchi: "ketma-ket qilaver" — tavsiyalar bo'yicha). Qoida: ishonch o'rtacha yoki yuqori bo'lsa — kalit o'zgartirildi; past bo'lsa — manbadagi kalit qoldirildi (haqiqiy imtihon aynan shu kalitni kutishi mumkin). O'zgarishlar faqat bazada — `seed_data --reset` qayta ishga tushirilsa qo'lda takrorlash kerak. Zaxira: `backups/prava_20261125_0009.dump`. Eski imtihon javoblaridagi `is_correct` qayta hisoblanmadi.

### Kalit o'zgartirildi (2026-11-25)
| Savol | Bilet | Eski kalit → yangi kalit | Sabab |
|---|---|---|---|
| #5918 | 2 | "Ishchi tormoz tizimi ishlamayotgan boʻlsa" → "Hamma koʻrsatilgan holatlarda" | Tormoz suyuqligi oqishi va pnevmatik tizim bosimi yetmasligi ham foydalanish taqiqlanadigan nosozliklar ro'yxatida. |
| #5976 | 6 | "Boʻlmaydi" → "Boʻladi" | #5996 (7-bilet) kaliti kunduzi yaqinni yorituvchi farani yoqishni ogohlantirish ishorasi deb hisoblaydi — ikkalasi endi bir xil. |
| #6074 | 12 | "Yaqinni va uzoqni yorituvchi faralar" → "Faqat yaqinni yorituvchi faralar" | Xuddi shu savol #6064 (11-bilet) kaliti bilan bir xil qilindi. |
| #6100 | 14 | "...foto va video moslamalardan foydalanish taʼqiqlanadi" → "DYHXX tomonidan ... foto va video kuzatuviga olingan yoʻl qismini bildiradi" | Fotoapparat tasvirli qo'shimcha belgi — foto-video qayd etish zonasi. |
| #7182 | 84 | "c" → "a" | "a" — panjarali belgi (shlagbaumli temir yo'l kesishmasi); "c" — ko'tarma ko'prik belgisi. |

### Nofaol qilindi
- #6483 (39-bilet): "Svetoforning ushbu ishorasida..." — savolda rasm yo'q, yechib bo'lmaydi.

### Tekshirildi — manbadagi kalit to'g'ri
- #6338 (30-bilet): "T" harfli uchburchak — tishli (shipli) shinalar taniqlik belgisi. Kalit to'g'ri.
- #6500 (41-bilet): "Chapga burilish taqiqlangan" belgisi qayrilishni taqiqlamaydi — kalit "2" to'g'ri (4-belgi ham ruxsat beradi, lekin "4 va 5" varianti 5 tufayli noto'g'ri).
- #6960 / #7096 / #7147 / #7213 (aylanma harakat): kalitlar zid emas — hammasida aylanadagi transport ustun (#6960 da biz aylanadamiz, yuk avtomobili kirib kelyapti; #7096/#7147 da ko'k avtomobil kirib kelyapti va yo'l beradi). Avvalgi "zid" degan qayd xato edi.

### Hali ochiq — manbadagi kalit qoldirildi (rasmiy manbadan tekshirish kerak)
| Savol | Bilet | Kalit (bazada) | Shubha |
|---|---|---|---|
| #5952 | 4 | "Istalgan usulda ruxsat etilgan" | Avtomagistralda shatakka olish odatda taqiqlanadi. Ishonch past. |
| #6230 | 23 | "Faqat «Г» va «Е»" | Belgi o'ng bo'lakdan to'g'riga ham ruxsat beradi (Д); to'g'ri to'plam (Г, Д, Е) variantlarda yo'q. |
| #6385 | 33 | "4" | 4-belgi — aholi punkti oxiri; avtomagistral uchun yashil fonli 3-belgi mosroq. |
| #6594 / #7018 | 47 / 73 | "Boshqa joylardagi toʻsiqlarning yon yuzalari" | Rasmda kichik radiusli burilishdagi to'siq, lekin chiziqlar ko'rinmaydi. Manbada ikkala savolda kalit bir xil — qoldirildi. |
| #6605 | 48 | "150-300 m" | Aholi punktida masofa odatda qisqaroq. |
| #6702 | 54 | "Sekinlashishi lozim boʻlsa toʻxtashi kerak" | Yashil avtomobil asosiy yo'lda; variantlarning hech biri aniq emas. |
| #6893 | 66 | "Faqat A va B." (lotin B) | Б — qayrilish taqiqlangan, В — qayrilish joyi; A (qarama-qarshi yo'nalishdagi avtobus bo'lagi) — chapga burilishni taqiqlashi mumkin. "Faqat A" bo'lishi mumkin. |
| #7040 / #7118 / #7210 | 75 / 80 / 86 | #7040 "Buzdi"; #7118 "Faqat B"; #7210 "trotuar yoniga qo'yish usuli" | Qo'shimcha belgi transport turi (yengil avtomobil, ≤3,5 t yuk ham kiradi) yoki qo'yish usuli ekani aniq emas; #7118 da "3T" yuk avtomobili. |
| #7261 | 90 | "Oldinda boshqariladigan toʻsuvchi qurilma" | Rasmdagi belgi — ko'tarma ko'prik; to'g'ri variant yo'q. |

## Rasmi mos kelmaydigan savollar nofaol qilindi (2026-11-14)
- #5960 (5-bilet, rasm `b007_s02_0_asl.jpeg`) va #5980 (6-bilet, `b009_s02_0_asl.jpeg`) — **nofaol**: savol matnidagi narsalar rasmda yo'q (#5960: A/Б/В yo'nalishlari so'raladi, rasmda harf ham strelka ham yo'q; #5980: qizil va ko'k avtomobil so'raladi, rasmda avtobus, yuk avtomobili va mototsikl). #5910/#5911 kabi PDF xatosi deb hisoblandi; to'g'ri rasm topilsa qayta faollashtiriladi. Faqat bazada o'zgartirildi (seed qayta ishga tushirilsa qo'lda takrorlash kerak). Zaxira: `backups/prava_20261114_2104.dump`. 5- va 6-biletlarda endi 14 tadan faol savol.
- #5990 va #5991 (7-bilet) ham **nofaol**: #5990 — savol o'rgatish hududi belgisi haqida, rasmda belgisiz chorraha; #5991 — savol 1–5 raqamli belgilar haqida, rasmda 15 t yuk avtomobili va 5t belgisi. Zaxira: `backups/prava_20261114_2215.dump`. 7-biletda 13 ta faol savol.
- Barcha 897 ta faol rasmli savol tekshirildi (2026-11-14): yuqoridagi 4 tasidan boshqa aniq nomuvofiqlik yo'q — Excel bog'lanishida tizimli xato emas. Shubhali (lekin qoldirilgan): #6031 (rasm #6032 bilan bir xil), #6206, #7018.
- Imtihon sahifasidagi savollar xaritasi izohi "Javob berilgan — ko'k" o'rniga "To'g'ri — yashil / Xato — qizil" (xarita kataklari 2026-10-20 dan beri shunday).

## Mobil ilova — Flutter (2026-11-14)
- Foydalanuvchi qarori: mobil ilova (CLAUDE.md da "keyinga qoladi" edi) boshlandi. Yondashuv — **Flutter** (Android + iOS), faqat internet bilan (offline rejim yo'q). PWA va React Native ham taklif qilingan edi.
- Ilova `mobile/` papkasida (`flutter create --org uz.prava`, paket `prava_uz`). Kutubxonalar: `http`, `shared_preferences` (token), `google_fonts` (Barlow + Inter — sayt bilan bir xil "Yo'l belgisi" dizayni).
- Backend: yangi `api` app, `/api/v1/` — **djangorestframework** qo'shildi (CLAUDE.md 0.6 dagi ro'yxatdan tashqari). Sababi: mobil klient uchun token autentifikatsiya (`rest_framework.authtoken`), sessiya/CSRF'siz; JSON javoblar, throttling (login/ro'yxat: 30/daqiqa). Mantiq o'sha `results/services.py` — API faqat JSON qatlami.
- To'g'ri javob (`correct_answer_id`, `is_correct`, izoh) faqat savolga javob berilgandan keyin qaytariladi — saytdagi qoida bilan bir xil. Begona sessiya → 404, muddat o'tgan imtihonga javob → 409 `{expired: true}`.
- Server manzili: `--dart-define=API_BASE=...`, sukut bo'yicha `http://10.0.2.2:8000/api/v1` (Android emulyatoridan kompyuterdagi runserver). Shuning uchun `.env`/`.env.example` da `ALLOWED_HOSTS` ga `10.0.2.2` qo'shildi. Debug build'da cleartext HTTP ruxsat (`android/app/src/debug/AndroidManifest.xml`), release'da yo'q — production HTTPS.
- Flutter SDK `C:\srclutter` (3.35.3), PATH'da emas.


## Izohlar: 8–91-biletlar (2026-11-20)
- 8-bilet qoralamasi import qilindi (foydalanuvchi "hammasini tugat" dedi). 9–91-biletlar uchun `savollar/izohlar/bilet_NNN.json` yozildi va darhol import qilindi (`import_explanations --apply`, faqat boʻsh izohlar). Zaxira: `backups/prava_20261120_0231.dump`.
- Natija: 1351 faol savoldan 847 tasida izoh bor, 504 tasi "tekshirish kerak" (fayllarda `ishonch: past`, `izohcha` da sabab).
- Izohsiz qolganlar asosan: chorrahadan oʻtish tartibi va boshqa vaziyatli rasm savollari (rasmdan ishonchli tahlil qilib boʻlmadi), YHQ dagi aniq raqamlar faqat kalitdan (tezlik, masofa, foiz, lyuft), kaliti shubhali savollar (yuqoridagi jadval). 59–69-biletlar deyarli butunlay vaziyatli — koʻpi izohsiz.
- Qoidalar avvalgidek: faqat toʻgʻri javob nima uchun toʻgʻriligi; YHQ modda raqamlari yozilmadi; ishonch boʻlmasa — izoh yozilmadi.

## Xatolarim, kunlik maqsad, animatsiyalar, yangi bosh ekran (2026-11-25)
Foydalanuvchi so'rovi ("app zerikarli") — taklif qilingan g'oyalardan 1, 2, 7, 9 tanlandi. Sayt va ilovada bir xil mantiq (`results/services.py`).
- **Xatolarim** — yangi rejim `Exam.MODE_MISTAKES = "mistakes"` ("Xatolar ustida ishlash"), `topic=None`. Ro'yxat (`mistake_question_ids`): foydalanuvchi xato javob bergan faol savollar; ketma-ket `MISTAKES_CLEAR_STREAK = 2` marta to'g'ri yechilsa chiqadi, yangi xato hisoblagichni nolga tushiradi. Barcha rejimlar hisobga olinadi (imtihon ham); javob berilmagan savol xato emas. Sessiya — eng oxirgi xatolardan max 20 ta, bir xil savollardan bittasi (`question_key`). "O'tdi/o'tmadi" yo'q, mashq kabi bilet progressi va statistikaga kiradi (`Exam.PRACTICE_MODES`). URL: `POST /xatolarim/`, API: `POST /api/v1/mistakes/`.
- **Kunlik maqsad va seriya** — `User.daily_goal` (10/20/30/50, sukut 20). Kun — Toshkent vaqti, hisob — javob berilgan savollar soni (har qanday rejimda). Seriya — maqsad bajarilgan ketma-ket kunlar; bugun hali bajarilmagan bo'lsa kechagidan hisoblanadi. Maqsad o'zgarsa o'tgan kunlar ham yangi maqsad bilan qayta baholanadi (alohida tarix saqlanmaydi — soddalik uchun). URL: `POST /maqsad/`, API: `POST /api/v1/me/goal/`, `GET /api/v1/home/`.
- **Bosh ekran** — sayt: kirgan foydalanuvchiga "Davom ettirish" (oxirgi tugallanmagan sessiya; javobsiz mashq taklif qilinmaydi), kunlik maqsad halqasi, seriya va 7 kunlik qator, Xatolarim kartasi, umumiy tayyorgarlik. Ilova: yangi "Bosh" tab (Bosh, Biletlar, Imtihon, Profil).
- **Animatsiyalar** — to'g'ri javob tugmasi "chaqnaydi", xatoda karta silkinadi, izoh yumshoq chiqadi; telefonda titrash (ilovada `HapticFeedback`, saytda `navigator.vibrate`); imtihondan o'tganda yoki mashqda hammasi to'g'ri bo'lsa konfetti (ilovada `widgets/motion.dart`, paketsiz). `prefers-reduced-motion` / `disableAnimations` hurmat qilinadi. Konfetti va olov ranglari palitradan (ko'k, yashil, qizil) — sariq ishlatilmadi.

## Ilova ichidan yangilanish (2026-11-25)
Foydalanuvchi so'rovi: yangi versiya chiqqanda ilovada oyna chiqsin, "Yangilash" bosilganda telefon o'zi yuklab olib o'rnatsin. Play Market yo'q, shuning uchun o'z serverimizdan.
- Server: `api.AppRelease` (jadval `ilova_versiyalari`: versionCode, nomi, APK fayl `media/app/`, "nima yangi", majburiy). Admin'da "Ilova versiyalari". `GET /api/v1/app/version/?current=<versionCode>` (login shart emas) — eng so'nggi versiya va APK manzili; oraliqdagi biror versiya majburiy bo'lsa yangilanish ham majburiy.
- Yangi versiya chiqarish: `mobile/pubspec.yaml` da `version: X.Y.Z+N` ni oshirish → `flutter build apk` → `python manage.py publish_apk <apk> --notes "..."` (versiya pubspec'dan olinadi, kichik/teng versiya rad etiladi).
- Ilova (faqat Android): ochilganda versionCode'ni (native `PackageInfo`) server bilan solishtiradi → oyna. "Yangilash" → APK `cacheDir/updates/` ga progress bilan yuklanadi → Android o'rnatish oynasi (FileProvider, `REQUEST_INSTALL_PACKAGES`). Android 8+ da birinchi marta "noma'lum manbalardan o'rnatish" ruxsati so'raladi; sozlamalardan qaytganda o'rnatish avtomatik davom etadi. "Keyinroq" bosilsa pastda eslatma qoladi. Native kod — `MainActivity.kt` ("uz.prava/updater" kanali), paketsiz.
- Yangilanish faqat bir xil kalit bilan imzolangan APK ustiga o'rnatiladi. Hozir debug kalit (shu kompyuterdagi `~/.android/debug.keystore`) — boshqa kompyuterda yig'ilgan APK eski ilova ustiga o'rnatilmaydi. Production uchun alohida release kalit yaratib, uni saqlash kerak.
- Debug APK ~180 MB (release ~20 MB bo'ladi, lekin release'da HTTP taqiqlangan — production HTTPS bilan release'ga o'tiladi).
- `androidx.core:core-ktx` qo'shildi (FileProvider uchun).

## Sozlamalar va haftalik reyting (2026-11-25)
Foydalanuvchi so'rovi. Til qo'shilmadi (foydalanuvchi: "hozir shart emas").
- **Reyting jadvali** CLAUDE.md da "keyinga qoladi" edi — foydalanuvchi endi so'radi. Qaror: **haftalik TOP-10**, mezon — shu hafta (dushanba 00:00 Toshkent vaqtidan) to'g'ri javoblar soni, barcha rejimlarda. Teng natijada shu songa oldinroq yetgan yuqorida. Admin rolidagilar va `show_in_leaderboard=False` qilganlar kirmaydi; foydalanuvchi o'z natijasini baribir ko'radi. Ism — `first_name`, bo'sh bo'lsa login. Sayt: `/reyting/`, API: `GET /api/v1/leaderboard/`, ilovada "Reyting" tabi.
- **Profil sozlamalari** (sayt `/accounts/sozlamalar/`, API `POST /api/v1/me/`, `POST /api/v1/me/password/`): ism, email (noyob), reytingda ko'rinish, parolni o'zgartirish (sessiya/token saqlanadi). Login o'zgartirilmaydi.
- **Ilova sozlamalari** (faqat qurilmada, `shared_preferences`): vibratsiya (sukut: yoqiq), ovoz (sukut: o'chiq), animatsiyalar (yoqiq), mavzu — yorug'/qorong'i/tizim. Ovoz — Android `ToneGenerator` tizim ohanglari (fayl va paketsiz, `MainActivity.kt` "tone"). Telefonning "animatsiyalarni kamaytirish" sozlamasi ham hurmat qilinadi.
- **Qorong'i rejim**: `AppColors` endi `const` emas — `AppColors.dark` ga qarab qiymat qaytaradi; mavzu o'zgarganda `main.dart` butun element daraxtini qayta chizadi (ekranlar holati saqlanadi). Yo'l belgisi doirasi (oq fon, qora raqam) har ikki rejimda bir xil. Qorong'i palitra: fon #0F1215, karta #1A1E23, primary #3A7FC2.
- Saytda qorong'i rejim qilinmadi (so'rov ilova uchun edi).

## Server: domensiz HTTP deploy (2026-12-03)
- VPS 162.35.55.83 (InterServer, Ubuntu 26.04, 1 yadro / 1.6 GB RAM). Domen hali yo'q — sayt IP orqali **HTTP**da ishlaydi.
- Shuning uchun serverdagi `.env` da `SECURE_SSL_REDIRECT=False`, `SECURE_COOKIES=False` (yangi flag, sukut `True`), `SECURE_HSTS_SECONDS=0`. Domen + `certbot` dan keyin bularni `True` / `True` / `3600` ga qaytarish shart.
- Kod `git archive` bilan yuklandi (private repo — serverda GitHub kaliti yo'q); baza mahalliy Postgres zaxirasidan tiklandi. Gunicorn 2 worker.

## Domen: pravaquiz.uz + HTTPS (2026-12-04)
- DNS (eskiz.uz): `pravaquiz.uz` A → 162.35.55.83, `www` CNAME. Let's Encrypt sertifikati `certbot --nginx` bilan (email'siz ro'yxat), avto-yangilash `certbot.timer`.
- Serverdagi `.env`: `ALLOWED_HOSTS=pravaquiz.uz,www.pravaquiz.uz,162.35.55.83`, `SECURE_COOKIES=True`, `SECURE_HSTS_SECONDS=3600` (bir haftadan keyin 31536000).
- **`SECURE_SSL_REDIRECT=False` ataylab:** HTTP→HTTPS redirectni nginx qiladi. Sabab — 0.2.4 gacha ilovalar `http://162.35.55.83/api/v1` ga ulanadi; Django redirect qilsa ular IP'ning HTTPS'iga (sertifikatsiz) ketib buziladi. nginx'dagi IP bloki faqat `/api/` va `/media/` ni HTTP'da beradi, qolganini domenga 301. Eski ilovalar yangilangach IP blokini o'chirib, `SECURE_SSL_REDIRECT=True` qilish mumkin.
- Ilova 0.2.5 dan `https://pravaquiz.uz/api/v1`; release build faqat HTTPS (`cleartextTrafficPermitted=false`).
- Serverga kirish: SSH kalit (`~/.ssh/prava_vps`, root). Parol bilan kirishni o'chirish — keyingi qadam.

## Mobil ilova: dizayn tizimi v2 (2026-12-06)
- Foydalanuvchi qarori: ilova UI'si UXPeak qoidalari bo'yicha qayta qurildi (biznes mantiq, API va state o'zgarmadi). Yagona manba — `mobile/lib/theme.dart` (`AppColors`, `AppSpace`, `AppRadius`, `AppText`, `AppShadow`, `AppMotion`, `AppIcon`); komponentlar — `mobile/lib/widgets/ui.dart`.
- **Shrift:** barcha matn Inter; Barlow faqat raqam/display (ball, taymer, belgi raqamlari). Saytdagi "Barlow sarlavhalar" qoidasidan mobil uchun ataylab chetlashildi — bitta matn oilasi.
- **Radius:** 8 / 12 / 16 / 24 / to'liq (saytda 6–10). Kartalar 1px chegara bilan, soya faqat suzuvchi elementlarda (pastki menyu, sticky panel, sheet) — ko'k tusli, past opacity.
- **Primary** faqat CTA va aktiv holat uchun; ko'k "yo'l belgisi" paneli har ekranda bittadan ko'p emas. Qizil/yashil faqat xato/to'g'ri ma'nosida (reyting podiumi va seriya olovidan olib tashlandi).
- **Ogohlantirish:** `#F2A900` faqat fon/ikon; matn uchun `warningText` (`#8A5A00`) — oq fonda ≥ 4.5:1. Qorong'i rejimda primary `#2F74B8` (oq matn bilan ≥ 4.5:1), havola/aktiv tab uchun `primaryText` `#8AB4E0`.
- Tasdiqlash oynalari (`AlertDialog`) bottom sheet'ga o'tdi; yuklanishda skeleton; xato/bo'sh holatlar uchun `ErrorState`/`EmptyState`. Yangi paket qo'shilmagan.
- `mobile/test/layout_360_test.dart` — asosiy ekranlar 360px'da yorug'/qorong'i rejimda overflow'siz chizilishini tekshiradi.

## Mobil ilova: bosh sahifa va sozlamalar redizayni (2026-12-15)
Manba: `design/prava-redesign.html` (faqat namuna, WebView emas).
- **Tokenlar** `mobile/lib/theme.dart` da: namunadagi `:root` ranglari, radiuslar (hero 24, karta 20, tugma 14), oraliqlar (16/12). Qorong'i palitra o'zim tanladim, matn kontrasti hammasi ≥ 4.5:1 (skript bilan tekshirildi). Butun ilovaga ta'sir qiladi: kartalar chegarasiz va yumaloqroq.
- **Shrift: Onest** 400/500/700, `mobile/assets/fonts/` (OFL). Google Fonts'dagi o'zgaruvchan shriftdan fontTools bilan statik nusxa olindi. `google_fonts` paketi olib tashlandi: shrift endi internetsiz ishlaydi. Bu faqat mobil ilovaga tegishli, saytda Barlow/Inter qoladi.
- **Yo'l va belgilar** `widgets/road_art.dart` da: `CustomPainter`, SVG koordinatalari aynan ko'chirilgan, yangi paket yo'q.
- **Hero** = keyingi yechilmagan bilet (`/home/` → `next_ticket`, `tickets_solved`, `tickets_total`).
  - Bilet yechilgan hisoblanadi: mashq yakunlangan yoki biletdagi hamma savolga javob berilgan.
  - Kamida bitta javobli ochiq mashq bo'lsa, hero "Davom ettirish" ko'rsatadi.
  - Hamma bilet yechilgan bo'lsa, imtihonga taklif qiladi.
- **Hafta qatori**: `daily.calendar_week`, ya'ni joriy hafta Du–Ya. Eski `week` (oxirgi 7 kun) eski ilova versiyalari uchun qoldirildi.
- **Olib tashlandi**:
  - "Tayyorgarlikni boshlang" bloki;
  - seriya kartasi;
  - imtihon kartasi;
  - bosh sahifadagi maqsad tanlash (u endi Sozlamalar → "Kunlik maqsad" da). `/me/` javobiga `daily_goal_choices` qo'shildi.
- **"Belgilarni mashq qiling" bloki yo'q**: savollarda belgi turkumi saqlanmaydi, soxta foiz qo'yilmadi. Ma'lumot paydo bo'lsa, `RoadSign` tayyor turibdi.
- Sozlamalardagi profil kartasi → `screens/profile_edit.dart` (ism, email; login faqat o'qish uchun).
- Progress 0 bo'lsa to'ldiruvchi chiziq chizilmaydi (`AppProgressBar` o'z painteri bilan).
- Pastki menyu ikonkalari faqat outline.

## Sayt: mobil ilova dizayniga o'tish (2026-12-15)
Foydalanuvchi qarori: "webni ham mobile kabi chiroyli qil". Manba — `mobile/lib/theme.dart` va `design/prava-redesign.html`.
- **Tokenlar** (`static/css/main.css` `:root`): ilova palitrasi (primary `#0054A6`, fon `#F4F6FA`, matn `#0E1B2C`, xato `#B81C24`), radiuslar 14/20/24, kartalar chegarasiz. Sinf nomlari o'zgarmadi — JS va testlar tegilmadi.
- **Shrift:** Onest (Google Fonts) — Barlow/Inter olib tashlandi. Admin hali eski "Yo'l belgisi" uslubida (alohida ish).
- **Bosh sahifa (kirgan foydalanuvchi)** ilovaning bosh ekrani kabi: salom + "Keyingi bilet" hero (`services.ticket_progress`), boshqa ochiq sessiya va Xatolarim qatorlari, Bugungi maqsad + joriy hafta (Du–Ya), Imtihonga tayyorgarlik, keyin biletlar to'ri. Seriya kartasi va mehmon uchun kirish bloki kirgan foydalanuvchiga ko'rsatilmaydi.
- **Kunlik maqsad** tanlash bosh sahifadan Sozlamalar → "Kunlik maqsad" ga ko'chdi (`set_daily_goal` `next=settings` bilan qaytadi).
- Pastki menyu ikonkalari faqat outline; yuqori menyu — "pill" ko'rinishida.
- Ro'yxatdan o'tishda "Parolingiz shifrlangan (xeshlangan) holda saqlanadi" yozuvi olib tashlandi (foydalanuvchi: keraksiz); parol maydoni ostidagi Django validator ro'yxati (bir qatori inglizcha edi) bitta qisqa izohga almashtirildi.
- Bosh sahifa so'rovlari 11 → 13 (keyingi bilet), test chegarasi 13.

## Mobil ilova: ochilish animatsiyasi (2026-12-15)
- `lib/widgets/launch_intro.dart`: `LogoPainter` (P + belgi, `PathMetric.extractPath`) va `LaunchIntro` — bitta `AnimationController`, 1100 ms: 0–180 P, 180–460 belgi chiziladi, 440–660 scale 1→1.07→1, 720–1100 ilova markazdan kengayuvchi aylana (`ClipPath`) ichida ochiladi. Yangi paket yo'q.
- `MaterialApp.builder` ichida butun ilova ustida turadi; daraxt tuzilishi o'zgarmaydi (Navigator, mavzu almashtirish snapshot'i saqlanadi). Birinchi ekran animatsiya ostida darhol quriladi.
- Faqat noldan ochilganda (statik bayroq). Ekranga bosilsa darhol tugaydi; "Animatsiyalar" o'chiq yoki telefonda `disableAnimations` — animatsiyasiz. Yangilanish oynasi `LaunchIntro.done` dan keyin chiqadi.
- Status bar: ko'k qatlamning o'z `AnnotatedRegion`i (oq ikonkalar); aylana yuqoriga yetgach ekran uslubi qaytadi (ClipPath qatlami annotatsiyani kesadi).
- **Geometriya bir xil:** 512 maydon → 288 dp kvadrat, markazdan 0.75 masshtab (P Android 12'ning 192 dp doira niqobiga sig'adi, test bor). Android: `drawable/splash_p.xml`, `launch_background.xml` (ko'k + P), `values(-night)(-v31)/styles.xml` — barcha LaunchTheme'lar ko'k; v31 da `windowSplashScreenBackground` + `windowSplashScreenAnimatedIcon`. `MainActivity` oyna fonini Flutter'ning birinchi kadrigacha ko'k+P qoldiradi, keyin mavzu rangiga o'tkazadi. iOS: LaunchScreen ko'k fon + 288 pt LaunchImage (PNG'lar `flutter test tool/launch_images_test.dart` bilan LogoPainter'dan chiziladi), `UIStatusBarStyleLightContent`.

## Mobil ilova: 3D avtodrom ilova ichida (2026-12-16)
- Kirish joyi: **bosh sahifadagi "Haydash" kartasi** (`DriveCard`, Xatolarim qatoridan keyin; server javob bermasa xato ekrani ostida ham chiqadi — o'yin internetsiz ishlaydi). Foydalanuvchi qarori (2026-12-16): pastki menyuga qo'shilmaydi, u o'zgarmadi (5 ta tugma). `GameScreen.open(context)` — to'liq ekran, yopilganda bosh sahifaga qaytadi.
- O'yin: `3dgame/` → `npm run build:mobile` → `mobile/assets/game/index.html` (bitta fayl, ~790 KB, JS ichida; `</script` ekranlangan). Android WebView'da file:// dan alohida modul skript CORS tufayli yuklanmaydi — shuning uchun inline. Fayl git'ga kiradi; o'yin o'zgarsa qayta yig'ish kerak.
- `webview_flutter` (rasmiy, 4.13) qo'shildi — CLAUDE.md 0.6 ro'yxatidan tashqari, sababi: o'yinni ilova ichida ko'rsatishning boshqa yo'li yo'q. minSdk 24 (paket ham 24 talab qiladi). `url_launcher` yo'q; `NavigationDelegate` faqat `.../flutter_assets/assets/game/index.html` ga ruxsat beradi.
- Kanal: o'yin → ilova `AvtodromApp.postMessage`: `ready` (birinchi kadr), `exit`, `error:webgl|context|start`. Ilova → o'yin: `window.avtodromApp.pause()` (fonga o'tganda — AppLifecycleListener inactive/hide), `.back()` (Android orqaga: haydashda — pauza menyusi, menyu ochiq bo'lsa — chiqish; sozlamalar/mashqlar ro'yxatida — bosh menyuga).
- `GameScreen`: landscape + immersiveSticky; `dispose` da orientatsiya (ilova cheklamaydi → `[]`), ikkala tizim paneli, status bar uslubi va `keepScreenOn(false)` tiklanadi. Ekran yoniq — `MainActivity` "uz.prava/updater" kanaliga `keepScreenOn` (FLAG_KEEP_SCREEN_ON). Yuklanish — ko'k fon, 20 s da tayyor bo'lmasa yoki xato bo'lsa — xabar, "Qayta urinish", "Chiqish". WebView `SafeArea` ichida (notch).
- O'yin tomoni (faqat `window.AvtodromApp` bo'lsa): doim sensorli boshqaruv, menyu tepasida doim ko'rinadigan "✕ Chiqish" (haydash paytida: ☰ Menyu → Chiqish), pixelRatio ≤ 1.5, menyu/pauza/natija ochiq bo'lsa bitta kadr chizilib render to'xtaydi. Avto-sifat: foydalanuvchi sozlamada o'zi tanlamagan bo'lsa (`qualityChosen`), haydashning dastlabki 5 s'ida o'rtacha FPS < 28 → bir pog'ona past, "Grafika pasaytirildi". Imtihon yo'qolmasin deb sahifa qayta yuklanmaydi: pixelRatio va soya darhol, antialias keyingi ochilishda. Sensorli rejimda klaviatura yordami yashirin, hint'lar tugma nomi bilan ("(P) tugmasini bosing").
- Telefonda (Galaxy A15) ikkinchi barmoq ba'zan o'yinga yetmasdi, rul bosilgancha qotib qolardi: logcat'da Android ikkinchi barmoqni (ACTION_POINTER_DOWN) ilovaga yetkazgani ko'rindi. WebView endi **hybrid composition** (`AndroidWebViewWidgetCreationParams(displayWithHybridComposition: true)`) va `EagerGestureRecognizer` bilan — shundan keyin log ikkala barmoq ham o'yinga yetganini ko'rsatdi. Shu uchun `webview_flutter_android` to'g'ridan-to'g'ri qaram (dependency) qilib qo'shildi. O'yindagi `console.*` xabarlari logcat'ga `flutter` tegi bilan `[game] ...` ko'rinishida chiqadi.
- O'yin HUD'i qayta chizildi (to'q "shisha" uslub, chap qo'lda rul, o'rta bo'sh) — batafsil `3dgame/docs/02_qarorlar.md`.
- Release APK: 51 027 841 → 52 009 413 bayt (+0.94 MB).
- Telefonda sinalmagan (faqat Chrome'da soxta kanal bilan va widget testlarda tekshirildi): WebView'da WebGL/unumdorlik, multitouch (Chrome'da sintetik pointer hodisalari bilan ishladi), orqaga tugmasi, qo'ng'iroq/Home'da pauza va ovoz to'xtashi, immersive va notch, ekran o'chmasligi, chiqishdan keyin tik holatga qaytish, WebGL konteksti yo'qolishi.

## Kirish himoyasi (2026-12-20)
- **Urinishlar cheklovi** (`accounts/lockout.py`): bitta login + IP uchun 5 ta xato → 15 daqiqa blok; bitta IP'dan jami 50 ta xato → 15 daqiqa blok (mobil operatorlarda ko'p odam bitta IP ortida, shuning uchun chegara baland). Sayt va API hisoblagichi umumiy. Qo'shimcha jadval `kirish_urinishlari` — kesh emas, chunki gunicorn workerlari keshni bo'lishmaydi; kalitlar xesh. Blok IP'ga bog'langan, ya'ni begona odam adminni butunlay bloklab qo'ya olmaydi.
- Blokni qo'lda ochish: `python manage.py shell -c "from accounts.models import LoginThrottle as T; T.objects.all().delete()"`.
- DRF `NUM_PROXIES = 1` — ilgari 30/daqiqa cheklovini soxta `X-Forwarded-For` bilan aylanib o'tsa bo'lardi.
- **Admin manzili** `.env` dagi `ADMIN_URL` dan (sukut: `admin`). Serverda tasodifiy, `/admin/` → 404; repoga yozilmaydi. Admin uni eslab qolishi shart emas: login'dan keyin panelga o'zi o'tadi.

## Rasmlar tiniqlashtirildi (2026-12-21)
- 901 ta `_asl.jpeg` rasm Upscayl (model `upscayl-standard-4x`, Intel GPU) bilan 4x kattalashtirildi, keyin 2x ga kichraytirilib JPEG q85 qilindi → `savollar/rasmlar_2x/<nom>_2x.jpg` (gitignore, jami ~61 MB). Har nusxa asli bilan solishtirildi: GPU vaqti-vaqti bilan `vkQueueSubmit failed -4` beradi va **xatosiz qora rasm** chiqaradi, shuning uchun tekshiruv bo'lmasa buzuq nusxa o'tib ketadi.
- 895 ta savol `_2x.jpg` ga o'tkazildi: `python manage.py use_upscaled_images --exclude <ro'yxat> --apply`. Asli qolganlar (shag'al/rels naqshi o'ylab topilgan): `b047_s03_0, b047_s05_0, b052_s05_0, b013_s07_0, b030_s05_0, b009_s01_0`. Belgi, raqam, strelka ma'nosi o'zgargani topilmadi. Ma'lum kamchilik: shag'alli asfaltda ba'zan to'rtburchak silliq dog' (model xususiyati, foydalanuvchi qabul qildi).
- Asl fayllar o'chirilmagan. Qaytarish: `use_upscaled_images --revert --apply`. Lokal zaxira: `backups/prava_20261221_0155.dump`.
- #6977 (71-bilet) #6750 (57-bilet) bilan aynan bir xil (matn, javoblar, rasm), lekin rasmi boshqa nomli faylda edi → `question_key` takrorni sezmay, ikkalasi bitta imtihonga tushishi mumkin edi. #6977 rasmi `questions/b086_s02_0_2x.jpg` ga ulandi (faqat bazada, lokal + server; server zaxirasi `/root/db-before-6977.dump`). Takroriy guruhlar 17 → 18. Matni bir xil, rasmi deyarli bir xil boshqa juftlar ko'rib chiqildi: #6103/#6153 (rasmda kichik farq, kalit bir xil) — o'zgartirilmadi; #6163/#6173 va #6639/#6640 — boshqa savollar.
- 2026-12-21: #6153 (17-bilet) ham #6103 (14-bilet) rasmiga `questions/b021_s05_0_2x.jpg` ulandi (foydalanuvchi qarori; to'g'ri javob ikkalasida "Koʻk avtomobil", rasmlar faqat yashil avtomobil oldidagi chiziq bilan farq qilardi). Lokal + server, zaxira `/root/db-before-6153.dump`. Takroriy guruhlar 18 → 19.

## Server xavfsizligi (2026-12-21)
- `SECURE_HSTS_SECONDS=31536000` (1 yil) serverdagi `.env` da; ilgari 3600. Oldin `certbot renew --dry-run` muvaffaqiyatli o'tdi, `certbot.timer` faol. Sertifikat yangilanmay qolsa sayt brauzerlarda ochilmaydi — muddatni kuzatib turing.
- Serverdagi `demo` akkaunti paroli o'zgartirildi (`demo12345` README'da ochiq edi), eski API tokeni o'chirildi. Yangi parol repoda yo'q. Lokal `seed_data` dagi demo/admin parollari o'zgarmagan.

## Saqlanganlar, qidiruv, xabar, imtihon sanasi, javoblarni aralashtirish (2026-12-23)
app.osonprava.uz bilan solishtirishdan keyin tanlangan 1-bosqich. Mantiq `quiz/library.py` da (sayt va API uchun bitta).
- **Javoblar tartibi** har sessiyada boshqacha, sessiya ichida o'zgarmaydi: `ExamAnswer.display_answers`, urug' = `imtihon_id:savol_id` (bazaga yozilmaydi). Boshqa variantlarga o'rni bilan ishora qiladigan savollar ("1 va 2.", "C va B javoblar toʻgʻri", "Yuqoridagi barcha...") **aralashtirilmaydi** — `quiz/utils.py: has_positional_answers` (1350 faol savoldan 247 tasi).
- **Saqlangan savollar** — `saqlangan_savollar` jadvali, `/saqlanganlar/`, yangi rejim `Exam.MODE_SAVED = "saved"` (mashq kabi statistikaga kiradi).
- **Qidiruv** — `/qidiruv/?q=`: savol va javob matni yoki ID, tutuq belgilari farqsiz; solishtirish Python'da, ko'pi bilan 50 natija.
- **Imtihon ketayotganda** qidiruv va saqlanganlarda to'g'ri javob va izoh berilmaydi (server ham yubormaydi).
- **Xato haqida xabar** — `savol_xabarlari` jadvali, admin'da "Xabarlar". Bir o'quvchidan bitta savolga bitta ochiq xabar (qayta yuborilsa yangilanadi).
- **Imtihon sanasi** — `User.exam_date` (bugundan 2 yilgacha), bosh sahifada "Imtihongacha N kun". O'tib ketsa yana "sanani belgilang" chiqadi.
- API: `GET/POST /saved/`, `GET /questions/search/`, `POST /questions/<id>/save/`, `POST /questions/<id>/report/`, `POST /me/exam-date/`.
- Ilovaga `flutter_localizations` (Flutter SDK tarkibida) qo'shildi — sana tanlash oynasi o'zbekcha chiqishi uchun.

## Savollar mavzular bo'yicha (2026-12-23)
- `Topic` = **bilet** (o'zgarmadi), `Theme` = **mavzu** (`savol_mavzulari` jadvali, 16 ta). `Question.theme` ixtiyoriy; har savol bitta mavzuda.
- Taqsimot qo'lda tuzilgan va foydalanuvchi ko'rib chiqqan: `savollar/mavzular.json`. Savol ID emas, matn + rasm izi (`theme_key`) bo'yicha topiladi. Bazaga: `python manage.py assign_themes` (mavzusi bor savolga tegmaydi, `--force` — fayldagidek qiladi). Yangi o'rnatishda `seed_data` dan keyin ishga tushiriladi.
- Mashq: `/mavzular/bolimlar/`, `Exam.MODE_THEME`, `services.start_theme` — 20 tagacha savol, avval hali to'g'ri yechilmaganlari (290 savollik mavzuni ham oxiriga yetkazsa bo'lsin). Foiz — mashqda kamida bir marta to'g'ri yechilganlar ulushi (biletlardagi bilan bir xil qoida).
- API: `GET /themes/`, `POST /themes/<slug>/practice/`; sessiyadagi `topic` — bilet yoki mavzu nomi. Ilovada "Mashq" ekrani: Biletlar | Mavzular yorliqlari.
- Admin: "Mavzular" bo'limi; savol mavzusi savol sahifasida o'zgartiriladi, ro'yxatda filtr bor.

## Yo'l belgilari ma'lumotnomasi (2026-12-23)
- `/belgilar/` (kirmaganlarga ham ochiq), API `GET /signs/`, ilovada "Yoʻl belgilari" ekrani. Qidiruv raqam yoki nom bo'yicha; "3.2" yozilsa 5.13.2 chiqmaydi (raqam so'z boshidan mos keladi).
- **Matn manbasi:** VM 172-son qarori, 1-ilova (lex.uz/docs/-5953883, 2026-10-29 dagi 596-son o'zgarishigacha). Izohlar qisqartirib, o'z so'zimiz bilan yozilgan. Qoida o'zgarsa — `savollar/belgilar.txt` tahrirlanadi.
- **Bazada emas, faylda** (`savollar/belgilar.json`): foydalanuvchiga bog'liq emas, kam o'zgaradi, so'rov ketmaydi. Yig'ish: `python tools/build_signs.py` (rasm + JSON, `--only-data` — faqat matn).
- **Rasmlar:** Wikimedia Commons (public domain, CC0, CC BY-SA) → 480px WebP, `static/img/signs/`. Muallif va litsenziya `/belgilar/manba/` da va ilovada ko'rsatiladi — CC BY-SA talabi, olib tashlanmasin. Asl fayllar repoda yo'q: `python tools/fetch_signs.py` (sekin, 429 da kutadi).
- Commons'da yo'q yoki rasmiysidan farq qiladigan 29 ta belgi o'zimiz chizilgan: `tools/sign_drawings.py`.
- Vikipediyadagi raqamlar qarordan farq qiladi, qaror bo'yicha tuzatildi: 4.2.1/4.2.2 (chap/o'ng), 4.9.2/4.9.3, 5.10.x, 5.17.3/4, 5.19.2/3, 5.32.2/3, 5.34.1/2, 1.29 (tunnel).
- 5.8.4 va 5.8.6: qarordagi jadvalda rasmlari nomiga teskari ("boshlanishi" ostida qo'shilayotgan tasma). Biz matnga mos qo'ydik: 5.8.4 — tasma ajraladi, 5.8.6 — tasma tugaydi.

## Biletlar 20 savollik bo'ldi (2026-12-31)
- Foydalanuvchi qarori: `TICKET_QUESTION_COUNT` 15 → 20 (imtihondagi savollar soni bilan bir xil). 1350 faol savol → 68 bilet, oxirgisida 10 ta.
- Ishlab turgan bazada: `python manage.py regroup_tickets` (ko'rsatadi) → zaxira → `--apply`. `seed_data --reset` ishlatilmaydi — u izohlar va tarixni o'chiradi.
- Eski mashqlar yangi biletlarga to'g'ri kelmaydi: ularning `topic` i bo'shatiladi (tarixda "Mashq" deb ko'rinadi, ball o'zgarmaydi). `ticket_progress` biletdagi hamma faol savol mashqda o'tilgan bo'lsa ham biletni yechilgan deb sanaydi.
- `savollar/izohlar/bilet_NNN.json` nomlari eski (15 talik) raqamlar bo'yicha; import `question_id` bilan ishlaydi, ta'sir qilmaydi.

## Yangi bosh sahifa va tungi rejim (2026-12-31)
- PR #1 (`design-refresh`, AmirqulovBaxromjon) asosida: ko'rsatkichlar, kuchsiz biletlar, oxirgi natijalar, tungi rejim, belgi oynasi.
- **Ranglar ilovadagidek qoldi:** yorug' va tungi tokenlar `mobile/lib/theme.dart` dan. Biri o'zgarsa, ikkinchisi ham o'zgartiriladi. Gradient ishlatilmaydi.
- Tungi rejimda to'ldirish va matn ranglari ajratilgan: `--primary` / `--primary-text`, `--success` / `--success-fill`, `--danger` / `--danger-fill` (oq matn ostida `-fill`), `--bar` — progress chiziqlari.
- Rejim qurilma sozlamasidan olinadi, tugma bosilsa `localStorage` (`pq-theme`) da saqlanadi. Admin'ga ta'sir qilmaydi.
- Statistika servislarda: `answer_summary`, `recent_results`. `topic_progress` va `ticket_progress` tayyor biletlar ro'yxatini qabul qiladi (ortiqcha so'rov yo'q).
- PR'dan olinmadi: "internetsiz ham mashq qiling" (ilovada mashq internet talab qiladi), taxminiy vaqtlar (hisoblanmagan), takroriy kun/sana belgilari.
