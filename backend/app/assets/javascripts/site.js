// VUF School — интерактив главной: шапка, меню, подбор преподавателя, вкладки предметов, форма записи.
// Данные приходят с сервера в <script type="application/json" id="site-data">. Весь текст вставляется
// через textContent — никакого innerHTML с данными.
(function () {
  'use strict';

  function $(id) { return document.getElementById(id); }

  var dataEl = $('site-data');
  var DATA = { subjects: {}, teachers: {}, metrika: null };
  try { if (dataEl) DATA = JSON.parse(dataEl.textContent); } catch (e) { /* страница без данных */ }

  var state = { grade: null, subj: null };
  var err = $('f-err');

  // --- Яндекс Метрика: только если в админке указан номер счётчика ---------------------------
  var metrikaId = DATA.metrika ? Number(DATA.metrika) : null;
  if (metrikaId) {
    window.ym = window.ym || function () { (window.ym.a = window.ym.a || []).push(arguments); };
    window.ym.l = Date.now();
    var tag = document.createElement('script');
    tag.async = true;
    tag.src = 'https://mc.yandex.ru/metrika/tag.js';
    document.head.appendChild(tag);
    window.ym(metrikaId, 'init', { clickmap: true, trackLinks: true, accurateTrackBounce: true });
  }
  function reachGoal(name) {
    if (metrikaId && window.ym) window.ym(metrikaId, 'reachGoal', name);
  }
  document.addEventListener('click', function (e) {
    var el = e.target.closest && e.target.closest('[data-goal]');
    if (el) reachGoal(el.getAttribute('data-goal'));
  });

  // --- UTM-метки: запоминаем на время визита, чтобы они дошли до заявки ------------------------
  var UTM_KEYS = ['utm_source', 'utm_medium', 'utm_campaign', 'utm_content', 'utm_term'];
  (function saveUtm() {
    var params = new URLSearchParams(window.location.search);
    var utm = {};
    UTM_KEYS.forEach(function (k) { var v = params.get(k); if (v) utm[k] = v.slice(0, 120); });
    try { if (Object.keys(utm).length) sessionStorage.setItem('vuf-utm', JSON.stringify(utm)); } catch (e) { /* приватный режим */ }
  })();
  function storedUtm() {
    try { return JSON.parse(sessionStorage.getItem('vuf-utm') || '{}') || {}; } catch (e) { return {}; }
  }

  // --- шапка и мобильная панель ---------------------------------------------------------------
  var hdr = $('hdr'), mbar = $('mbar'), hero = $('hero');
  function onScroll() {
    var y = window.scrollY || 0;
    if (hdr) hdr.classList.toggle('is-scrolled', y > 8);
    if (mbar && hero) mbar.classList.toggle('is-on', y > hero.offsetHeight - 120);
  }
  window.addEventListener('scroll', onScroll, { passive: true });
  onScroll();

  var burger = $('burger'), nav = $('nav');
  if (burger && nav) {
    burger.addEventListener('click', function () {
      var open = nav.classList.toggle('is-open');
      burger.setAttribute('aria-expanded', open ? 'true' : 'false');
    });
    nav.addEventListener('click', function (e) {
      if (e.target.tagName === 'A') { nav.classList.remove('is-open'); burger.setAttribute('aria-expanded', 'false'); }
    });
  }

  // --- чипы класса и предмета: подбор в первом экране и форма делят состояние ----------------
  function renderWho() {
    var who = $('pk-who');
    var subj = state.subj && DATA.subjects[state.subj];
    if (!who || !subj) return;
    var ids = (subj.teachers || []).filter(function (id) { return DATA.teachers[id]; });
    who.textContent = '';
    if (!ids.length) { who.textContent = subj.name + ': подберём преподавателя под задачу'; return; }

    var avs = document.createElement('span');
    avs.className = 'who__avs';
    ids.forEach(function (id) {
      var t = DATA.teachers[id], av = document.createElement('span');
      if (t.photo) {
        var img = document.createElement('img');
        img.src = t.photo; img.alt = ''; img.width = 32; img.height = 32;
        av.appendChild(img);
      } else {
        av.textContent = t.initials;
      }
      avs.appendChild(av);
    });
    var text = document.createElement('span'), names = document.createElement('b');
    text.appendChild(document.createTextNode(subj.name + ': '));
    names.textContent = ids.map(function (id) { return DATA.teachers[id].short; }).join(', ');
    text.appendChild(names);
    who.appendChild(avs);
    who.appendChild(text);
  }

  function syncChips() {
    document.querySelectorAll('[data-group]').forEach(function (group) {
      var key = group.getAttribute('data-group');
      group.querySelectorAll('.chip').forEach(function (chip) {
        chip.setAttribute('aria-pressed', chip.getAttribute('data-v') === state[key] ? 'true' : 'false');
      });
    });
    renderWho();
  }

  document.querySelectorAll('[data-group]').forEach(function (group) {
    group.addEventListener('click', function (e) {
      var chip = e.target.closest('.chip');
      if (!chip) return;
      var key = group.getAttribute('data-group'), value = chip.getAttribute('data-v');
      state[key] = state[key] === value ? null : value;
      syncChips();
      if (key === 'subj' && state.subj) selectTab(state.subj);
      if (err) err.textContent = '';
    });
  });

  // «С чем приходят» → цель в форме; «Записаться на физику» → предмет в форме
  document.querySelectorAll('[data-goal-pick]').forEach(function (button) {
    button.addEventListener('click', function () {
      var radio = $('g-' + button.getAttribute('data-goal-pick'));
      if (radio) radio.checked = true;
      var target = $('signup');
      if (target) target.scrollIntoView({ behavior: 'smooth' });
    });
  });
  document.querySelectorAll('[data-subject-pick]').forEach(function (link) {
    link.addEventListener('click', function () { state.subj = link.getAttribute('data-subject-pick'); syncChips(); });
  });

  // --- вкладки предметов (панели отрисованы на сервере) ----------------------------------------
  var tablist = $('stabs');
  function selectTab(key, focus) {
    if (!tablist) return;
    tablist.querySelectorAll('.stab').forEach(function (tab) {
      var on = tab.getAttribute('data-subject') === key;
      tab.setAttribute('aria-selected', on ? 'true' : 'false');
      tab.tabIndex = on ? 0 : -1;
      if (on && focus) tab.focus();
    });
    document.querySelectorAll('.spanel').forEach(function (panel) { panel.hidden = panel.id !== 'panel-' + key; });
  }
  if (tablist) {
    tablist.addEventListener('click', function (e) {
      var tab = e.target.closest('.stab');
      if (!tab) return;
      state.subj = tab.getAttribute('data-subject');
      selectTab(state.subj);
      syncChips();
    });
    tablist.addEventListener('keydown', function (e) {
      var step = { ArrowDown: 1, ArrowRight: 1, ArrowUp: -1, ArrowLeft: -1 }[e.key];
      if (!step) return;
      var tabs = Array.prototype.slice.call(tablist.querySelectorAll('.stab'));
      var index = tabs.indexOf(document.activeElement);
      if (index < 0) return;
      var next = tabs[(index + step + tabs.length) % tabs.length];
      e.preventDefault();
      state.subj = next.getAttribute('data-subject');
      selectTab(state.subj, true);
      syncChips();
    });
  }

  // --- форма записи в 3 шага ------------------------------------------------------------------
  var form = $('form');
  if (!form) return;
  var step = 1, back = $('f-back'), next = $('f-next'), nameInput = $('f-name'), phoneInput = $('f-phone'), consent = $('f-ok');

  function show(n) {
    step = n;
    form.querySelectorAll('.fstep').forEach(function (s) { s.hidden = Number(s.getAttribute('data-step')) !== n; });
    form.querySelectorAll('.form__prog span').forEach(function (p, i) { p.classList.toggle('on', i < n); });
    back.hidden = n === 1;
    next.textContent = n === 3 ? 'Отправить заявку' : 'Дальше';
    err.textContent = '';
  }
  back.addEventListener('click', function () { show(step - 1); });

  function checkedValue(name) {
    var input = form.querySelector('input[name="' + name + '"]:checked');
    return input ? input.value : null;
  }

  function markInvalid(input, invalid) {
    if (invalid) input.setAttribute('aria-invalid', 'true'); else input.removeAttribute('aria-invalid');
  }

  form.addEventListener('submit', function (e) {
    e.preventDefault();
    if (step === 1 && (!state.grade || !state.subj)) {
      err.textContent = 'Выберите класс и предмет — так мы сразу подберём преподавателя.';
      return;
    }
    if (step < 3) { show(step + 1); return; }

    var noName = !nameInput.value.trim(), badPhone = phoneInput.value.replace(/\D/g, '').length < 11;
    markInvalid(nameInput, noName);
    markInvalid(phoneInput, badPhone);
    if (noName || badPhone) { err.textContent = 'Укажите имя и телефон полностью — по нему мы свяжемся.'; return; }
    if (!consent.checked) { err.textContent = 'Нужно согласие на обработку персональных данных.'; return; }
    send();
  });

  var FIELD_ERRORS = {
    phone: 'Проверьте телефон: нужен номер из 11 цифр, например +7 (999) 123-45-67.',
    name: 'Укажите имя.',
    consent_at: 'Нужно согласие на обработку персональных данных.',
    grade: 'Выберите класс.',
    subject: 'Выберите предмет.'
  };

  function send() {
    var csrf = document.querySelector('meta[name="csrf-token"]');
    var website = $('f-website');
    form.classList.add('is-sending');
    next.disabled = true;
    err.textContent = '';

    fetch('/api/leads', {
      method: 'POST',
      credentials: 'same-origin',
      headers: { 'Content-Type': 'application/json', 'Accept': 'application/json', 'X-CSRF-Token': csrf ? csrf.content : '' },
      body: JSON.stringify({
        lead: {
          grade: state.grade, subject: state.subj, goal: checkedValue('goal'), lesson_format: checkedValue('lesson_format'),
          name: nameInput.value.trim(), phone: phoneInput.value, contact_method: checkedValue('contact_method') || 'call',
          consent: consent.checked
        },
        form_token: form.getAttribute('data-form-token'),
        website: website ? website.value : '',
        utm: storedUtm(),
        referrer: document.referrer.slice(0, 500)
      })
    })
      .then(function (response) {
        return response.json().catch(function () { return {}; }).then(function (body) {
          return { ok: response.ok, status: response.status, body: body };
        });
      })
      .then(function (res) {
        if (res.ok) { done(); reachGoal('lead'); return; }
        if (res.status === 429) { err.textContent = res.body.error || 'Слишком много попыток. Попробуйте через несколько минут.'; return; }
        if (res.body.code === 'form_token' || res.body.code === 'csrf') {
          err.textContent = 'Страница устарела — обновите её и отправьте заявку ещё раз.';
          return;
        }
        var errors = res.body.errors || {};
        var fields = Object.keys(errors);
        if (errors.grade || errors.subject) show(1);
        if (errors.phone) markInvalid(phoneInput, true);
        if (errors.name) markInvalid(nameInput, true);
        err.textContent = fields.map(function (f) { return FIELD_ERRORS[f]; }).filter(Boolean)[0] ||
          res.body.error || 'Не получилось отправить заявку. Попробуйте ещё раз или позвоните нам.';
      })
      .catch(function () { err.textContent = 'Нет связи с сервером. Проверьте интернет или позвоните нам.'; })
      .then(function () { form.classList.remove('is-sending'); next.disabled = false; });
  }

  function done() {
    var first = nameInput.value.trim().split(/\s+/)[0];
    var viaMessenger = checkedValue('contact_method') === 'messenger';
    $('f-done-text').textContent = 'Спасибо' + (first ? ', ' + first : '') + '! ' +
      (viaMessenger ? 'Скоро напишем вам в мессенджер на номер ' : 'Скоро позвоним по номеру ') + phoneInput.value + '.';
    form.classList.add('is-done');
    $('f-done').focus();
  }

  // маска телефона: +7 (999) 123-45-67
  phoneInput.addEventListener('input', function () {
    var v = phoneInput.value.replace(/\D/g, '');
    if (!v) { phoneInput.value = ''; return; }
    if (v[0] === '8') v = '7' + v.slice(1);
    if (v[0] !== '7') v = '7' + v;
    v = v.slice(0, 11);
    var out = '+7';
    if (v.length > 1) out += ' (' + v.slice(1, 4);
    if (v.length >= 4) out += ') ' + v.slice(4, 7);
    if (v.length >= 7) out += '-' + v.slice(7, 9);
    if (v.length >= 9) out += '-' + v.slice(9, 11);
    phoneInput.value = out;
    markInvalid(phoneInput, false);
  });
  nameInput.addEventListener('input', function () { markInvalid(nameInput, false); });
})();
