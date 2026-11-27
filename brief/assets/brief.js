/* Morning Brief: renders everything from data/data.json. No framework. */
(function () {
  'use strict';
  var $ = function (id) { return document.getElementById(id); };
  var S = window.Sprites;
  var reduce = window.matchMedia('(prefers-reduced-motion: reduce)');

  function esc(s) {
    return String(s == null ? '' : s).replace(/[&<>"']/g, function (c) {
      return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c];
    });
  }
  function safeUrl(u) { return /^(https?:)?\/\//i.test(u || '') ? u : ''; }
  function link(text, url, cls) {
    var u = safeUrl(url);
    return u ? '<a href="' + esc(u) + '"' + (cls ? ' class="' + cls + '"' : '') + ' target="_blank" rel="noopener">' + esc(text) + '</a>'
      : '<span' + (cls ? ' class="' + cls + '"' : '') + '>' + esc(text) + '</span>';
  }
  var CHIP = { live: 'LIVE', waiting: 'WAITING', blocked: 'BLOCKED', needs: 'NEEDS YOU' };
  function chip(status, label) {
    var st = CHIP[status] ? status : 'waiting';
    return '<span class="chip ' + st + '">' + esc((label || CHIP[st]).toUpperCase()) + '</span>';
  }
  function sample(item) { return item && item.sample ? '<span class="chip sample">SAMPLE</span>' : ''; }
  function list(a) { return Array.isArray(a) ? a : []; }

  /* ---------- HUD ---------- */
  function hud(d) {
    var day = d.date ? new Date(d.date + 'T12:00:00') : new Date();
    var wd = day.toLocaleDateString('en-US', { weekday: 'short' }).toUpperCase();
    var mo = day.toLocaleDateString('en-US', { month: 'short' }).toUpperCase();
    $('hud-date').textContent = wd + ' ' + day.getDate() + ' ' + mo + ' ' + day.getFullYear();
    var t = d.today || {};
    $('hud-sub').textContent = 'Good morning, Leonardo. ' + list(t.focus).length + ' quests, ' + list(t.needsYou).length +
      ' things need you, ' + list(t.watches).length + ' production watches running.';
    var upd = new Date(d.updatedAt);
    var ok = !isNaN(upd) && (Date.now() - upd.getTime()) < 24 * 3600 * 1000;
    var hhmm = isNaN(upd) ? '--:--' : upd.toLocaleTimeString('en-GB', { hour: '2-digit', minute: '2-digit' });
    var st = $('status');
    st.classList.toggle('stale', !ok);
    st.querySelector('span').textContent = (ok ? 'UPDATED ' : 'STALE ') + hhmm;
    st.title = ok ? 'Data updated less than 24 h ago' : 'Data is older than 24 h';
    $('foot-time').textContent = hhmm;
    var inflight = list(t.inFlight).reduce(function (n, e) { return n + list(e.items).length; }, 0);
    var stats = [[list(t.focus).length, 'QUESTS'], [list(t.needsYou).length, 'NEEDS YOU'], [inflight, 'IN FLIGHT']];
    $('hud-stats').innerHTML = stats.map(function (s) { return '<div class="stat"><b>' + s[0] + '</b><span>' + s[1] + '</span></div>'; }).join('');
  }

  /* ---------- Daily brief ---------- */
  function today(t) {
    $('focus').innerHTML = list(t.focus).slice(0, 3).map(function (q, i) {
      var u = safeUrl(q.link);
      return '<article class="quest"><span class="quest-tag">QUEST ' + (i + 1) + (q.tag ? ' / ' + esc(q.tag) : '') + '</span>' +
        '<span class="quest-num" aria-hidden="true">' + (i + 1) + '</span>' +
        '<h4>' + esc(q.what) + sample(q) + '</h4><p>' + esc(q.why) + '</p>' +
        (u ? '<a class="btn px" href="' + esc(u) + '" target="_blank" rel="noopener">START &gt;</a>' : '') + '</article>';
    }).join('') || '<p>No quests today.</p>';

    var KIND = { review: ['eye', 'REVIEW'], decision: ['flag', 'DECIDE'], question: ['ask', 'ANSWER'], merge: ['star', 'MERGE GO'] };
    $('needs').innerHTML = list(t.needsYou).map(function (n) {
      var k = KIND[n.kind] || ['ask', (n.kind || 'ASK')];
      return '<li><span data-sprite="' + k[0] + '"></span><div class="row-main">' + link(n.title, n.link) + sample(n) +
        (n.note ? '<span class="row-note">' + esc(n.note) + '</span>' : '') + '</div>' + chip('needs', k[1]) + '</li>';
    }).join('');

    $('inflight').innerHTML = list(t.inFlight).map(function (e) {
      return '<div class="epic">' + link(e.epic, e.link, 'epic-name') + '<ul class="tix">' + list(e.items).map(function (it) {
        return '<li><span class="key">' + link(it.key, it.link) + '</span><span class="t">' + esc(it.title) + sample(it) + '</span>' +
          chip(it.status, it.label) + '</li>';
      }).join('') + '</ul></div>';
    }).join('');

    var HU = { incident: 'alert', decision: 'flag', update: 'bell', thread: 'ask' };
    $('headsup').innerHTML = list(t.headsUp).map(function (h) {
      return '<li><span data-sprite="' + (HU[h.type] || 'bell') + '"></span><div class="row-main">' + link(h.title, h.link) + sample(h) +
        '</div><span class="when">' + esc(h.when || '') + '</span></li>';
    }).join('');

    $('followups').innerHTML = list(t.followUps).map(function (f) {
      return '<li><div class="row-main">' + link(f.title, f.link) + (f.due ? '<span class="due">' + esc(f.due) + '</span>' : '') + sample(f) + '</div></li>';
    }).join('');

    $('watches').innerHTML = list(t.watches).map(function (w) {
      return '<li><span data-sprite="eye"></span><div class="row-main">' + link(w.title, w.link) + sample(w) +
        (w.when ? '<span class="row-note">' + esc(w.when) + '</span>' : '') + '</div>' + chip(w.status) + '</li>';
    }).join('');
  }

  /* ---------- Growth ---------- */
  function growth(g) {
    var SEG = 10;
    $('pillars').innerHTML = list(g.pillars).map(function (p) {
      var target = p.target || 4, on = Math.min(SEG, Math.round(SEG * p.count / target)), segs = '';
      for (var i = 0; i < SEG; i++) segs += '<i' + (i < on ? ' class="on"' : '') + '></i>';
      return '<div class="pillar"><span class="pn">P' + esc(p.n) + '</span><span class="pname">' + esc(p.name) + sample(p) + '</span>' +
        '<div class="bar' + (p.count < 2 ? ' low' : '') + '" role="img" aria-label="' + esc(p.count) + ' evidence of ' + esc(target) + '">' + segs + '</div>' +
        '<span class="lv">' + esc(p.count) + ' XP</span></div>';
    }).join('');
    $('opps').innerHTML = list(g.opportunities).slice(0, 3).map(function (o) {
      return '<article class="card"><div class="card-head"><span data-sprite="gem"></span><span class="card-kicker">' +
        (o.pillar ? 'PILLAR ' + esc(o.pillar) : 'OPPORTUNITY') + '</span></div><h4>' + esc(o.title) + sample(o) + '</h4>' +
        '<p><span class="lbl">WHY NOW</span>' + esc(o.why) + (safeUrl(o.link) ? ' ' + link('Source', o.link) : '') + '</p>' +
        '<p class="try"><span class="lbl">FIRST STEP, UNDER 30 MIN</span>' + esc(o.step) + '</p></article>';
    }).join('');
  }

  /* ---------- AI ---------- */
  function ai(a) {
    $('news').innerHTML = list(a.news).slice(0, 5).map(function (n) {
      return '<article class="card"><div class="card-head"><span data-sprite="star"></span><span class="card-kicker">NEWS</span></div>' +
        '<h4>' + link(n.headline, n.link) + sample(n) + '</h4><div class="src">' + esc(n.source) + '</div>' +
        '<p>' + esc(n.what) + '</p><p class="try"><span class="lbl">TRY THIS IN YOUR WORKFLOW</span>' + esc(n.try) + '</p></article>';
    }).join('');
    $('auditor').innerHTML = list(a.auditor).map(function (s) {
      return '<li><span data-sprite="robot"></span><div class="row-main"><b>' + esc(s.title) + '</b>' + sample(s) +
        (s.detail ? '<span class="row-note">' + esc(s.detail) + '</span>' : '') + '</div></li>';
    }).join('');
  }

  /* ---------- tiny Markdown renderer (escapes first) ---------- */
  function inline(s) {
    var codes = [];
    s = s.replace(/`([^`]+)`/g, function (_, c) { codes.push(c); return '\u0000' + (codes.length - 1) + '\u0000'; });
    s = esc(s);
    s = s.replace(/\[\[([^\]|]+)(?:\|([^\]]+))?\]\]/g, function (_, a, b) { return '<span class="wl">' + (b || a) + '</span>'; });
    s = s.replace(/\[([^\]]+)\]\((https?:\/\/[^)\s]+)\)/g, '<a href="$2" target="_blank" rel="noopener">$1</a>');
    s = s.replace(/(^|[\s(])(https?:\/\/[^\s<)]+)/g, function (_, p, u) {
      var short = u.replace(/^https?:\/\/(www\.)?/, '');
      if (short.length > 48) short = short.slice(0, 45) + '...';
      return p + '<a href="' + u + '" target="_blank" rel="noopener">' + short + '</a>';
    });
    s = s.replace(/\*\*([^*]+)\*\*/g, '<strong>$1</strong>').replace(/(^|\W)_([^_]+)_(?=\W|$)/g, '$1<em>$2</em>');
    s = s.replace(/\u0000(\d+)\u0000/g, function (_, i) { return '<code>' + esc(codes[+i]) + '</code>'; });
    return s;
  }
  function md(src) {
    var lines = String(src || '').replace(/\r/g, '').split('\n'), out = [], stack = [], para = [];
    function flushPara() { if (para.length) { out.push('<p>' + inline(para.join(' ')) + '</p>'); para = []; } }
    function closeLists(depth) { while (stack.length > depth) out.push('</li></' + stack.pop().t + '>'); }
    for (var i = 0; i < lines.length; i++) {
      var ln = lines[i], m;
      if (/^\s*$/.test(ln)) { flushPara(); continue; }
      if ((m = ln.match(/^(#{1,4})\s+(.*)$/))) { flushPara(); closeLists(0); var h = Math.min(4, m[1].length + 1); out.push('<h' + h + '>' + inline(m[2]) + '</h' + h + '>'); continue; }
      if (/^\s*\|.*\|\s*$/.test(ln)) {
        flushPara(); closeLists(0);
        var rows = [];
        while (i < lines.length && /^\s*\|.*\|\s*$/.test(lines[i])) { rows.push(lines[i]); i++; }
        i--;
        var html = '<table>';
        rows.forEach(function (r, ri) {
          if (/^\s*\|[\s:|-]+\|\s*$/.test(r)) return;
          var cells = r.trim().slice(1, -1).split('|');
          html += '<tr>' + cells.map(function (c) { return (ri === 0 ? '<th>' : '<td>') + inline(c.trim()) + (ri === 0 ? '</th>' : '</td>'); }).join('') + '</tr>';
        });
        out.push(html + '</table>');
        continue;
      }
      if ((m = ln.match(/^(\s*)([-*]|\d+\.)\s+(.*)$/))) {
        flushPara();
        var depth = Math.floor(m[1].replace(/\t/g, '  ').length / 2) + 1, t = /\d/.test(m[2]) ? 'ol' : 'ul';
        var body = m[3].replace(/^\[( |x|X|\/|<|\?|w|\*)\]\s*/, function (_, c) { return '\u0001' + (c.toLowerCase() === 'x' ? 'x' : '') + '\u0001'; });
        if (depth > stack.length + 1) depth = stack.length + 1;
        if (depth > stack.length) { out.push('<' + t + '><li>'); stack.push({ t: t }); }
        else { closeLists(depth); out.push('</li><li>'); }
        out.push(inline(body).replace(/\u0001(x?)\u0001/, function (_, x) { return '<span class="cb' + (x ? ' x' : '') + '"></span>'; }));
        continue;
      }
      if (stack.length && /^\s+\S/.test(ln)) { out.push(' ' + inline(ln.trim())); continue; }
      closeLists(0);
      para.push(ln.trim());
    }
    flushPara(); closeLists(0);
    return out.join('');
  }

  /* ---------- Journal ---------- */
  var days = [], cur = 0, busy = false;
  var phone = window.matchMedia('(max-width: 760px)');
  function fmtDay(iso) {
    var d = new Date(iso + 'T12:00:00');
    return isNaN(d) ? iso : d.toLocaleDateString('en-US', { weekday: 'long', day: 'numeric', month: 'long' });
  }
  function entryHtml(i) {
    var d = days[i];
    return '<p class="edate">' + esc(fmtDay(d.date)) + '</p>' + (d.html ? d.html : md(d.markdown));
  }
  function journal(j) {
    days = list(j.days).slice().sort(function (a, b) { return a.date < b.date ? 1 : -1; });
    if (!days.length) { $('entry').innerHTML = '<p>No journal days yet.</p>'; return; }
    $('daylist').innerHTML = days.map(function (d, i) {
      return '<li><button type="button" data-i="' + i + '"><span class="d">' + esc(d.date.slice(5).replace('-', '/')) + '</span><span class="tt">' + esc(d.title || '') + '</span></button></li>';
    }).join('');
    $('daylist').addEventListener('click', function (e) {
      var b = e.target.closest('button'); if (b) go(+b.getAttribute('data-i'));
    });
    $('prev').addEventListener('click', function () { go(cur + 1); });
    $('next').addEventListener('click', function () { go(cur - 1); });
    document.addEventListener('keydown', function (e) {
      if (!$('journal').contains(document.activeElement) && document.activeElement !== document.body) return;
      var r = $('book').getBoundingClientRect();
      if (r.top > window.innerHeight || r.bottom < 0) return;
      if (e.key === 'ArrowLeft') go(cur + 1); else if (e.key === 'ArrowRight') go(cur - 1);
    });
    show(0);
  }
  function show(i) {
    cur = i;
    $('entry').innerHTML = entryHtml(i);
    $('page-right').scrollTop = 0;
    $('daylist').querySelectorAll('button').forEach(function (b, k) { b.setAttribute('aria-current', k === i ? 'true' : 'false'); });
    var act = $('daylist').querySelector('[aria-current="true"]');
    if (act && phone.matches) { var strip = $('daylist'); strip.scrollLeft = act.parentNode.offsetLeft - strip.clientWidth / 2 + act.offsetWidth / 2; }
    $('prev').disabled = i >= days.length - 1;
    $('next').disabled = i <= 0;
    $('pagenum').textContent = 'PAGE ' + (days.length - i) + ' / ' + days.length;
  }
  function go(i) {
    if (busy || i < 0 || i >= days.length || i === cur) return;
    var forward = i > cur; /* forward = older day = turn page to the left */
    if (reduce.matches) { show(i); return; }
    if (phone.matches) {
      show(i);
      var e = $('entry');
      e.classList.remove('slide-next', 'slide-prev'); void e.offsetWidth;
      e.classList.add(forward ? 'slide-next' : 'slide-prev');
      return;
    }
    busy = true;
    var book = $('book'), right = $('page-right'), br = book.getBoundingClientRect(), rr = right.getBoundingClientRect();
    var leaf = document.createElement('div');
    leaf.className = 'leaf ' + (forward ? 'next' : 'prev');
    leaf.style.left = (rr.left - br.left) + 'px'; leaf.style.top = (rr.top - br.top) + 'px';
    leaf.style.width = rr.width + 'px'; leaf.style.height = rr.height + 'px';
    var oldHtml = $('entry').innerHTML;
    var front = '<div class="face front page right"><article class="entry">' + (forward ? oldHtml : entryHtml(i)) + '</article></div>';
    var back = '<div class="face back page left"></div>';
    leaf.innerHTML = front + back;
    if (forward) { leaf.querySelector('.front').scrollTop = right.scrollTop; show(i); }
    book.appendChild(leaf);
    leaf.addEventListener('animationend', function done(ev) {
      if (ev.target !== leaf) return;
      leaf.removeEventListener('animationend', done);
      if (!forward) show(i);
      leaf.remove(); busy = false;
    });
  }

  /* ---------- boot ---------- */
  fetch('data/data.json', { cache: 'no-store' })
    .then(function (r) { if (!r.ok) throw new Error('HTTP ' + r.status); return r.json(); })
    .then(function (d) {
      hud(d);
      today(d.today || {});
      growth(d.growth || {});
      ai(d.ai || {});
      journal(d.journal || {});
      S.paint();
    })
    .catch(function (e) {
      $('hud-date').textContent = 'NO DATA';
      $('status').classList.add('stale');
      $('status').querySelector('span').textContent = 'NO DATA';
      $('hud-sub').innerHTML = '<span class="err">Could not load data/data.json: ' + esc(e.message) + '</span>';
    });
})();
