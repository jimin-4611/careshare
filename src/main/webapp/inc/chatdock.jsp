<%--
  채팅 말풍선 — 모든 화면 오른쪽 아래, 사용법 도우미 버튼 바로 위에 뜨는 둥근 말풍선 버튼.   담당 : 케어 ②

  ★ inc/bottom.jsp 가 이 파일을 불러온다 (한 줄, chatbot.jsp 앞). 보호자·돌보미 회원이 로그인했을 때만 나온다.
  ★ 진행 중인 대화방이 있을 때만 보이고, 안 읽은 메시지 수를 빨간 숫자로 보여 준다 (1 2 3 … 99+).
  ★ 누르면 대화방 목록이 펼쳐지고, 방을 누르면 화면 오른쪽 아래에 작은 대화창(care/chat.jsp?embed=1)이 뜬다. 뒤 화면은 어두워지지 않고 그대로 쓸 수 있다.
  ★ 창 맨 위 초록 줄에는 대화자 이름이 보이고, 그 줄을 끌어서 옮길 수 있고, 줄 오른쪽 꺾쇠(⌄)로 접었다 펼 수 있다.
  ★ 겹창은 iframe 이다. embed=1 이면 chat.jsp 가 머리말·꼬리말을 숨기고, bottom.jsp 가 말풍선·도우미를 다시 띄우지 않는다.
  ★ 열어 둔 대화창(방·접힘·자리)은 sessionStorage 에 적어 두었다가 다른 화면으로 가도 그 화면에서 바로 다시 연다. ×로 닫으면 지운다.
  ★ 겹창 안에서 상세 보기·신고·수락·거절 같은 링크·폼은 전체 화면으로 열린다. Ctrl·Shift·휠 클릭은 예전처럼 새 탭으로 열린다.
  ★ 5초마다 care/chatDock.jsp(JSON) 에서 새로 읽어 온다. 새 메시지가 오면 숫자가 튀고 토스트로 알린다.
  ★ 이 파일은 bottom.jsp 안으로 붙어 들어가므로 자바 변수를 새로 만들지 않는다 (이름이 겹치면 컴파일 오류).
  ★ 모양(style)과 동작(script)은 이 파일에만 둔다. careshare.css 는 건드리지 않는다.
--%>
<% if (session.getAttribute("idKey") != null
     && ("USER".equals(session.getAttribute("typeKey")) || "CAREGIVER".equals(session.getAttribute("typeKey")))) { %>
<style>
.cdock-fab{position:fixed;right:28px;bottom:92px;z-index:79;width:52px;height:52px;padding:0;border:1px solid var(--line);border-radius:50%;
  background:#fff;color:var(--mint-dark);display:none;place-items:center;cursor:pointer;box-shadow:0 10px 26px rgba(35,66,61,.22)}
.cdock-fab.show{display:grid}
.cdock-fab:hover{background:var(--mint-soft)}
.cdock-fab svg{display:block}
.cdock-badge{position:absolute;top:-4px;right:-4px;min-width:21px;height:21px;padding:0 6px;border-radius:11px;background:var(--danger);color:#fff;
  font-size:12px;font-weight:800;line-height:21px;text-align:center;box-sizing:border-box;border:2px solid #fff;display:none}
.cdock-badge.on{display:block}
.cdock-badge.pop{animation:cdockPop .5s ease}
@keyframes cdockPop{30%{transform:scale(1.45)}60%{transform:scale(.9)}100%{transform:scale(1)}}
.cdock-fab.ring{animation:cdockShake .6s ease}
@keyframes cdockShake{20%{transform:rotate(-14deg)}40%{transform:rotate(12deg)}60%{transform:rotate(-8deg)}80%{transform:rotate(5deg)}}
.cdock-panel{position:fixed;right:28px;bottom:156px;z-index:79;width:340px;max-width:calc(100vw - 24px);max-height:min(460px,calc(100vh - 190px));
  background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);box-shadow:0 18px 50px rgba(35,66,61,.24);display:none;flex-direction:column;overflow:hidden}
.cdock-panel.open{display:flex}
.cdock-head{padding:13px 16px;border-bottom:1px solid var(--line);display:flex;align-items:center;justify-content:space-between}
.cdock-head b{font-size:15px}
.cdock-head small{color:var(--sub);font-size:12px}
.cdock-list{flex:1;overflow-y:auto}
.cdock-room{display:flex;align-items:center;gap:11px;padding:11px 16px;border-bottom:1px solid #eef3f2;color:inherit;text-decoration:none}
.cdock-room:hover{background:var(--mint-soft)}
.cdock-room .av{width:38px;height:38px;border-radius:50%;background:#dcf2ed;color:#237f72;display:grid;place-items:center;font-weight:800;font-size:14px;flex:none}
.cdock-room .tx{flex:1;min-width:0}
.cdock-room .tx b{display:block;font-size:13.5px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.cdock-room .tx b i{font-style:normal;font-weight:400;color:var(--sub);font-size:12px;margin-left:4px}
.cdock-room .tx span{display:block;font-size:12.5px;color:var(--sub);white-space:nowrap;overflow:hidden;text-overflow:ellipsis;margin-top:2px}
.cdock-room.un .tx span{color:var(--text);font-weight:600}
.cdock-room .mt{flex:none;display:flex;flex-direction:column;align-items:flex-end;gap:5px}
.cdock-room .mt small{font-size:11px;color:#9ba7a4}
.cdock-room .un-n{min-width:20px;height:20px;padding:0 6px;border-radius:10px;background:var(--danger);color:#fff;font-size:12px;font-weight:800;line-height:20px;text-align:center;box-sizing:border-box}
.cdock-foot{display:block;padding:11px 16px;border-top:1px solid var(--line);text-align:center;font-size:13px;font-weight:700;color:var(--mint-dark);text-decoration:none;background:#fff}
.cdock-foot:hover{background:var(--mint-soft)}
/* 대화방 작은 창 — 오른쪽 아래에 띄운다. 뒤 화면을 가리거나 막지 않는다 (창 크기는 화면 너비의 약 1/3) */
.cdock-dim{position:fixed;right:28px;bottom:156px;z-index:85;width:clamp(340px,33vw,460px);height:clamp(460px,72vh,640px);max-height:calc(100vh - 176px);
  max-width:calc(100vw - 24px);display:none}
.cdock-dim.open{display:block}
.cdock-dim.moved{right:auto;bottom:auto;max-height:calc(100vh - 24px)}                /* 끌어서 옮긴 뒤에는 left·top 으로 자리를 잡는다 */
.cdock-dim.fold{height:auto;max-height:none}
.cdock-dim.fold .cdock-modal{height:auto}
.cdock-dim.fold iframe{display:none}                                               /* 접어도 창은 살아 있어 메시지는 계속 받는다 */
.cdock-modal{width:100%;height:100%;background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);box-shadow:0 18px 50px rgba(35,66,61,.28);display:flex;flex-direction:column;overflow:hidden}
.cdock-mh{flex:none;height:42px;padding:0 8px 0 16px;display:flex;align-items:center;gap:8px;background:var(--mint-dark);color:#fff;cursor:move;user-select:none;touch-action:none}
.cdock-mh b{flex:1;min-width:0;font-size:14px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.cdock-new{display:none;flex:none;min-width:20px;height:20px;padding:0 6px;border-radius:10px;background:var(--danger);color:#fff;font-style:normal;font-size:12px;font-weight:800;line-height:20px;text-align:center;box-sizing:border-box}
.cdock-new.on{display:block}
.cdock-mh a,.cdock-mh button{cursor:pointer}
#cdockFold svg{display:block;transition:transform .2s}
.cdock-dim.fold #cdockFold svg{transform:rotate(180deg)}
.cdock-mh span{display:flex;align-items:center;gap:4px}
.cdock-mh a{color:#fff;font-size:12px;text-decoration:none;padding:5px 9px;border-radius:8px;border:1px solid rgba(255,255,255,.45)}
.cdock-mh a:hover{background:rgba(255,255,255,.18)}
.cdock-mh button{background:none;border:0;color:#fff;font-size:24px;line-height:1;cursor:pointer;padding:2px 8px}
.cdock-modal iframe{flex:1;width:100%;border:0;background:#fff}
.cdock-panel{z-index:86}
</style>

<button type="button" class="cdock-fab" id="cdockFab" aria-label="채팅 열기" aria-expanded="false">
  <svg width="26" height="26" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
    <path d="M21 11.5a8.4 8.4 0 0 1-12.2 7.5L3 20.5l1.6-5.3A8.5 8.5 0 1 1 21 11.5z"/>
    <path d="M8.5 10.5h7M8.5 14h4.5"/>
  </svg>
  <span class="cdock-badge" id="cdockBadge"></span>
</button>

<div class="cdock-panel" id="cdockPanel" role="dialog" aria-label="채팅 대화방">
  <div class="cdock-head"><b>채팅</b><small id="cdockSub"></small></div>
  <div class="cdock-list" id="cdockList"></div>
  <a class="cdock-foot" href="<%= request.getContextPath() %>/care/chatList.jsp">전체 대화방 보기</a>
</div>

<div class="cdock-dim" id="cdockDim">
  <div class="cdock-modal" role="dialog" aria-label="대화방">
    <div class="cdock-mh" id="cdockHead" title="끌어서 옮길 수 있어요">
      <b id="cdockTitle">대화방</b><i class="cdock-new" id="cdockNew"></i>
      <span><a id="cdockFull" href="#" target="_top">전체 화면으로 보기</a>
        <button type="button" id="cdockFold" aria-label="대화창 접기" aria-expanded="true"><svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"><polyline points="6 9 12 15 18 9"/></svg></button>
        <button type="button" id="cdockClose" aria-label="대화방 닫기">&times;</button></span>
    </div>
    <iframe id="cdockFrame" title="대화방"></iframe>
  </div>
</div>

<script>
(function () {
  var BASE = '<%= request.getContextPath() %>';
  var fab = document.getElementById('cdockFab');
  var badge = document.getElementById('cdockBadge');
  var panel = document.getElementById('cdockPanel');
  var list = document.getElementById('cdockList');
  var sub = document.getElementById('cdockSub');
  var lastTotal = null;                                    // 처음 불러올 때는 알리지 않는다
  var onChatPage = /\/care\/chat\.jsp$/.test(location.pathname);

  function cnt(n) { return n > 99 ? '99+' : String(n); }

  /* 안 읽은 수 — 0 이면 숫자를 숨기고, 늘어나면 숫자가 튀고 말풍선이 흔들린다 */
  function setBadge(total) {
    if (total > 0) { badge.textContent = cnt(total); badge.classList.add('on'); }
    else { badge.textContent = ''; badge.classList.remove('on'); }
    fab.setAttribute('aria-label', total > 0 ? '채팅 열기 (안 읽은 메시지 ' + total + '개)' : '채팅 열기');
    if (lastTotal !== null && total > lastTotal) {
      [badge, fab].forEach(function (el, i) {
        var c = i ? 'ring' : 'pop';
        el.classList.remove(c); void el.offsetWidth; el.classList.add(c);
      });
      if (!onChatPage && typeof toast === 'function') toast('새 메시지가 도착했습니다');     // 대화방 안에서는 바로 읽히므로 알리지 않는다
    }
    lastTotal = total;
  }

  /* 대화방 목록 — 내용은 textContent 로만 넣어서 HTML 로 해석되지 않는다 */
  function render(rooms) {
    list.innerHTML = '';
    if (!rooms.length) {
      var e = document.createElement('div');
      e.style.cssText = 'padding:28px 16px;text-align:center;color:var(--sub);font-size:13px';
      e.textContent = '진행 중인 대화가 없습니다.';
      list.appendChild(e);
      return;
    }
    rooms.forEach(function (r) {
      var a = document.createElement('a');
      a.className = 'cdock-room' + (r.unread > 0 ? ' un' : '');
      a.href = BASE + '/care/chat.jsp?link_no=' + r.no;
      a.setAttribute('data-no', r.no);
      a.setAttribute('data-name', (r.name || '') + ' ' + (r.role || ''));
      var av = document.createElement('span'); av.className = 'av'; av.textContent = (r.name || '?').charAt(0);
      var tx = document.createElement('span'); tx.className = 'tx';
      var b = document.createElement('b'); b.textContent = r.name || '';
      var role = document.createElement('i'); role.textContent = r.role; b.appendChild(role);
      var last = document.createElement('span'); last.textContent = r.last || '아직 주고받은 메시지가 없습니다';
      tx.appendChild(b); tx.appendChild(last);
      var mt = document.createElement('span'); mt.className = 'mt';
      var when = document.createElement('small'); when.textContent = r.when || '';
      mt.appendChild(when);
      if (r.unread > 0) { var n = document.createElement('span'); n.className = 'un-n'; n.textContent = cnt(r.unread); mt.appendChild(n); }
      a.appendChild(av); a.appendChild(tx); a.appendChild(mt);
      list.appendChild(a);
    });
  }

  /* 대화방 작은 창 — 방을 누르면 오른쪽 아래에 연다. 닫으면 목록의 안 읽은 수를 새로 읽는다 */
  var dim = document.getElementById('cdockDim');
  var frame = document.getElementById('cdockFrame');
  var full = document.getElementById('cdockFull');
  var head = document.getElementById('cdockHead');
  var title = document.getElementById('cdockTitle');
  var foldBtn = document.getElementById('cdockFold');
  var newBadge = document.getElementById('cdockNew');
  var newN = 0;
  var curNo = 0;                                           // 지금 열린 방의 연결 번호
  var STATE_KEY = 'cdockState';
  var ME_ID = '<%= String.valueOf(session.getAttribute("idKey")).replaceAll("[^A-Za-z0-9_]", "") %>';   // 다른 회원이 같은 탭을 쓸 때 남의 방이 열리지 않게 주인을 함께 적는다

  /* 열린 대화창의 상태 — 다른 화면으로 가도 이어서 열려고 이 탭(sessionStorage)에 적어 둔다 */
  function saveState() {
    try {
      if (!dim.classList.contains('open')) { sessionStorage.removeItem(STATE_KEY); return; }
      sessionStorage.setItem(STATE_KEY, JSON.stringify({ u: ME_ID, no: curNo, name: title.textContent, fold: dim.classList.contains('fold') }));
    } catch (e) {}
  }

  /* 창 자리 — 끌어서 옮긴 자리는 이 탭에서 다른 화면으로 가도 기억한다 */
  function place(x, y) {
    var w = dim.offsetWidth, h = dim.offsetHeight;
    x = Math.max(0, Math.min(x, window.innerWidth - w));
    y = Math.max(0, Math.min(y, window.innerHeight - h));
    dim.style.left = x + 'px';
    dim.style.top = y + 'px';
  }
  function savePos() {
    try { sessionStorage.setItem('cdockPos', JSON.stringify({ x: parseInt(dim.style.left, 10), y: parseInt(dim.style.top, 10) })); } catch (e) {}
  }
  function restorePos() {
    try {
      var p = JSON.parse(sessionStorage.getItem('cdockPos') || 'null');
      if (p && isFinite(p.x) && isFinite(p.y)) { dim.classList.add('moved'); place(p.x, p.y); }
    } catch (e) {}
  }
  var drag = null;
  head.addEventListener('pointerdown', function (e) {
    if (e.button !== 0 || (e.target.closest && e.target.closest('a,button'))) return;
    var r = dim.getBoundingClientRect();
    drag = { dx: e.clientX - r.left, dy: e.clientY - r.top };
    dim.style.left = r.left + 'px';
    dim.style.top = r.top + 'px';
    dim.classList.add('moved');
    head.setPointerCapture(e.pointerId);                       // 아래 iframe 위로 지나가도 끌림이 끊기지 않는다
    e.preventDefault();
  });
  head.addEventListener('pointermove', function (e) { if (drag) place(e.clientX - drag.dx, e.clientY - drag.dy); });
  function endDrag() { if (drag) { drag = null; savePos(); } }
  head.addEventListener('pointerup', endDrag);
  head.addEventListener('pointercancel', endDrag);
  window.addEventListener('resize', function () {
    if (dim.classList.contains('moved') && dim.classList.contains('open')) place(parseInt(dim.style.left, 10) || 0, parseInt(dim.style.top, 10) || 0);
  });

  /* 접기 · 펴기 — 접으면 맨 위 초록 줄(대화자 이름)만 남는다. 접어 둔 동안 온 새 메시지는 숫자로 알린다 */
  function setFold(fold) {
    dim.classList.toggle('fold', fold);
    foldBtn.setAttribute('aria-expanded', fold ? 'false' : 'true');
    foldBtn.setAttribute('aria-label', fold ? '대화창 펴기' : '대화창 접기');
    if (!fold) {
      newN = 0; newBadge.classList.remove('on'); newBadge.textContent = '';
      setTimeout(roomToBottom, 0);                             // 접혀 있던 동안은 길이를 알 수 없어 맨 아래로 못 내려가 있다
    }
    if (dim.classList.contains('moved')) place(parseInt(dim.style.left, 10) || 0, parseInt(dim.style.top, 10) || 0);
    saveState();
  }
  foldBtn.addEventListener('click', function () { setFold(!dim.classList.contains('fold')); });
  window.addEventListener('message', function (e) {
    if (e.origin !== location.origin || !e.data || e.data.cdock !== 'new' || !dim.classList.contains('fold')) return;
    newN += e.data.n || 1;
    newBadge.textContent = cnt(newN);
    newBadge.classList.add('on');
  });

  /* 안쪽 대화방(iframe)의 스크롤을 맨 아래로 — chat.jsp 의 toBottom() 을 부른다 */
  function roomToBottom() {
    try { if (frame.contentWindow && frame.contentWindow.toBottom) frame.contentWindow.toBottom(); } catch (e) {}
  }
  frame.addEventListener('load', function () { if (frame.getAttribute('src') !== 'about:blank') roomToBottom(); });

  function openRoom(no, name) {
    var url = BASE + '/care/chat.jsp?link_no=' + no;
    frame.src = url + '&embed=1';
    full.href = url;
    title.textContent = name || '대화방';                        // 맨 위에 대화자 이름을 보여 준다
    curNo = parseInt(no, 10) || 0;
    dim.classList.add('open');
    setFold(false);                                            // (여기서 상태도 적는다)
    restorePos();
    panel.classList.remove('open');
    fab.setAttribute('aria-expanded', 'false');
  }
  function closeRoom() {
    if (!dim.classList.contains('open')) return;
    dim.classList.remove('open');
    frame.src = 'about:blank';
    saveState();                                               // 닫았으니 다음 화면에서는 열지 않는다
    load();
  }
  list.addEventListener('click', function (e) {
    var a = e.target.closest ? e.target.closest('a.cdock-room') : null;
    if (!a || e.ctrlKey || e.metaKey || e.shiftKey || e.button !== 0) return;     // 새 탭 열기는 그대로 둔다
    e.preventDefault();
    openRoom(a.getAttribute('data-no'), a.getAttribute('data-name'));
  });
  document.getElementById('cdockClose').addEventListener('click', closeRoom);
  /* 창 안(iframe)을 누르면 부모 화면의 click 이 오지 않으므로, 창이 포커스를 받는 것으로 알아서 대화방 목록을 접는다 */
  window.addEventListener('blur', function () { if (document.activeElement === frame) setOpen(false); });

  var busy = false;
  function load() {
    if (busy || document.hidden) return;
    busy = true;
    fetch(BASE + '/care/chatDock.jsp', { credentials: 'same-origin', cache: 'no-store' })
      .then(function (r) { return r.json(); })
      .then(function (d) {
        if (!d) return;
        fab.classList.toggle('show', !!d.has);               // 진행 중인 대화방이 있을 때만 보인다
        if (!d.has) panel.classList.remove('open');
        setBadge(d.total || 0);
        sub.textContent = d.total > 0 ? '안 읽은 메시지 ' + d.total + '개' : '';
        render(d.rooms || []);
      })
      .catch(function () {})
      .then(function () { busy = false; });
  }

  function setOpen(open) {
    panel.classList.toggle('open', open);
    fab.setAttribute('aria-expanded', open ? 'true' : 'false');
    if (open) load();
  }
  fab.addEventListener('click', function (e) { e.stopPropagation(); setOpen(!panel.classList.contains('open')); });
  document.addEventListener('click', function (e) { if (!panel.contains(e.target) && e.target !== fab) setOpen(false); });
  document.addEventListener('keydown', function (e) { if (e.key === 'Escape') setOpen(false); });
  document.addEventListener('visibilitychange', function () { if (!document.hidden) load(); });

  load();
  setInterval(load, 5000);

  /* 이전 화면에서 열어 두었던 대화창이 있으면 이 화면에서도 바로 연다 (접어 둔 채였으면 접은 채로).
     이 화면이 바로 그 대화방의 전체 화면이면 같은 방이 둘 뜨지 않게 건너뛴다 */
  try {
    var st = JSON.parse(sessionStorage.getItem(STATE_KEY) || 'null');
    if (st && st.u !== ME_ID) { sessionStorage.removeItem(STATE_KEY); }
    else if (st && st.no) {
      var sameRoom = /\/care\/chat\.jsp$/.test(location.pathname) && new URLSearchParams(location.search).get('link_no') === String(st.no);
      if (!sameRoom) { openRoom(st.no, st.name); if (st.fold) setFold(true); }
    }
  } catch (e) {}
})();
</script>
<% } %>
