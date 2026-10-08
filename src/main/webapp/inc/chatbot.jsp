<%--
  케어쉐어 사용법 안내 챗봇 — 화면 오른쪽 아래 말풍선 버튼과 대화창, 그리고 "여기를 누르세요" 안내

  ★ inc/bottom.jsp 가 이 파일을 불러온다 (한 줄). 챗봇의 화면 코드는 전부 여기에 있다.
  ★ 모양(style)과 동작(script)을 이 파일에 둔다. careshare.css 는 건드리지 않는다.
  ★ 이 파일은 bottom.jsp 안으로 붙어 들어가므로 자바 변수를 새로 만들지 않는다 (이름이 겹치면 컴파일 오류).
  ★ 서버는 careshare.chatbot.ChatbotServlet (/chatbot/ask), 안내 내용은 WEB-INF/chatbot/guide/*.md
--%>
<style>
.cbot-fab{position:fixed;right:28px;bottom:<%= "ADMIN".equals(session.getAttribute("typeKey")) ? "86px" : "28px" %>;z-index:80;
  height:52px;padding:0 20px 0 16px;border:0;border-radius:26px;background:var(--mint-dark);color:#fff;font:inherit;font-size:14px;
  font-weight:700;display:flex;align-items:center;gap:8px;cursor:pointer;box-shadow:0 10px 26px rgba(35,66,61,.28)}
.cbot-fab:hover{background:var(--mint)}
.cbot-fab svg{flex-shrink:0}
.cbot-win{position:fixed;right:28px;bottom:<%= "ADMIN".equals(session.getAttribute("typeKey")) ? "148px" : "90px" %>;z-index:80;
  width:380px;max-width:calc(100vw - 24px);height:520px;max-height:calc(100vh - 150px);background:#fff;border:1px solid var(--line);
  border-radius:var(--r-lg);box-shadow:0 18px 50px rgba(35,66,61,.24);display:none;flex-direction:column;overflow:hidden}
.cbot-win.open{display:flex}
.cbot-head{padding:14px 18px;background:var(--mint-dark);color:#fff;display:flex;align-items:center;justify-content:space-between}
.cbot-head b{font-size:15px}
.cbot-head small{display:block;font-size:11px;opacity:.85;margin-top:2px}
.cbot-x{background:none;border:0;color:#fff;font-size:22px;line-height:1;cursor:pointer;padding:2px 6px}
.cbot-list{flex:1;overflow-y:auto;padding:16px;background:var(--bg);display:flex;flex-direction:column;gap:10px}
.cbot-msg{max-width:86%;padding:10px 13px;border-radius:14px;font-size:13.5px;line-height:1.6;white-space:pre-wrap;word-break:break-word}
.cbot-msg.bot{align-self:flex-start;background:#fff;border:1px solid var(--line);color:var(--text)}
.cbot-msg.me{align-self:flex-end;background:var(--mint);color:#fff}
.cbot-msg.wait{color:var(--sub)}
.cbot-go{align-self:flex-start;margin-top:-2px;padding:8px 14px;border:1px solid var(--mint);border-radius:var(--r-sm);background:var(--mint-soft);
  color:var(--mint-dark);font:inherit;font-size:12.5px;font-weight:700;cursor:pointer}
.cbot-go:hover{background:var(--mint);color:#fff}
.cbot-chips{display:flex;flex-wrap:wrap;gap:6px}
.cbot-chip{padding:6px 11px;border:1px solid var(--line);border-radius:var(--r-pill);background:#fff;color:var(--mint-dark);font:inherit;font-size:12px;cursor:pointer}
.cbot-chip:hover{background:var(--mint-soft)}
.cbot-form{display:flex;gap:8px;padding:12px;border-top:1px solid var(--line);background:#fff}
.cbot-form input{flex:1;min-width:0;height:40px;padding:0 13px;border:1px solid var(--line);border-radius:var(--r-sm);font:inherit;font-size:13.5px;outline:none}
.cbot-form input:focus{border-color:var(--mint)}
.cbot-form button{height:40px;padding:0 16px;border:0;border-radius:var(--r-sm);background:var(--mint-dark);color:#fff;font:inherit;font-size:13.5px;font-weight:700;cursor:pointer}
.cbot-form button:disabled{background:#b9c7c4;cursor:default}

/* 화면 안내 — 누를 곳을 테두리로 감싸고 말풍선을 붙인다 */
.cbot-ring{position:fixed;z-index:75;pointer-events:none;border:3px solid var(--mint);border-radius:10px;
  box-shadow:0 0 0 6px rgba(72,185,167,.28);animation:cbotPulse 1.4s ease-in-out infinite}
@keyframes cbotPulse{50%{box-shadow:0 0 0 12px rgba(72,185,167,.12)}}
.cbot-tip{position:fixed;z-index:76;width:300px;max-width:calc(100vw - 24px);padding:14px 16px;background:#243331;color:#fff;
  border-radius:14px;box-shadow:0 14px 36px rgba(0,0,0,.3);font-size:13px;line-height:1.6}
.cbot-tip .n{font-size:11px;color:#9fdacf;font-weight:700;margin-bottom:4px}
.cbot-tip .miss{color:#f5c95d;font-size:12px;margin-top:6px}
.cbot-tip .btns{display:flex;gap:6px;justify-content:flex-end;margin-top:12px}
.cbot-tip button{padding:6px 12px;border:1px solid #4a6560;border-radius:9px;background:transparent;color:#fff;font:inherit;font-size:12px;cursor:pointer}
.cbot-tip button.pri{background:var(--mint);border-color:var(--mint);font-weight:700}
.cbot-ring,.cbot-tip{transition:opacity .3s}
.cbot-ring.cbot-clip{box-shadow:none;animation:none;border-top-width:0;border-top-left-radius:0;border-top-right-radius:0}
.cbot-hide{opacity:0}
.cbot-tip .hint{color:#9fdacf;font-size:12px;margin-top:8px}
</style>

<button type="button" class="cbot-fab" id="cbotFab" aria-label="사용법 도우미 열기">
  <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
    <path d="M21 12a8 8 0 0 1-11.6 7.1L4 20l1.1-4.6A8 8 0 1 1 21 12z"/>
  </svg>
  <span>사용법 도우미</span>
</button>

<div class="cbot-win" id="cbotWin" role="dialog" aria-label="케어쉐어 사용법 도우미">
  <div class="cbot-head">
    <div><b>케어쉐어 도우미</b><small>이용 방법을 물어보세요. 누를 곳을 화면에서 알려 드려요.</small></div>
    <button type="button" class="cbot-x" id="cbotClose" aria-label="닫기">×</button>
  </div>
  <div class="cbot-list" id="cbotList"></div>
  <form class="cbot-form" id="cbotForm" autocomplete="off">
    <input type="text" id="cbotInput" maxlength="200" placeholder="예) 돌봄 요청서는 어떻게 써요?">
    <button type="submit" id="cbotSend">보내기</button>
  </form>
</div>

<script>
(function () {
  var ASK = '<%= request.getContextPath() %>/chatbot/ask';
  var KEY_LOG = 'cbotLog', KEY_TOUR = 'cbotTour', KEY_OPEN = 'cbotOpen', KEY_USER = 'cbotUser';
  /* 지금 로그인한 회원의 아이디 (로그인 전에는 빈 글자). 대화 기록이 누구 것인지 가려내는 데 쓴다 */
  var ME = '<%= session.getAttribute("idKey") == null ? "" : String.valueOf(session.getAttribute("idKey")).replaceAll("[^A-Za-z0-9_.@-]", "") %>';
  var fab = document.getElementById('cbotFab'), win = document.getElementById('cbotWin');
  var list = document.getElementById('cbotList'), form = document.getElementById('cbotForm');
  var input = document.getElementById('cbotInput'), sendBtn = document.getElementById('cbotSend');
  var log = [];          // {who:'me'|'bot', text, steps?}  — 화면을 옮겨 다녀도 대화가 남도록 sessionStorage 에 둔다
  var busy = false;

  function load(k)   { try { return JSON.parse(sessionStorage.getItem(k)); } catch (e) { return null; } }
  function save(k, v){ try { sessionStorage.setItem(k, JSON.stringify(v)); } catch (e) {} }
  function drop(k)   { try { sessionStorage.removeItem(k); } catch (e) {} }

  /* ── 대화창 ─────────────────────────────── */
  function addMsg(who, text, cls) {
    var d = document.createElement('div');
    d.className = 'cbot-msg ' + who + (cls ? ' ' + cls : '');
    d.textContent = text;
    list.appendChild(d);
    list.scrollTop = list.scrollHeight;
    return d;
  }
  function addGo(steps) {
    var b = document.createElement('button');
    b.type = 'button'; b.className = 'cbot-go';
    b.textContent = '위치 보기';
    b.onclick = function () { startTour(steps); };      // 대화창은 닫지 않는다 — 안내를 보면서 계속 물어볼 수 있게
    list.appendChild(b);
    list.scrollTop = list.scrollHeight;
  }
  function addChips() {
    var wrap = document.createElement('div');
    wrap.className = 'cbot-chips';
    ['돌봄 요청서는 어떻게 써요?', '추천 돌보미는 어디서 봐요?', '대화방은 어디서 열어요?', '후기는 어떻게 남겨요?'].forEach(function (t) {
      var c = document.createElement('button');
      c.type = 'button'; c.className = 'cbot-chip'; c.textContent = t;
      c.onclick = function () { ask(t); };
      wrap.appendChild(c);
    });
    list.appendChild(wrap);
  }
  function render() {
    list.innerHTML = '';
    if (log.length === 0) {
      addMsg('bot', '안녕하세요! 케어쉐어 이용 방법을 알려 드려요.\n궁금한 것을 적어 주시거나 아래 질문을 눌러 보세요.');
      addChips();
      return;
    }
    log.forEach(function (m) {
      addMsg(m.who, m.text);
      if (m.steps && m.steps.length) addGo(m.steps);
    });
  }
  function open(v) {
    win.classList.toggle('open', v);
    save(KEY_OPEN, v ? 1 : 0);
    if (v) { list.scrollTop = list.scrollHeight; input.focus(); }
  }

  function ask(q) {
    q = (q || '').trim();
    if (!q || busy) return;
    busy = true; sendBtn.disabled = true;
    endTour();      // 지난 답의 화면 안내가 새 질문 뒤에도 남아 헷갈리지 않게 끝낸다
    log.push({ who: 'me', text: q });
    addMsg('me', q);
    input.value = '';
    var wait = addMsg('bot', '답을 찾고 있어요…', 'wait');

    fetch(ASK, {
      method: 'POST',
      headers: { 'Content-Type': 'application/x-www-form-urlencoded; charset=UTF-8' },
      body: 'q=' + encodeURIComponent(q)
    })
    .then(function (r) { return r.json(); })
    .then(function (d) {
      wait.remove();
      var m = { who: 'bot', text: d.answer || '답을 받지 못했어요.', steps: d.steps || [] };
      log.push(m); addMsg('bot', m.text);
      if (m.steps.length) addGo(m.steps);
    })
    .catch(function () {
      wait.remove();
      var m = { who: 'bot', text: '지금은 도우미가 응답하지 못해요. 잠시 뒤에 다시 시도해 주세요.' };
      log.push(m); addMsg('bot', m.text);
    })
    .then(function () {
      busy = false; sendBtn.disabled = false;
      save(KEY_LOG, log.slice(-20));
      input.focus();
    });
  }

  fab.onclick = function () { open(!win.classList.contains('open')); };
  document.getElementById('cbotClose').onclick = function () { open(false); };
  form.onsubmit = function (e) { e.preventDefault(); ask(input.value); };

  /* ── 화면 안내(투어) ────────────────────────
     steps = [{page, selector, text}]  — 서버가 안내서에서 그대로 보내 준다.

     · '다음' 버튼은 없다. 사용자가 강조된 곳을 직접 누르면 다음 단계로 넘어간다.
       (다른 화면으로 가는 버튼이면 눌러서 이동하고, 도착한 화면에서 이어서 보여 준다.)
     · 강조할 곳이 화면 밖에 있으면 부드럽게 스크롤해서 보여 주고, 멈춘 뒤에 테두리와 말풍선을 띄운다.
     · 강조할 곳이 지금 화면에 없을 때만(로그인 상태가 달라서 등) '다음' 버튼을 보여 막히지 않게 한다. */
  var ring = null, tip = null, raf = 0, curEl = null, cur = null, timer = 0;
  var GAP = 120;     // 화면 위·아래에서 이만큼은 비워 둔다 (위는 고정 헤더, 아래는 말풍선 자리)

  /* page 가 '*' 이면 어느 화면에서나 보이는 곳이다 (상단 메뉴 등) */
  function samePage(p) {
    if (p === '*') return true;
    var here = location.pathname;
    if (here.charAt(here.length - 1) === '/') here += 'index.jsp';     // 주소가 /careshare/ 처럼 끝나면 첫 화면(index.jsp)
    return here === p.split('?')[0];
  }

  /* 안내를 시작할 단계를 고른다. 첫 단계가 있는 화면으로 멋대로 이동시키지 않는다.
     ① 지금 화면에만 있는 곳이 있으면 거기서부터 (예: 돌봄 찾기 화면이면 '요청서 작성하기')
     ② 없으면 상단 메뉴처럼 어디서나 보이는 곳을 강조해서 사용자가 직접 누르게 한다
     ③ 그것도 없을 때만 첫 단계 화면으로 이동한다 */
  function startTour(steps) {
    var j = -1, i;
    for (i = 0; i < steps.length; i++) if (steps[i].page !== '*' && samePage(steps[i].page)) { j = i; break; }
    if (j < 0) for (i = 0; i < steps.length; i++) if (steps[i].page === '*') { j = i; break; }
    goTo({ steps: steps, idx: j < 0 ? 0 : j });
  }

  function goTo(t) {
    var s = t.steps[t.idx];
    save(KEY_TOUR, t);
    if (!samePage(s.page)) { location.href = s.page; return; }   // 이동하면 아래 '이어 보여 주기'가 이어 받는다
    show(t);
  }

  function clearUi() {
    clearTimeout(timer);
    if (ring) { ring.remove(); ring = null; }
    if (tip)  { tip.remove();  tip  = null; }
    cancelAnimationFrame(raf); curEl = null;
    document.removeEventListener('click', onTargetClick, true);
  }
  function endTour() { clearUi(); cur = null; drop(KEY_TOUR); }

  function btn(label, primary, fn) {
    var b = document.createElement('button');
    b.type = 'button'; b.textContent = label;
    if (primary) b.className = 'pri';
    b.onclick = fn;
    return b;
  }

  function show(t) {
    clearUi();
    cur = t;
    var s = t.steps[t.idx];
    var el = null;
    try { el = document.querySelector(s.selector); } catch (e) {}
    if (el && el.offsetParent === null && getComputedStyle(el).position !== 'fixed') el = null;   // 숨겨진 요소는 없는 것으로 본다
    var last = t.idx === t.steps.length - 1;

    tip = document.createElement('div');
    tip.className = 'cbot-tip cbot-hide';
    var n = document.createElement('div'); n.className = 'n'; n.textContent = '안내 ' + (t.idx + 1) + ' / ' + t.steps.length;
    var p = document.createElement('div'); p.textContent = s.text;
    tip.appendChild(n); tip.appendChild(p);

    var hint = document.createElement('div');
    if (el) {
      hint.className = 'hint';
      hint.textContent = last ? '표시된 곳을 직접 눌러 보세요.' : '표시된 곳을 직접 눌러 보세요. 누르면 다음 안내로 넘어가요.';
    } else {
      hint.className = 'miss';
      hint.textContent = '이 버튼이 지금 화면에 보이지 않아요. 로그인 상태나 회원 유형에 따라 다를 수 있어요.';
    }
    tip.appendChild(hint);

    var btns = document.createElement('div'); btns.className = 'btns';
    if (t.idx > 0) btns.appendChild(btn('이전', false, function () { t.idx--; goTo(t); }));
    btns.appendChild(btn('그만 보기', false, endTour));
    if (!el) btns.appendChild(btn(last ? '완료' : '다음', true, function () { if (last) endTour(); else { t.idx++; goTo(t); } }));
    tip.appendChild(btns);
    document.body.appendChild(tip);

    if (!el) { place(); fade(); return; }

    ring = document.createElement('div');
    ring.className = 'cbot-ring cbot-hide';
    document.body.appendChild(ring);
    curEl = el;
    document.addEventListener('click', onTargetClick, true);

    /* 화면 안에 편하게 보이면 그대로 두고, 아니면 부드럽게 스크롤한 뒤 멈추면 보여 준다 */
    var r = el.getBoundingClientRect();
    if (r.top < GAP || r.bottom > window.innerHeight - GAP) {
      el.scrollIntoView({ block: 'center', behavior: 'smooth' });
      waitScrollEnd(function () { settle(2); });
    } else {
      place(); fade();
    }
    loop();
  }

  /* 스크롤이 멈춘 뒤에도 대상이 고정 헤더 밑이나 화면 밖에 있으면(그림이 늦게 떠서 높이가 바뀐 경우 등) 한 번 더 맞춘다 */
  function settle(n) {
    if (!curEl) return;
    var hd = document.querySelector('header'), top0 = hd ? hd.getBoundingClientRect().bottom : 0;
    var r = curEl.getBoundingClientRect();
    var inHd = !!(hd && hd.contains(curEl));
    if (n > 0 && !inHd && (r.top < top0 + 12 || r.bottom > window.innerHeight - 12)) {
      curEl.scrollIntoView({ block: 'center', behavior: 'smooth' });
      waitScrollEnd(function () { settle(n - 1); });
      return;
    }
    place(); fade();
  }

  /* 스크롤이 멈출 때까지 기다린다 — 위치가 0.15초 동안 안 바뀌면 멈춘 것으로 본다 (최대 2초) */
  function waitScrollEnd(done) {
    var lastY = -1, still = 0, t0 = Date.now();
    (function tick() {
      var y = window.pageYOffset;
      still = (y === lastY) ? still + 1 : 0;
      lastY = y;
      if (still >= 9 || Date.now() - t0 > 2000) { done(); return; }
      timer = setTimeout(tick, 16);
    })();
  }
  function fade() {
    if (ring) ring.classList.remove('cbot-hide');
    if (tip)  tip.classList.remove('cbot-hide');
  }

  /* 강조된 곳을 사용자가 누르면 다음 단계로 — 이동하는 버튼이면 그대로 이동하게 두고, 같은 화면이면 잠시 뒤 다음 안내를 띄운다 */
  function onTargetClick(e) {
    if (!cur || !curEl || !curEl.contains(e.target)) return;
    var t = cur, last = t.idx === t.steps.length - 1;
    if (last) { timer = setTimeout(endTour, 500); return; }
    t.idx++;
    save(KEY_TOUR, t);
    if (samePage(t.steps[t.idx].page)) {
      if (ring) ring.classList.add('cbot-hide');
      if (tip)  tip.classList.add('cbot-hide');
      timer = setTimeout(function () { show(t); }, 450);
    }
  }

  /* 요소 위치에 맞춰 테두리와 말풍선을 놓는다. 스크롤·창 크기가 바뀌면 따라간다.
     · 위쪽 고정 헤더 밑으로 들어간 곳은 테두리를 헤더 아래까지만 그리고, 완전히 가려지면 숨긴다 (헤더를 뚫고 나오지 않게)
     · 대화창이 열려 있으면 말풍선이 대화창 뒤로 가지 않게 옆으로 비킨다 */
  function place() {
    if (!tip) return;
    var vw = window.innerWidth, vh = window.innerHeight, tw = tip.offsetWidth, th = tip.offsetHeight;
    var hd = document.querySelector('header');
    var top0 = hd ? hd.getBoundingClientRect().bottom : 0;          // 화면에서 실제로 보이는 영역의 위쪽 끝
    var cw = win.classList.contains('open') ? win.getBoundingClientRect() : null;
    var left, top;

    var seen = false;
    if (curEl && ring) {
      var r = curEl.getBoundingClientRect();
      var inHeader = !!(hd && hd.contains(curEl));                  // 목표가 헤더 안(상단 메뉴 등)이면 헤더 위에 그려도 된다
      var rt = r.top - 5, rb = r.bottom + 5, clipped = false;
      if (!inHeader && rt < top0) { rt = top0; clipped = true; }     // 헤더에 가려진 윗부분은 자른다
      seen = rb > rt + 2 && rt < vh;
      ring.style.visibility = seen ? 'visible' : 'hidden';
      ring.classList.toggle('cbot-clip', clipped);
      ring.style.left = (r.left - 5) + 'px';  ring.style.top = rt + 'px';
      ring.style.width = (r.width + 10) + 'px'; ring.style.height = Math.max(0, rb - rt) + 'px';
      if (seen) {
        var below = r.bottom + 16 + th < vh;
        top  = below ? r.bottom + 16 : r.top - 16 - th;
        if (!inHeader) top = Math.max(top0 + 8, top);
        left = Math.min(Math.max(12, r.left), vw - tw - 12);
      }
    }
    if (!seen) {                                                    // 목표가 안 보이면 말풍선만 아래 가운데에 둔다
      top = vh - th - 100;
      left = Math.max(12, (vw - tw) / 2);
    }
    if (cw && left < cw.right && left + tw > cw.left && top < cw.bottom && top + th > cw.top) {
      if (cw.left - tw - 12 >= 12) left = cw.left - tw - 12;        // 대화창 왼쪽으로
      else top = Math.max(8, cw.top - th - 12);                     // 자리가 없으면 대화창 위로
    }
    tip.style.top = top + 'px';
    tip.style.left = left + 'px';
  }
  function loop() { place(); raf = requestAnimationFrame(loop); }

  /* 화면이 바뀐 뒤 이어 보여 주기 — 지금 화면에 맞는 가장 앞쪽 단계부터 보여 준다.
     (강조된 버튼을 눌러 다음 화면으로 왔다면 그다음 단계가 된다) 화면이 자리 잡을 시간을 잠깐 준다 */
  function resume() {
    var t = load(KEY_TOUR);
    if (!t || !t.steps) return;
    for (var j = t.idx; j < t.steps.length; j++) {
      if (samePage(t.steps[j].page)) {
        t.idx = j; save(KEY_TOUR, t);
        timer = setTimeout(function () { show(t); }, 500);
        return;
      }
    }
    drop(KEY_TOUR);     // 안내하던 흐름에서 벗어났다
  }

  /* ── 시작 ─────────────────────────────── */
  /* 대화 기록을 이어 가는 규칙
       로그인 전 → 로그인       : 기록이 남는다 (묻던 것을 이어서 볼 수 있게)
       로그인 → 로그아웃        : 기록을 지운다 (다음 사람이 이전 대화를 보지 못하게)
       로그인한 회원이 바뀜     : 기록을 지운다
     로그아웃은 서버 세션이 끝나는 것이라, 로그인 시간이 지나 세션이 끊긴 경우도 같게 본다.
     기록은 이 브라우저 탭(sessionStorage)에만 있고 서버에는 저장하지 않는다. */
  var was = load(KEY_USER);
  if (was && was !== ME) { drop(KEY_LOG); drop(KEY_TOUR); drop(KEY_OPEN); }
  save(KEY_USER, ME);

  log = load(KEY_LOG) || [];
  render();
  if (load(KEY_OPEN) === 1) open(true);
  resume();
})();
</script>
