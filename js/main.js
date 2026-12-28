/* =====================================================================
   Київський фаховий коледж цифрових технологій та економіки
   Клієнтська логіка порталу «Мій коледж» та синхронізація з БД (REST API)
   ===================================================================== */

(function () {
  'use strict';

  const STORAGE_THEME = 'kfcte_theme';
  const STORAGE_GRADES = 'kfcte_grades_v1';
  const STORAGE_SCHEDULE = 'kfcte_schedule_v1';
  const STORAGE_MATERIALS = 'kfcte_materials_v1';
  const STORAGE_DOWNLOADS = 'kfcte_downloads_v1';
  const CONTACT_EMAIL = 'zadoya648@gmail.com';
  const SYNC_INTERVAL_MS = 15000;
  const PROD_API_ORIGIN = 'https://miy-koledzh-zadoya.netlify.app';
  const API_BASE =
    location.hostname === 'miy-koledzh-zadoya.netlify.app' ||
    location.hostname === 'localhost' ||
    location.hostname === '127.0.0.1'
      ? ''
      : PROD_API_ORIGIN;

  const ICONS = {
    moon: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M21 12.79A9 9 0 1 1 11.21 3 7 7 0 0 0 21 12.79z"/></svg>',
    sun: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="5"/><line x1="12" y1="1" x2="12" y2="3"/><line x1="12" y1="21" x2="12" y2="23"/><line x1="4.22" y1="4.22" x2="5.64" y2="5.64"/><line x1="18.36" y1="18.36" x2="19.78" y2="19.78"/><line x1="1" y1="12" x2="3" y2="12"/><line x1="21" y1="12" x2="23" y2="12"/><line x1="4.22" y1="19.78" x2="5.64" y2="18.36"/><line x1="18.36" y1="5.64" x2="19.78" y2="4.22"/></svg>',
    menu: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" aria-hidden="true"><line x1="3" y1="6" x2="21" y2="6"/><line x1="3" y1="12" x2="21" y2="12"/><line x1="3" y1="18" x2="21" y2="18"/></svg>',
    close: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" aria-hidden="true"><line x1="18" y1="6" x2="6" y2="18"/><line x1="6" y1="6" x2="18" y2="18"/></svg>',
    download: '<svg viewBox="0 0 24 24" width="14" height="14" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4"/><polyline points="7 10 12 15 17 10"/><line x1="12" y1="15" x2="12" y2="3"/></svg>',
    trash: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><polyline points="3 6 5 6 21 6"/><path d="M19 6l-1 14a2 2 0 0 1-2 2H8a2 2 0 0 1-2-2L5 6"/><path d="M10 11v6"/><path d="M14 11v6"/><path d="M9 6V4a1 1 0 0 1 1-1h4a1 1 0 0 1 1 1v2"/></svg>'
  };

  function isHttpOrigin() {
    return location.protocol === 'http:' || location.protocol === 'https:';
  }

  /* ---------- Utilities ---------- */
  function showToast(msg) {
    let el = document.getElementById('app-toast');
    if (!el) {
      el = document.createElement('div');
      el.id = 'app-toast';
      el.className = 'toast';
      el.setAttribute('role', 'status');
      el.setAttribute('aria-live', 'polite');
      document.body.appendChild(el);
    }
    el.textContent = msg;
    el.classList.add('show');
    clearTimeout(el._timer);
    el._timer = setTimeout(() => el.classList.remove('show'), 3400);
  }

  function scoreToEcts(score) {
    if (score >= 90) return 'A';
    if (score >= 82) return 'B';
    if (score >= 74) return 'C';
    if (score >= 64) return 'D';
    if (score >= 60) return 'E';
    if (score >= 35) return 'FX';
    return 'F';
  }

  function formatTime(iso) {
    try {
      const d = iso ? new Date(iso) : new Date();
      return d.toLocaleTimeString('uk-UA', { hour: '2-digit', minute: '2-digit', second: '2-digit' });
    } catch (_) {
      return '';
    }
  }

  function escapeHtml(str) {
    return String(str)
      .replace(/&/g, '&amp;')
      .replace(/</g, '&lt;')
      .replace(/>/g, '&gt;')
      .replace(/"/g, '&quot;')
      .replace(/'/g, '&#39;');
  }

  /* ---------- Theme Switcher ---------- */
  function initTheme() {
    const saved = localStorage.getItem(STORAGE_THEME);
    if (saved === 'dark') {
      document.documentElement.setAttribute('data-theme', 'dark');
    }
    const btn = document.getElementById('theme-toggle');
    if (!btn) return;
    const syncIcon = () => {
      const dark = document.documentElement.getAttribute('data-theme') === 'dark';
      btn.innerHTML = dark ? ICONS.sun : ICONS.moon;
      btn.setAttribute('aria-label', dark ? 'Увімкнути світлу тему' : 'Увімкнути темну тему');
    };
    syncIcon();
    btn.addEventListener('click', () => {
      const isDark = document.documentElement.getAttribute('data-theme') === 'dark';
      if (isDark) {
        document.documentElement.removeAttribute('data-theme');
        localStorage.setItem(STORAGE_THEME, 'light');
      } else {
        document.documentElement.setAttribute('data-theme', 'dark');
        localStorage.setItem(STORAGE_THEME, 'dark');
      }
      syncIcon();
    });
  }

  /* ---------- Mobile Burger Menu ---------- */
  function initMobileMenu() {
    const burger = document.getElementById('burger-btn');
    const nav = document.getElementById('main-nav');
    if (!burger || !nav) return;

    const setOpen = (isOpen) => {
      nav.classList.toggle('open', isOpen);
      burger.setAttribute('aria-expanded', String(isOpen));
      burger.innerHTML = isOpen ? ICONS.close : ICONS.menu;
    };

    burger.addEventListener('click', (e) => {
      e.stopPropagation();
      setOpen(!nav.classList.contains('open'));
    });
    nav.querySelectorAll('a').forEach((link) => link.addEventListener('click', () => setOpen(false)));
    document.addEventListener('click', (e) => {
      if (nav.classList.contains('open') && !nav.contains(e.target) && !burger.contains(e.target)) {
        setOpen(false);
      }
    });
  }

  /* ---------- Scroll to Top ---------- */
  function initScrollTop() {
    const btn = document.getElementById('scroll-top-btn');
    if (!btn) return;
    window.addEventListener('scroll', () => {
      btn.classList.toggle('visible', window.scrollY > 360);
    }, { passive: true });
    btn.addEventListener('click', () => window.scrollTo({ top: 0, behavior: 'smooth' }));
  }

  /* ---------- Modals ---------- */
  function openModal(id) {
    const backdrop = document.getElementById(id);
    if (!backdrop) return;
    backdrop.classList.add('open');
    document.body.style.overflow = 'hidden';
  }

  function closeModal(backdrop) {
    if (!backdrop) return;
    backdrop.classList.remove('open');
    if (!document.querySelector('.modal-backdrop.open')) {
      document.body.style.overflow = '';
    }
  }

  function initModals() {
    document.querySelectorAll('.modal-backdrop').forEach((backdrop) => {
      backdrop.addEventListener('click', (e) => {
        if (e.target === backdrop) closeModal(backdrop);
      });
      backdrop.querySelectorAll('[data-close-modal]').forEach((btn) => {
        btn.addEventListener('click', () => closeModal(backdrop));
      });
    });

    document.addEventListener('keydown', (e) => {
      if (e.key === 'Escape') {
        document.querySelectorAll('.modal-backdrop.open').forEach(closeModal);
      }
    });

    document.querySelectorAll('[data-news-key]').forEach((btn) => {
      btn.addEventListener('click', () => {
        const key = btn.getAttribute('data-news-key');
        const item = window.COLLEGE_DATA && window.COLLEGE_DATA.news[key];
        if (!item) return;
        const titleEl = document.getElementById('news-modal-title');
        const metaEl = document.getElementById('news-modal-meta');
        const bodyEl = document.getElementById('news-modal-body');
        if (titleEl) titleEl.textContent = item.title;
        if (metaEl) metaEl.textContent = `${item.category} • ${item.date}`;
        if (bodyEl) bodyEl.textContent = item.body;
        openModal('news-modal');
      });
    });
  }

  /* ---------- Hero Slider ---------- */
  function initSlider() {
    const slider = document.getElementById('hero-slider');
    if (!slider) return;
    const slides = Array.from(slider.querySelectorAll('.hero-slide'));
    const dots = Array.from(slider.querySelectorAll('.slider-dot'));
    const prevBtn = slider.querySelector('.slider-prev');
    const nextBtn = slider.querySelector('.slider-next');
    if (slides.length < 2) return;

    let current = 0;
    let timer = null;

    function goTo(index) {
      current = (index + slides.length) % slides.length;
      slides.forEach((s, i) => s.classList.toggle('active', i === current));
      dots.forEach((d, i) => {
        d.classList.toggle('active', i === current);
        d.setAttribute('aria-selected', String(i === current));
      });
    }

    function startAuto() {
      stopAuto();
      timer = setInterval(() => goTo(current + 1), 6500);
    }

    function stopAuto() {
      if (timer) clearInterval(timer);
    }

    if (prevBtn) prevBtn.addEventListener('click', () => { goTo(current - 1); startAuto(); });
    if (nextBtn) nextBtn.addEventListener('click', () => { goTo(current + 1); startAuto(); });
    dots.forEach((d, i) => d.addEventListener('click', () => { goTo(i); startAuto(); }));

    slider.addEventListener('mouseenter', stopAuto);
    slider.addEventListener('mouseleave', startAuto);
    slider.addEventListener('keydown', (e) => {
      if (e.key === 'ArrowLeft') { goTo(current - 1); startAuto(); }
      if (e.key === 'ArrowRight') { goTo(current + 1); startAuto(); }
    });

    startAuto();
  }

  /* ---------- FAQ Accordion ---------- */
  function initAccordion() {
    document.querySelectorAll('.acc-trigger').forEach((btn) => {
      btn.addEventListener('click', () => {
        const item = btn.closest('.acc-item');
        const expanded = item.classList.toggle('open');
        btn.setAttribute('aria-expanded', String(expanded));
      });
    });
  }

  /* ---------- Home KPI Live Hydration ---------- */
  async function initHomeKpi() {
    const kpiGrades = document.getElementById('kpi-grades-count');
    if (!kpiGrades || !isHttpOrigin()) return;
    try {
      const res = await fetch(`${API_BASE}/api/portal`, { cache: 'no-store' });
      if (!res.ok) return;
      const data = await res.json();
      if (data.tableCounts && typeof data.tableCounts.grades === 'number') {
        kpiGrades.textContent = String(data.tableCounts.grades);
      }
    } catch (_) {}
  }

  /* ---------- Portal Dashboard (portal.html) ---------- */
  function initPortal() {
    const portalRoot = document.getElementById('portal-app');
    if (!portalRoot || !window.COLLEGE_DATA) return;

    let cloudOnline = false;
    let pendingDeleteId = null;
    let pendingDeleteScheduleId = null;
    let pendingDeleteMaterialId = null;
    let scheduleData = loadLocalSchedule();
    let grades = loadLocalGrades();
    let materialsData = loadLocalMaterials();
    let teachersList = [];
    let classroomsList = [];
    let auditLogData = [];
    let tableCounts = {};
    let downloadsMap = loadLocalDownloads();

    const DAY_LABELS = { 1: 'Понеділок', 2: 'Вівторок', 3: 'Середа', 4: 'Четвер', 5: 'П’ятниця', 6: 'Субота' };
    const PAIR_TIME_LABELS = {
      1: '08:30–09:50', 2: '10:05–11:25', 3: '11:55–13:15',
      4: '13:30–14:50', 5: '15:05–16:25', 6: '16:40–18:00'
    };

    function loadLocalSchedule() {
      try {
        const raw = localStorage.getItem(STORAGE_SCHEDULE);
        if (raw) return JSON.parse(raw);
      } catch (_) {}
      return window.COLLEGE_DATA.schedule.slice();
    }

    function loadLocalMaterials() {
      try {
        const raw = localStorage.getItem(STORAGE_MATERIALS);
        if (raw) return JSON.parse(raw);
      } catch (_) {}
      return window.COLLEGE_DATA.materials.slice();
    }

    function loadLocalGrades() {
      try {
        const raw = localStorage.getItem(STORAGE_GRADES);
        if (raw) return JSON.parse(raw);
      } catch (_) {}
      return window.COLLEGE_DATA.grades.slice();
    }

    function loadLocalDownloads() {
      try {
        const raw = localStorage.getItem(STORAGE_DOWNLOADS);
        if (raw) return JSON.parse(raw);
      } catch (_) {}
      return {};
    }

    // Sync status indicator
    const syncDot = document.getElementById('sync-dot');
    const syncText = document.getElementById('sync-text');
    const syncTime = document.getElementById('sync-time');
    const refreshBtn = document.getElementById('refresh-db-btn');

    function setSyncState(mode, label, iso) {
      if (syncDot) {
        syncDot.classList.remove('online', 'offline', 'syncing');
        syncDot.classList.add(mode);
      }
      if (syncText) syncText.textContent = label;
      if (syncTime && iso) syncTime.textContent = `Оновлено о ${formatTime(iso)}`;
      if (refreshBtn) refreshBtn.classList.toggle('is-spinning', mode === 'syncing');
    }

    // Tabs
    const tabBtns = portalRoot.querySelectorAll('.tab-btn');
    const tabPanels = portalRoot.querySelectorAll('.tab-panel');
    tabBtns.forEach((btn) => {
      btn.addEventListener('click', () => {
        const target = btn.getAttribute('data-tab');
        tabBtns.forEach((b) => {
          b.classList.toggle('active', b === btn);
          b.setAttribute('aria-selected', String(b === btn));
        });
        tabPanels.forEach((p) => p.classList.toggle('active', p.id === `tab-${target}`));
      });
    });

    // --- 1. Schedule ---
    const schBody = document.getElementById('schedule-tbody');
    const schGroup = document.getElementById('sch-group');
    const schDay = document.getElementById('sch-day');
    const schType = document.getElementById('sch-type');
    const schCount = document.getElementById('sch-count');

    function renderSchedule() {
      const grp = schGroup ? schGroup.value : 'all';
      const day = schDay ? schDay.value : 'all';
      const type = schType ? schType.value : 'all';
      const rows = scheduleData.filter((r) =>
        (grp === 'all' || r.group === grp) &&
        (day === 'all' || String(r.dayNum) === day) &&
        (type === 'all' || r.type === type)
      );
      if (schCount) schCount.textContent = String(rows.length);
      if (!schBody) return;
      if (!rows.length) {
        schBody.innerHTML = '<tr><td colspan="7" style="text-align:center;color:var(--muted);padding:1.5rem;">За обраними фільтрами занять не знайдено.</td></tr>';
        return;
      }
      schBody.innerHTML = rows.map((r) => `
        <tr>
          <td><strong>${escapeHtml(r.day)}</strong><br><small style="color:var(--muted)">${r.pair} пара (${escapeHtml(r.time)})</small></td>
          <td><span class="chip chip-primary">${escapeHtml(r.group)}</span></td>
          <td><strong>${escapeHtml(r.discipline)}</strong></td>
          <td><span class="chip chip-accent">${escapeHtml(r.type)}</span></td>
          <td>${escapeHtml(r.teacher)}</td>
          <td>${escapeHtml(r.room)}</td>
          <td class="td-actions">
            <button type="button" class="btn-icon-danger" data-delete-schedule="${escapeHtml(r.id)}" data-delete-info="${escapeHtml(r.group + ' • ' + r.day + ', ' + r.pair + ' пара — ' + r.discipline)}" title="Видалити пару" aria-label="Видалити пару ${escapeHtml(r.discipline)}">${ICONS.trash}</button>
          </td>
        </tr>
      `).join('');

      schBody.querySelectorAll('[data-delete-schedule]').forEach((btn) => {
        btn.addEventListener('click', () => {
          pendingDeleteScheduleId = Number(btn.getAttribute('data-delete-schedule'));
          const infoEl = document.getElementById('delete-schedule-info');
          if (infoEl) infoEl.textContent = btn.getAttribute('data-delete-info') || '';
          openModal('delete-schedule-modal');
        });
      });
    }
    [schGroup, schDay, schType].forEach((el) => el && el.addEventListener('change', renderSchedule));

    const openAddScheduleBtn = document.getElementById('open-add-schedule');
    if (openAddScheduleBtn) {
      openAddScheduleBtn.addEventListener('click', () => {
        const errEl = document.getElementById('new-sch-error');
        if (errEl) errEl.classList.remove('visible');
        openModal('add-schedule-modal');
      });
    }

    const addScheduleForm = document.getElementById('add-schedule-form');
    if (addScheduleForm) {
      addScheduleForm.addEventListener('submit', async (e) => {
        e.preventDefault();
        const group = document.getElementById('new-sch-group').value;
        const dayNum = Number(document.getElementById('new-sch-day').value);
        const pair = Number(document.getElementById('new-sch-pair').value);
        const type = document.getElementById('new-sch-type').value;
        const discipline = document.getElementById('new-sch-discipline').value;
        const teacherSel = document.getElementById('new-sch-teacher');
        const roomSel = document.getElementById('new-sch-room');
        const teacherId = teacherSel && teacherSel.value ? Number(teacherSel.value) : null;
        const classroomId = roomSel && roomSel.value ? Number(roomSel.value) : null;
        const errEl = document.getElementById('new-sch-error');
        const submitBtn = addScheduleForm.querySelector('button[type="submit"]');

        if (!group || !discipline || !Number.isInteger(dayNum) || !Number.isInteger(pair)) {
          errEl.textContent = 'Перевірте правильність усіх полів пари.';
          errEl.classList.add('visible');
          return;
        }
        errEl.classList.remove('visible');
        if (submitBtn) submitBtn.disabled = true;

        if (cloudOnline) {
          try {
            const res = await fetch(`${API_BASE}/api/schedule`, {
              method: 'POST',
              headers: { 'Content-Type': 'application/json' },
              body: JSON.stringify({ group, dayNum, pair, type, discipline, teacherId, classroomId })
            });
            const payload = await res.json().catch(() => ({}));
            if (!res.ok) {
              errEl.textContent = payload.error || 'Не вдалося додати пару в базу даних.';
              errEl.classList.add('visible');
              return;
            }
            addScheduleForm.reset();
            closeModal(document.getElementById('add-schedule-modal'));
            await fetchPortalData(false);
            showToast(`Пару «${discipline}» додано до розкладу ${group}.`);
          } catch (_) {
            errEl.textContent = 'Помилка зв’язку із сервером. Спробуйте ще раз.';
            errEl.classList.add('visible');
          } finally {
            if (submitBtn) submitBtn.disabled = false;
          }
        } else {
          const teacherLabel = teacherSel && teacherSel.selectedOptions[0] ? teacherSel.selectedOptions[0].textContent : 'Мельник О. В.';
          const roomLabel = roomSel && roomSel.selectedOptions[0] ? roomSel.selectedOptions[0].textContent : 'Корп. 1, ауд. 301';
          scheduleData.push({
            id: Date.now(),
            group,
            day: DAY_LABELS[dayNum] || 'Понеділок',
            dayNum,
            pair,
            time: PAIR_TIME_LABELS[pair] || '08:30–09:50',
            discipline,
            type,
            teacher: teacherLabel,
            room: roomLabel
          });
          localStorage.setItem(STORAGE_SCHEDULE, JSON.stringify(scheduleData));
          renderSchedule();
          addScheduleForm.reset();
          closeModal(document.getElementById('add-schedule-modal'));
          showToast('Пару збережено локально (офлайн-режим).');
          if (submitBtn) submitBtn.disabled = false;
        }
      });
    }

    const confirmDeleteScheduleBtn = document.getElementById('confirm-delete-schedule');
    if (confirmDeleteScheduleBtn) {
      confirmDeleteScheduleBtn.addEventListener('click', async () => {
        if (!pendingDeleteScheduleId) return;
        const targetId = pendingDeleteScheduleId;
        confirmDeleteScheduleBtn.disabled = true;
        if (cloudOnline) {
          try {
            const res = await fetch(`${API_BASE}/api/schedule/${targetId}`, { method: 'DELETE' });
            if (!res.ok) {
              showToast('Не вдалося видалити пару з бази даних.');
              return;
            }
            closeModal(document.getElementById('delete-schedule-modal'));
            await fetchPortalData(false);
            showToast('Пару видалено з розкладу (подію зафіксовано в audit_log).');
          } catch (_) {
            showToast('Помилка з’єднання під час видалення.');
          } finally {
            confirmDeleteScheduleBtn.disabled = false;
            pendingDeleteScheduleId = null;
          }
        } else {
          scheduleData = scheduleData.filter((r) => r.id !== targetId);
          localStorage.setItem(STORAGE_SCHEDULE, JSON.stringify(scheduleData));
          renderSchedule();
          closeModal(document.getElementById('delete-schedule-modal'));
          showToast('Пару видалено локально.');
          confirmDeleteScheduleBtn.disabled = false;
          pendingDeleteScheduleId = null;
        }
      });
    }

    // --- 2. Gradebook + ECTS Distribution + Add/Delete ---
    const grBody = document.getElementById('grades-tbody');
    const grSearch = document.getElementById('gr-search');
    const grGroup = document.getElementById('gr-group');
    const grDisc = document.getElementById('gr-discipline');
    const grStatCount = document.getElementById('gr-stat-count');
    const grStatAvg = document.getElementById('gr-stat-avg');
    const grStatA = document.getElementById('gr-stat-a');
    const grStatPass = document.getElementById('gr-stat-pass');
    const studentsDatalist = document.getElementById('students-datalist');

    function populateDisciplineFilter() {
      if (!grDisc) return;
      const cur = grDisc.value;
      const unique = Array.from(new Set(grades.map((g) => g.discipline))).sort();
      grDisc.innerHTML = '<option value="all">Усі дисципліни</option>' +
        unique.map((d) => `<option value="${escapeHtml(d)}">${escapeHtml(d)}</option>`).join('');
      if (unique.includes(cur)) grDisc.value = cur;
    }

    function populateStudentsDatalist(studentsList) {
      if (!studentsDatalist) return;
      const names = Array.from(new Set(
        (studentsList && studentsList.length
          ? studentsList.map((s) => s.name)
          : grades.map((g) => g.student))
      )).sort();
      studentsDatalist.innerHTML = names.map((n) => `<option value="${escapeHtml(n)}">`).join('');
    }

    function populateSelectById(id, items, getValue, getLabel) {
      const sel = document.getElementById(id);
      if (!sel || !Array.isArray(items) || !items.length) return;
      const cur = sel.value;
      sel.innerHTML = items.map((item) => `<option value="${escapeHtml(getValue(item))}">${escapeHtml(getLabel(item))}</option>`).join('');
      const values = items.map((i) => String(getValue(i)));
      if (values.includes(cur)) sel.value = cur;
    }

    function populateAddGradeDisciplines(list) {
      populateSelectById('new-gr-discipline', list, (d) => d, (d) => d);
      populateSelectById('new-sch-discipline', list, (d) => d, (d) => d);
      populateSelectById('new-mat-discipline', list, (d) => d, (d) => d);
    }

    function populateReferenceSelects(groups, teachers, classrooms) {
      if (Array.isArray(groups) && groups.length) {
        populateSelectById('new-gr-group', groups, (g) => g, (g) => g);
        populateSelectById('new-sch-group', groups, (g) => g, (g) => g);
      }
      if (Array.isArray(teachers) && teachers.length) {
        populateSelectById('new-sch-teacher', teachers, (t) => t.id, (t) => t.name);
        populateSelectById('new-mat-teacher', teachers, (t) => t.id, (t) => t.name);
      } else {
        const fallbackTeachers = Array.from(new Set(scheduleData.map((s) => s.teacher).filter(Boolean))).sort()
          .map((name, idx) => ({ id: idx + 1, name }));
        populateSelectById('new-sch-teacher', fallbackTeachers, (t) => t.id, (t) => t.name);
        populateSelectById('new-mat-teacher', fallbackTeachers, (t) => t.id, (t) => t.name);
      }
      if (Array.isArray(classrooms) && classrooms.length) {
        populateSelectById('new-sch-room', classrooms, (c) => c.id, (c) => c.label);
      } else {
        const fallbackRooms = Array.from(new Set(scheduleData.map((s) => s.room).filter(Boolean))).sort()
          .map((label, idx) => ({ id: idx + 1, label }));
        populateSelectById('new-sch-room', fallbackRooms, (c) => c.id, (c) => c.label);
      }
    }

    function renderEctsDistribution(filtered) {
      const total = filtered.length || 0;
      const buckets = { A: 0, B: 0, C: 0, DE: 0, F: 0 };
      filtered.forEach((g) => {
        if (g.ects === 'A') buckets.A += 1;
        else if (g.ects === 'B') buckets.B += 1;
        else if (g.ects === 'C') buckets.C += 1;
        else if (g.ects === 'D' || g.ects === 'E') buckets.DE += 1;
        else buckets.F += 1;
      });
      ['A', 'B', 'C', 'DE', 'F'].forEach((key) => {
        const seg = document.getElementById(`ects-seg-${key}`);
        const lbl = document.getElementById(`ects-cnt-${key}`);
        const pct = total ? (buckets[key] / total) * 100 : 0;
        if (seg) seg.style.width = `${pct.toFixed(1)}%`;
        if (lbl) lbl.textContent = String(buckets[key]);
      });
      const summaryEl = document.getElementById('ects-dist-total');
      if (summaryEl) summaryEl.textContent = `Усього: ${total}`;
    }

    function renderGrades() {
      const q = (grSearch ? grSearch.value : '').trim().toLowerCase();
      const grp = grGroup ? grGroup.value : 'all';
      const disc = grDisc ? grDisc.value : 'all';
      const filtered = grades.filter((g) =>
        (grp === 'all' || g.group === grp) &&
        (disc === 'all' || g.discipline === disc) &&
        (!q || g.student.toLowerCase().includes(q) || g.discipline.toLowerCase().includes(q))
      );

      if (grStatCount) grStatCount.textContent = String(filtered.length);
      if (grStatAvg) {
        grStatAvg.textContent = filtered.length
          ? (filtered.reduce((sum, g) => sum + Number(g.score), 0) / filtered.length).toFixed(1)
          : '—';
      }
      if (grStatA) grStatA.textContent = String(filtered.filter((g) => g.ects === 'A').length);
      if (grStatPass) {
        const passPct = filtered.length
          ? Math.round((filtered.filter((g) => Number(g.score) >= 60).length / filtered.length) * 100)
          : 0;
        grStatPass.textContent = filtered.length ? `${passPct}%` : '—';
      }
      renderEctsDistribution(filtered);

      if (!grBody) return;
      if (!filtered.length) {
        grBody.innerHTML = '<tr><td colspan="7" style="text-align:center;color:var(--muted);padding:1.5rem;">Записів за обраними критеріями не знайдено.</td></tr>';
        return;
      }
      grBody.innerHTML = filtered.map((g) => `
        <tr>
          <td><strong>${escapeHtml(g.student)}</strong>${g.comment ? `<br><small style="color:var(--muted);">${escapeHtml(g.comment)}</small>` : ''}</td>
          <td><span class="chip chip-primary">${escapeHtml(g.group)}</span></td>
          <td>${escapeHtml(g.discipline)}</td>
          <td>${escapeHtml(g.workType)}</td>
          <td><strong>${escapeHtml(g.score)}</strong></td>
          <td><span class="ects-badge ects-${escapeHtml(g.ects)}">${escapeHtml(g.ects)}</span></td>
          <td class="td-actions">
            <button type="button" class="btn-icon-danger" data-delete-grade="${escapeHtml(g.id)}" data-delete-name="${escapeHtml(g.student)}" data-delete-score="${escapeHtml(g.score)}" title="Видалити запис" aria-label="Видалити оцінку ${escapeHtml(g.student)}">${ICONS.trash}</button>
          </td>
        </tr>
      `).join('');

      grBody.querySelectorAll('[data-delete-grade]').forEach((btn) => {
        btn.addEventListener('click', () => {
          pendingDeleteId = Number(btn.getAttribute('data-delete-grade'));
          const infoEl = document.getElementById('delete-grade-info');
          if (infoEl) {
            infoEl.textContent = `${btn.getAttribute('data-delete-name')} — ${btn.getAttribute('data-delete-score')} балів.`;
          }
          openModal('delete-grade-modal');
        });
      });
    }

    if (grSearch) grSearch.addEventListener('input', renderGrades);
    [grGroup, grDisc].forEach((el) => el && el.addEventListener('change', renderGrades));

    // Live ECTS preview in Add Grade modal
    const newScoreInput = document.getElementById('new-gr-score');
    const liveEctsBadge = document.getElementById('live-ects-badge');
    function updateLiveEcts() {
      if (!newScoreInput || !liveEctsBadge) return;
      const v = Number(newScoreInput.value);
      if (newScoreInput.value === '' || Number.isNaN(v) || v < 0 || v > 100) {
        liveEctsBadge.textContent = '—';
        liveEctsBadge.className = 'ects-badge';
        return;
      }
      const ects = scoreToEcts(v);
      liveEctsBadge.textContent = ects;
      liveEctsBadge.className = `ects-badge ects-${ects}`;
    }
    if (newScoreInput) {
      newScoreInput.addEventListener('input', updateLiveEcts);
      updateLiveEcts();
    }

    const openAddGradeBtn = document.getElementById('open-add-grade');
    if (openAddGradeBtn) {
      openAddGradeBtn.addEventListener('click', () => {
        updateLiveEcts();
        openModal('add-grade-modal');
      });
    }

    const addGradeForm = document.getElementById('add-grade-form');
    if (addGradeForm) {
      addGradeForm.addEventListener('submit', async (e) => {
        e.preventDefault();
        const student = document.getElementById('new-gr-student').value.trim();
        const group = document.getElementById('new-gr-group').value;
        const discipline = document.getElementById('new-gr-discipline').value;
        const workType = document.getElementById('new-gr-work').value;
        const scoreVal = Number(document.getElementById('new-gr-score').value);
        const commentInput = document.getElementById('new-gr-comment');
        const comment = commentInput ? commentInput.value.trim() : '';
        const errEl = document.getElementById('new-gr-error');
        const submitBtn = addGradeForm.querySelector('button[type="submit"]');

        if (student.length < 3) {
          errEl.textContent = 'Введіть коректне ПІБ студента (щонайменше 3 символи).';
          errEl.classList.add('visible');
          return;
        }
        if (!Number.isInteger(scoreVal) || scoreVal < 0 || scoreVal > 100) {
          errEl.textContent = 'Оцінка має бути цілим числом від 0 до 100 балів (обмеження CHECK).';
          errEl.classList.add('visible');
          return;
        }
        errEl.classList.remove('visible');

        const ects = scoreToEcts(scoreVal);
        if (submitBtn) submitBtn.disabled = true;

        if (cloudOnline) {
          try {
            const res = await fetch(`${API_BASE}/api/grades`, {
              method: 'POST',
              headers: { 'Content-Type': 'application/json' },
              body: JSON.stringify({ student, group, discipline, workType, score: scoreVal, comment })
            });
            const payload = await res.json().catch(() => ({}));
            if (!res.ok) {
              errEl.textContent = payload.error || 'Не вдалося зберегти оцінку в базі даних.';
              errEl.classList.add('visible');
              return;
            }
            addGradeForm.reset();
            if (newScoreInput) newScoreInput.value = '90';
            updateLiveEcts();
            closeModal(document.getElementById('add-grade-modal'));
            await fetchPortalData(false);
            showToast(`Оцінку ${scoreVal} (${ects}) збережено в хмарній базі даних.`);
          } catch (_) {
            errEl.textContent = 'Помилка зв’язку із сервером. Спробуйте ще раз.';
            errEl.classList.add('visible');
          } finally {
            if (submitBtn) submitBtn.disabled = false;
          }
        } else {
          grades.unshift({
            id: Date.now(),
            student,
            group,
            discipline,
            score: scoreVal,
            ects,
            workType,
            date: new Date().toISOString().slice(0, 10),
            comment
          });
          localStorage.setItem(STORAGE_GRADES, JSON.stringify(grades));
          populateDisciplineFilter();
          renderGrades();
          addGradeForm.reset();
          if (newScoreInput) newScoreInput.value = '90';
          updateLiveEcts();
          closeModal(document.getElementById('add-grade-modal'));
          showToast(`Оцінку ${scoreVal} (${ects}) збережено локально (офлайн-режим).`);
          if (submitBtn) submitBtn.disabled = false;
        }
      });
    }

    const confirmDeleteBtn = document.getElementById('confirm-delete-grade');
    if (confirmDeleteBtn) {
      confirmDeleteBtn.addEventListener('click', async () => {
        if (!pendingDeleteId) return;
        const targetId = pendingDeleteId;
        confirmDeleteBtn.disabled = true;
        if (cloudOnline) {
          try {
            const res = await fetch(`${API_BASE}/api/grades/${targetId}`, { method: 'DELETE' });
            if (!res.ok) {
              showToast('Не вдалося видалити запис із бази даних.');
              return;
            }
            closeModal(document.getElementById('delete-grade-modal'));
            await fetchPortalData(false);
            showToast('Запис видалено з бази даних (подію зафіксовано в audit_log).');
          } catch (_) {
            showToast('Помилка з’єднання під час видалення.');
          } finally {
            confirmDeleteBtn.disabled = false;
            pendingDeleteId = null;
          }
        } else {
          grades = grades.filter((g) => g.id !== targetId);
          localStorage.setItem(STORAGE_GRADES, JSON.stringify(grades));
          populateDisciplineFilter();
          renderGrades();
          closeModal(document.getElementById('delete-grade-modal'));
          showToast('Запис видалено локально.');
          confirmDeleteBtn.disabled = false;
          pendingDeleteId = null;
        }
      });
    }

    // --- 3. Learning Materials ---
    const matGrid = document.getElementById('materials-grid');
    const matSearch = document.getElementById('mat-search');
    const matType = document.getElementById('mat-type');

    function renderMaterials() {
      if (!matGrid) return;
      const q = (matSearch ? matSearch.value : '').trim().toLowerCase();
      const t = matType ? matType.value : 'all';
      const rows = materialsData.filter((m) =>
        (t === 'all' || m.type === t) &&
        (!q || m.title.toLowerCase().includes(q) || m.discipline.toLowerCase().includes(q) || m.teacher.toLowerCase().includes(q))
      );
      if (!rows.length) {
        matGrid.innerHTML = '<div class="content-box" style="grid-column:1/-1;text-align:center;color:var(--muted);">Матеріалів за вашим запитом не знайдено.</div>';
        return;
      }
      matGrid.innerHTML = rows.map((m) => {
        const count = cloudOnline ? m.downloads : m.downloads + (downloadsMap[m.id] || 0);
        return `
          <article class="card">
            <div class="card-body">
              <div class="card-meta">
                <span class="chip chip-primary">${escapeHtml(m.type)}</span>
                <span>${escapeHtml(m.date)}</span>
              </div>
              <h3>${escapeHtml(m.title)}</h3>
              <p>${escapeHtml(m.discipline)} • ${escapeHtml(m.teacher)}</p>
              <div class="card-footer">
                <span style="display:inline-flex;align-items:center;gap:.35rem;font-size:0.84rem;color:var(--muted);">${ICONS.download}<strong id="dl-cnt-${m.id}">${count}</strong> переглядів</span>
                <div style="display:inline-flex;align-items:center;gap:.45rem;">
                  <button type="button" class="btn btn-sm btn-outline" data-preview-mat="${m.id}">Переглянути</button>
                  <button type="button" class="btn-icon-danger" data-delete-mat="${escapeHtml(m.id)}" data-delete-title="${escapeHtml(m.title)}" title="Видалити матеріал" aria-label="Видалити матеріал ${escapeHtml(m.title)}">${ICONS.trash}</button>
                </div>
              </div>
            </div>
          </article>
        `;
      }).join('');

      matGrid.querySelectorAll('[data-preview-mat]').forEach((btn) => {
        btn.addEventListener('click', async () => {
          const id = Number(btn.getAttribute('data-preview-mat'));
          const mat = materialsData.find((x) => x.id === id);
          if (!mat) return;

          document.getElementById('mat-modal-title').textContent = mat.title;
          document.getElementById('mat-modal-meta').textContent = `${mat.type} • ${mat.discipline} • ${mat.teacher}`;
          document.getElementById('mat-modal-body').textContent = mat.summary;
          const linkWrap = document.getElementById('mat-modal-link-wrap');
          const linkEl = document.getElementById('mat-modal-link');
          if (linkWrap && linkEl) {
            if (mat.fileUrl && /^https?:\/\//i.test(mat.fileUrl)) {
              linkEl.href = mat.fileUrl;
              linkWrap.style.display = 'block';
            } else {
              linkWrap.style.display = 'none';
            }
          }
          const noteEl = document.getElementById('mat-modal-note');
          openModal('mat-modal');

          if (cloudOnline) {
            try {
              const res = await fetch(`${API_BASE}/api/materials/${id}/download`, { method: 'POST' });
              if (res.ok) {
                const payload = await res.json();
                mat.downloads = payload.downloads;
                const cntEl = document.getElementById(`dl-cnt-${id}`);
                if (cntEl) cntEl.textContent = String(payload.downloads);
                if (noteEl) noteEl.textContent = 'Лічильник переглядів оновлено в базі даних коледжу.';
              }
            } catch (_) {}
          } else {
            downloadsMap[id] = (downloadsMap[id] || 0) + 1;
            localStorage.setItem(STORAGE_DOWNLOADS, JSON.stringify(downloadsMap));
            const cntEl = document.getElementById(`dl-cnt-${id}`);
            if (cntEl) cntEl.textContent = String(mat.downloads + downloadsMap[id]);
            if (noteEl) noteEl.textContent = 'Лічильник переглядів збережено локально.';
          }
        });
      });
      matGrid.querySelectorAll('[data-delete-mat]').forEach((btn) => {
        btn.addEventListener('click', () => {
          pendingDeleteMaterialId = Number(btn.getAttribute('data-delete-mat'));
          const infoEl = document.getElementById('delete-material-info');
          if (infoEl) infoEl.textContent = btn.getAttribute('data-delete-title') || '';
          openModal('delete-material-modal');
        });
      });
    }
    if (matSearch) matSearch.addEventListener('input', renderMaterials);
    if (matType) matType.addEventListener('change', renderMaterials);

    const openAddMatBtn = document.getElementById('open-add-material');
    if (openAddMatBtn) {
      openAddMatBtn.addEventListener('click', () => {
        const errEl = document.getElementById('new-mat-error');
        if (errEl) errEl.classList.remove('visible');
        openModal('add-material-modal');
      });
    }

    const addMatForm = document.getElementById('add-material-form');
    if (addMatForm) {
      addMatForm.addEventListener('submit', async (e) => {
        e.preventDefault();
        const title = document.getElementById('new-mat-title').value.trim();
        const discipline = document.getElementById('new-mat-discipline').value;
        const type = document.getElementById('new-mat-type').value;
        const teacherSel = document.getElementById('new-mat-teacher');
        const teacherId = teacherSel && teacherSel.value ? Number(teacherSel.value) : null;
        const fileUrl = document.getElementById('new-mat-url').value.trim();
        const summary = document.getElementById('new-mat-summary').value.trim();
        const errEl = document.getElementById('new-mat-error');
        const submitBtn = addMatForm.querySelector('button[type="submit"]');

        if (title.length < 3) {
          errEl.textContent = 'Введіть назву матеріалу (щонайменше 3 символи).';
          errEl.classList.add('visible');
          return;
        }
        if (summary.length < 5) {
          errEl.textContent = 'Короткий опис має містити щонайменше 5 символів.';
          errEl.classList.add('visible');
          return;
        }
        if (fileUrl && !/^(https?:\/\/|\/materials\/)/i.test(fileUrl)) {
          errEl.textContent = 'Посилання має починатися з https://, http:// або /materials/.';
          errEl.classList.add('visible');
          return;
        }
        errEl.classList.remove('visible');
        if (submitBtn) submitBtn.disabled = true;

        if (cloudOnline) {
          try {
            const res = await fetch(`${API_BASE}/api/materials`, {
              method: 'POST',
              headers: { 'Content-Type': 'application/json' },
              body: JSON.stringify({ title, discipline, type, teacherId, fileUrl, summary })
            });
            const payload = await res.json().catch(() => ({}));
            if (!res.ok) {
              errEl.textContent = payload.error || 'Не вдалося зберегти матеріал у базі даних.';
              errEl.classList.add('visible');
              return;
            }
            addMatForm.reset();
            closeModal(document.getElementById('add-material-modal'));
            await fetchPortalData(false);
            showToast(`Матеріал «${title}» додано в бібліотеку.`);
          } catch (_) {
            errEl.textContent = 'Помилка зв’язку із сервером. Спробуйте ще раз.';
            errEl.classList.add('visible');
          } finally {
            if (submitBtn) submitBtn.disabled = false;
          }
        } else {
          const teacherLabel = teacherSel && teacherSel.selectedOptions[0] ? teacherSel.selectedOptions[0].textContent : 'Мельник О. В.';
          materialsData.unshift({
            id: Date.now(),
            title,
            discipline,
            type,
            teacher: teacherLabel,
            date: new Date().toISOString().slice(0, 10),
            downloads: 0,
            summary,
            fileUrl
          });
          localStorage.setItem(STORAGE_MATERIALS, JSON.stringify(materialsData));
          renderMaterials();
          addMatForm.reset();
          closeModal(document.getElementById('add-material-modal'));
          showToast('Матеріал збережено локально (офлайн-режим).');
          if (submitBtn) submitBtn.disabled = false;
        }
      });
    }

    const confirmDeleteMatBtn = document.getElementById('confirm-delete-material');
    if (confirmDeleteMatBtn) {
      confirmDeleteMatBtn.addEventListener('click', async () => {
        if (!pendingDeleteMaterialId) return;
        const targetId = pendingDeleteMaterialId;
        confirmDeleteMatBtn.disabled = true;
        if (cloudOnline) {
          try {
            const res = await fetch(`${API_BASE}/api/materials/${targetId}`, { method: 'DELETE' });
            if (!res.ok) {
              showToast('Не вдалося видалити матеріал із бази даних.');
              return;
            }
            closeModal(document.getElementById('delete-material-modal'));
            await fetchPortalData(false);
            showToast('Матеріал видалено (подію зафіксовано в audit_log).');
          } catch (_) {
            showToast('Помилка з’єднання під час видалення.');
          } finally {
            confirmDeleteMatBtn.disabled = false;
            pendingDeleteMaterialId = null;
          }
        } else {
          materialsData = materialsData.filter((m) => m.id !== targetId);
          localStorage.setItem(STORAGE_MATERIALS, JSON.stringify(materialsData));
          renderMaterials();
          closeModal(document.getElementById('delete-material-modal'));
          showToast('Матеріал видалено локально.');
          confirmDeleteMatBtn.disabled = false;
          pendingDeleteMaterialId = null;
        }
      });
    }

    // --- 4. Live DB Table Counts & Audit Log ---
    function renderDbAndAudit() {
      Object.keys(tableCounts).forEach((tbl) => {
        const el = document.getElementById(`cnt-${tbl}`);
        if (el) el.textContent = String(tableCounts[tbl]);
      });

      const auditBody = document.getElementById('audit-tbody');
      if (!auditBody) return;
      if (!auditLogData.length) {
        auditBody.innerHTML = '<tr><td colspan="5" style="text-align:center;color:var(--muted);padding:1.25rem;">Журнал змін порожній або працює в офлайн-режимі.</td></tr>';
        return;
      }
      auditBody.innerHTML = auditLogData.map((row) => `
        <tr>
          <td><strong>#${escapeHtml(row.id)}</strong></td>
          <td><span class="audit-action audit-${escapeHtml(row.actionType)}">${escapeHtml(row.actionType)}</span></td>
          <td><code>${escapeHtml(row.tableName)}</code> (id: ${escapeHtml(row.recordId)})</td>
          <td class="audit-detail">${escapeHtml(row.newValue !== '—' ? row.newValue : row.oldValue)}</td>
          <td style="white-space:nowrap;font-size:.82rem;color:var(--muted);">${escapeHtml(row.changedAt)}</td>
        </tr>
      `).join('');
    }

    // --- Cloud Sync Loader ---
    async function fetchPortalData(showToastOnDone) {
      if (!isHttpOrigin()) {
        cloudOnline = false;
        setSyncState('offline', 'Локальний режим (офлайн)', new Date().toISOString());
        return;
      }
      setSyncState('syncing', 'Синхронізація з базою даних…');
      try {
        const res = await fetch(`${API_BASE}/api/portal`, { cache: 'no-store' });
        if (!res.ok) throw new Error(`HTTP ${res.status}`);
        const data = await res.json();
        cloudOnline = true;
        if (Array.isArray(data.schedule)) scheduleData = data.schedule;
        if (Array.isArray(data.grades)) grades = data.grades;
        if (Array.isArray(data.materials)) materialsData = data.materials;
        if (Array.isArray(data.teachers)) teachersList = data.teachers;
        if (Array.isArray(data.classrooms)) classroomsList = data.classrooms;
        if (Array.isArray(data.auditLog)) auditLogData = data.auditLog;
        if (data.tableCounts) tableCounts = data.tableCounts;

        populateDisciplineFilter();
        populateStudentsDatalist(data.students);
        populateAddGradeDisciplines(data.disciplines);
        populateReferenceSelects(data.groups, teachersList, classroomsList);
        renderSchedule();
        renderGrades();
        renderMaterials();
        renderDbAndAudit();
        setSyncState('online', 'Синхронізовано з хмарною БД (PostgreSQL)', data.syncedAt);
        if (showToastOnDone) showToast('Дані порталу оновлено з сервера.');
      } catch (_) {
        cloudOnline = false;
        setSyncState('offline', 'Локальний режим (немає з’єднання з API)', new Date().toISOString());
        populateDisciplineFilter();
        populateStudentsDatalist([]);
        renderSchedule();
        renderGrades();
        renderMaterials();
        renderDbAndAudit();
      }
    }

    if (refreshBtn) {
      refreshBtn.addEventListener('click', () => fetchPortalData(true));
    }

    // Initial render + immediate cloud sync + periodic polling
    populateDisciplineFilter();
    populateStudentsDatalist([]);
    populateReferenceSelects([], [], []);
    renderSchedule();
    renderGrades();
    renderMaterials();
    renderDbAndAudit();
    fetchPortalData(false);

    setInterval(() => {
      if (cloudOnline && document.visibilityState === 'visible') {
        fetchPortalData(false);
      }
    }, SYNC_INTERVAL_MS);
  }

  /* ---------- Contact Form Validation + API Save ---------- */
  function initContactForm() {
    const form = document.getElementById('contact-form');
    if (!form) return;

    const rules = {
      'cf-name': (v) => v.trim().length >= 3 || 'Введіть повне ім’я (щонайменше 3 символи).',
      'cf-email': (v) => /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(v.trim()) || 'Введіть коректну електронну адресу.',
      'cf-phone': (v) => /^(\+?38)?\s?\(?0\d{2}\)?[\s-]?\d{3}[\s-]?\d{2}[\s-]?\d{2}$/.test(v.trim()) || 'Формат телефону: +38 (0XX) XXX-XX-XX.',
      'cf-topic': (v) => v !== '' || 'Оберіть тему звернення.',
      'cf-message': (v) => v.trim().length >= 15 || 'Повідомлення має містити щонайменше 15 символів.'
    };

    function validateField(id) {
      const el = document.getElementById(id);
      const err = document.getElementById(`${id}-err`);
      if (!el || !rules[id]) return true;
      const res = rules[id](el.value);
      if (res === true) {
        el.classList.remove('is-invalid');
        el.classList.add('is-valid');
        if (err) { err.textContent = ''; err.classList.remove('visible'); }
        return true;
      }
      el.classList.add('is-invalid');
      el.classList.remove('is-valid');
      if (err) { err.textContent = res; err.classList.add('visible'); }
      return false;
    }

    Object.keys(rules).forEach((id) => {
      const el = document.getElementById(id);
      if (el) el.addEventListener('blur', () => validateField(id));
    });

    form.addEventListener('submit', async (e) => {
      e.preventDefault();
      let ok = true;
      Object.keys(rules).forEach((id) => { if (!validateField(id)) ok = false; });
      const consent = document.getElementById('cf-consent');
      const consentErr = document.getElementById('cf-consent-err');
      if (consent && !consent.checked) {
        ok = false;
        if (consentErr) {
          consentErr.textContent = 'Необхідна згода на обробку персональних даних.';
          consentErr.classList.add('visible');
        }
      } else if (consentErr) {
        consentErr.classList.remove('visible');
      }

      if (!ok) {
        showToast('Перевірте правильність заповнення виділених полів.');
        return;
      }

      const name = document.getElementById('cf-name').value.trim();
      const phone = document.getElementById('cf-phone').value.trim();
      const email = document.getElementById('cf-email').value.trim();
      const topic = document.getElementById('cf-topic').value;
      const message = document.getElementById('cf-message').value.trim();
      const submitBtn = form.querySelector('button[type="submit"]');
      if (submitBtn) submitBtn.disabled = true;

      let ticketId = null;
      let emailStatus = 'skipped'; // 'sent' | 'error' | 'timeout' | 'skipped'
      const WEB3FORMS_KEY = '1b62efc5-0fb1-4af8-8f06-7ce369c1242e';
      if (isHttpOrigin()) {
        try {
          const res = await fetch(`${API_BASE}/api/contact`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json' },
            body: JSON.stringify({ name, phone, email, topic, message })
          });
          if (res.ok) {
            const payload = await res.json();
            ticketId = payload.id;
          }
        } catch (_) {}

        const isRealHost = location.hostname !== '127.0.0.1' && location.hostname !== 'localhost';
        if (isRealHost) {
          const ctrl = new AbortController();
          const timer = setTimeout(() => ctrl.abort(), 8000);
          try {
            const fd = new FormData();
            fd.append('access_key', WEB3FORMS_KEY);
            fd.append('subject', `Нове звернення з порталу «Мій коледж»: ${topic}`);
            fd.append('from_name', 'Портал «Мій коледж» (Київський ФКЦТЕ)');
            fd.append('replyto', email);
            fd.append('name', name);
            fd.append('phone', phone);
            fd.append('email', email);
            fd.append('topic', topic);
            fd.append('message', message);
            fd.append('ticket_id', ticketId ? `№${ticketId}` : '—');
            fd.append('botcheck', '');

            const mailRes = await fetch('https://api.web3forms.com/submit', {
              method: 'POST',
              headers: { Accept: 'application/json' },
              signal: ctrl.signal,
              body: fd
            });
            const mailData = await mailRes.json().catch(() => ({}));
            if (mailRes.ok && mailData.success === true) {
              emailStatus = 'sent';
            } else {
              emailStatus = 'error';
            }
          } catch (_) {
            emailStatus = 'timeout';
          } finally {
            clearTimeout(timer);
          }
        }
      }

      const summaryEl = document.getElementById('contact-modal-summary');
      if (summaryEl) {
        if (ticketId && emailStatus === 'sent') {
          summaryEl.textContent = `Дякуємо, ${name}! Звернення №${ticketId} збережено в базі даних і надіслано на пошту ${CONTACT_EMAIL}.`;
        } else if (ticketId) {
          summaryEl.textContent = `Дякуємо, ${name}! Звернення №${ticketId} збережено в базі даних коледжу та передано на розгляд відповідного підрозділу.`;
        } else if (emailStatus === 'sent') {
          summaryEl.textContent = `Дякуємо, ${name}! Ваше звернення надіслано на пошту ${CONTACT_EMAIL}.`;
        } else {
          summaryEl.textContent = `Дякуємо, ${name}! Ваше звернення успішно прийнято.`;
        }
      }
      openModal('contact-success-modal');
      form.reset();
      Object.keys(rules).forEach((id) => {
        const el = document.getElementById(id);
        if (el) el.classList.remove('is-valid', 'is-invalid');
      });
      if (submitBtn) submitBtn.disabled = false;
    });
  }

  /* ---------- Bootstrap ---------- */
  document.addEventListener('DOMContentLoaded', () => {
    initTheme();
    initMobileMenu();
    initScrollTop();
    initModals();
    initSlider();
    initAccordion();
    initHomeKpi();
    initPortal();
    initContactForm();
  });
})();
