// ---------- MeetingMate demos ----------
(function () {
  const sleep = ms => new Promise(r => setTimeout(r, ms));
  const esc = s => s.replace(/[&<>]/g, m => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;' }[m]));

  // hero: the menu-bar text changes as the day goes on
  const strip = document.getElementById('typed'), list = document.getElementById('results');
  const MEET = [
    { t: 'Standup', time: '10:00 – 10:15', svc: 'Zoom', c: '#3b82f6' },
    { t: 'Design review', time: '10:30 – 11:30', svc: 'Teams', c: '#a855f7' },
    { t: '1:1 with Sam', time: '14:00 – 14:30', svc: 'Meet', c: '#22d3a6' }
  ];
  const states = [{ s: 'Standup in 4m', on: 0 }, { s: 'Standup starting now', on: 0 }, { s: 'Design review · 20m left', on: 1 }, { s: '1:1 with Sam in 3m', on: 2 }, { s: 'Offsite at 3:30 PM', on: -1 }];
  function draw(on) {
    list.innerHTML = MEET.map((m, i) => `<li class="${i === on ? 'sel' : ''}" style="animation-delay:${i * 80}ms"><span class="bar" style="background:${m.c}"></span><div class="t">${esc(m.t)}<small>${m.time} · ${m.svc}</small></div>${i === on ? '<span class="act">Join</span>' : ''}</li>`).join('');
  }
  (async function run() {
    for (let i = 0; ; i = (i + 1) % states.length) {
      strip.textContent = states[i].s; draw(states[i].on);
      await sleep(2600);
    }
  })();

  // link detector (same idea as the app: known services, Outlook SafeLinks unwrapped)
  const PATTERNS = [
    ['Zoom', /^https?:\/\/[\w.-]*zoom\.us\/(j|my|wc\/join)\/[^\s"<>)]+/i],
    ['Microsoft Teams', /^https?:\/\/teams\.(microsoft|live)\.com\/(l\/meetup-join|meet)\/[^\s"<>)]+/i],
    ['Google Meet', /^https?:\/\/meet\.google\.com\/[a-z]{3}-[a-z]{4}-[a-z]{3}[^\s"<>)]*/i],
    ['Webex', /^https?:\/\/[\w.-]*webex\.com\/[^\s"<>)]+/i],
    ['GoTo', /^https?:\/\/(global\.)?(gotomeeting|goto)\.com\/(join|meeting)\/[^\s"<>)]+/i],
    ['Whereby', /^https?:\/\/whereby\.com\/[\w-]+/i],
    ['BlueJeans', /^https?:\/\/[\w.-]*bluejeans\.com\/\d+[^\s"<>)]*/i],
    ['Amazon Chime', /^https?:\/\/chime\.aws\/\d+/i],
    ['Jitsi', /^https?:\/\/meet\.jit\.si\/[\w-]+/i]
  ];
  function unwrap(u) {
    try { const x = new URL(u); if (/safelinks\.protection\.outlook\.com$/i.test(x.hostname) && x.searchParams.get('url')) return x.searchParams.get('url'); } catch (e) {}
    return u;
  }
  function detect(text) {
    const urls = (text.match(/https?:\/\/[^\s"<>]+/gi) || []).map(u => unwrap(u.replace(/[.,;]+$/, '')));
    for (const u of urls) for (const [name, re] of PATTERNS) if (re.test(u)) return { name, url: u.replace(/[.,;)]+$/, '') };
    return null;
  }
  const SAMPLES = {
    zoom: 'Weekly sync\nWhen: Thursday 10:00\n\nJoin Zoom Meeting\nhttps://acme.zoom.us/j/84129930011?pwd=Xk3vQmJ2\nMeeting ID: 841 2993 0011',
    teams: 'Design review\n\nJoin the meeting now:\nhttps://eur01.safelinks.protection.outlook.com/?url=https%3A%2F%2Fteams.microsoft.com%2Fl%2Fmeetup-join%2F19%253ameeting_Y2Qz%2540thread.v2%2F0%3Fcontext%3D%257b%257d&data=05%7C01%7C&sdata=abc&reserved=0',
    meet: 'Lunch & learn\nVideo call: https://meet.google.com/abc-defg-hij\nOr dial: +1 555 0100',
    none: 'Coffee with Priya\nWhere: Blue Bottle on 5th\nBring the roadmap doc.'
  };
  const inv = document.getElementById('inv'), det = document.getElementById('det'), svc = document.getElementById('svc'), joinBtn = document.getElementById('joinBtn'), toast = document.getElementById('toast');
  function show() {
    const r = detect(inv.value); toast.textContent = '';
    if (r) { svc.hidden = false; svc.textContent = r.name; det.textContent = r.url; joinBtn.disabled = false; }
    else { svc.hidden = true; det.textContent = inv.value.trim() ? 'No call link found, so there is nothing to join.' : 'Paste an invite to see what MeetingMate finds.'; joinBtn.disabled = true; }
  }
  inv.value = SAMPLES.zoom; inv.addEventListener('input', show); show();
  document.querySelectorAll('[data-s]').forEach(b => b.onclick = () => { inv.value = SAMPLES[b.dataset.s]; show(); });
  joinBtn.onclick = () => { toast.textContent = 'In the app this opens the call in your default app. (Demo only.)'; };

  // menu-bar text rules
  const mins = document.getElementById('mins'), mv = document.getElementById('mv'), mbar = document.getElementById('mbar');
  function label() {
    const m = +mins.value; mv.textContent = m;
    const t = 'Standup';
    if (m <= 0) mbar.textContent = `${t} starting now`;
    else if (m < 60) mbar.textContent = `${t} in ${m}m`;
    else if (m < 240) mbar.textContent = `${t} in ${Math.floor(m / 60)}h${m % 60 ? ' ' + (m % 60) + 'm' : ''}`;
    else { const d = new Date(Date.now() + m * 60000); mbar.textContent = `${t} at ${d.toLocaleTimeString([], { hour: 'numeric', minute: '2-digit' })}`; }
  }
  mins.addEventListener('input', label); label();
})();
