<%@ page contentType="text/html; charset=UTF-8" %>
<footer>
  <div class="footer-inner">
    <div>
      <div class="brand">케어쉐어</div>
      <p>돌봄 매칭 · 용품 대여 · 돌봄 커뮤니티 &nbsp;|&nbsp; 서비스 지역 : 부산광역시</p>
    </div>
    <div class="team">
      플랜B 팀 프로젝트 · 2026<br>
      본 사이트는 학습용이며 보유 물품과 대여 이력은 시연용 자료입니다.
    </div>
  </div>
</footer>

</div>

<div class="toast" id="toast"><span class="tick">✓</span><span id="toastText"></span></div>
<%-- 사용법 안내 챗봇 (jimin_chatbot_test 브랜치에서 추가) — 챗봇 코드는 전부 inc/chatbot.jsp 에 있다 --%>
<%@ include file="/inc/chatbot.jsp" %>
<script>
/* 공통 안내 문구 — toast("저장되었어요") 로 호출한다.
   막혔을 때는 toast("이름을 적어 주세요", true) — 주황색 ! 로 바뀌고 조금 더 오래 보인다 (10월 6일 추가) */
function toast(msg, warn){
  var t = document.getElementById('toast');
  document.getElementById('toastText').textContent = msg;
  t.classList.toggle('warn', !!warn);
  t.querySelector('.tick').textContent = warn ? '!' : '✓';
  t.classList.add('show');
  clearTimeout(window.__tt);
  window.__tt = setTimeout(function(){ t.classList.remove('show'); }, warn ? 2600 : 1800);
}
/* 다시 적어야 하는 칸을 알려 준다 — 칸 테두리를 주황색으로, 안내는 토스트로, 커서는 그 칸으로.
   폼에 novalidate 를 붙이고 submit 에서 부른다. 다시 입력하면 테두리가 돌아온다 (10월 6일 추가) */
function warnField(el, msg){
  toast(msg, true);
  if (!el) return false;
  el.classList.add('bad');
  el.focus();
  el.addEventListener('input',  function(){ el.classList.remove('bad'); }, { once: true });
  el.addEventListener('change', function(){ el.classList.remove('bad'); }, { once: true });
  return false;
}
</script>
<% if ("ADMIN".equals(session.getAttribute("typeKey"))) { %>
<%-- ── 관리자 문구 고치기 (10월 6일 추가, 같은 날 다시 만듦) ─────────────────────
     강사님 지시 : 화면의 안내 문구는 DB(site_text)에 두고, 관리자가 화면에서 직접 고친다.
     PageText 가 관리자에게만 문구를 class="st-edit" 칸으로 감싸 보낸다.
     평소에는 화면이 일반 회원과 똑같다. 오른쪽 아래 "문구 고치기" 를 켜면
     고칠 수 있는 문구에 점선이 생기고, 문구를 누르면 그 자리에 고치는 창이 뜬다.
     저장은 admin/siteTextProc.jsp 가 하고, 화면의 문구는 다시 열지 않고 바로 바뀐다.
     ★ 모양(style)을 careshare.css 가 아니라 여기에 둔다. 관리자에게만 필요한 모양이고,
       브라우저가 예전 careshare.css 를 기억하고 있으면 모양이 통째로 빠지기 때문이다. --%>
<style>
/* 문구 칸(st-text)은 점선을 테두리(border)로 그린다 (10월 6일 수정).
   바깥 선(outline)으로 그리면 메인 큰 제목처럼 칸 밖을 잘라 내는 곳(overflow:hidden)에서 왼쪽 선이 잘렸다.
   inline-block 이라 두 줄짜리 문구도 점선 상자 하나로 묶인다. 편집을 켰을 때만 글자가 몇 px 안쪽으로 들어간다.
   단계 목록(ol)은 상자라서 바깥 선을 그대로 쓴다 */
.st-none{display:none}
body.st-on .st-edit{border-radius:6px;cursor:pointer;transition:background .15s,border-color .15s,outline-color .15s}
body.st-on st-text.st-edit{display:inline-block;border:1.5px dashed #8fd3c8;padding:1px 5px}
body.st-on ol.st-edit,body.st-on li.st-edit{outline:1.5px dashed #8fd3c8;outline-offset:4px}
body.st-on .st-edit:hover{border-color:#48b9a7;outline-color:#48b9a7;background:rgba(72,185,167,.08)}
body.st-on st-text.st-edit.st-cur{border:1.5px solid #48b9a7;background:rgba(72,185,167,.10)}
body.st-on ol.st-edit.st-cur{outline:2px solid #48b9a7;background:rgba(72,185,167,.10)}
body.st-on .st-none{color:#a9b5b2;font-style:italic;font-weight:400}
body.st-on st-text.st-none{display:inline-block}
body.st-on li.st-none{display:list-item}
.st-toggle{position:fixed;right:28px;bottom:28px;z-index:60;height:46px;padding:0 20px;border:0;border-radius:23px;
  background:#243331;color:#fff;font:inherit;font-size:14px;font-weight:700;letter-spacing:-.02em;cursor:pointer;
  display:flex;align-items:center;gap:8px;box-shadow:0 10px 26px rgba(36,51,49,.28);transition:background .15s,transform .15s}
.st-toggle:hover{transform:translateY(-2px)}
.st-toggle .ic{width:22px;height:22px;border-radius:50%;background:rgba(255,255,255,.16);display:grid;place-items:center;font-size:12px}
body.st-on .st-toggle{background:#48b9a7;box-shadow:0 10px 26px rgba(72,185,167,.35)}
.st-pop{position:absolute;z-index:70;width:460px;max-width:calc(100vw - 32px);background:#fff;border:1px solid #e7eeec;
  border-radius:16px;box-shadow:0 18px 48px rgba(35,66,61,.18);overflow:hidden;text-align:left;letter-spacing:-.02em}
.st-pop .hd{display:flex;align-items:center;gap:10px;padding:14px 18px;border-bottom:1px solid #f0f4f3;background:#fbfdfc}
.st-pop .hd small{flex:none;font-size:11px;font-weight:800;color:#319c8c;background:#eaf8f5;border-radius:11px;padding:3px 9px}
.st-pop .hd b{flex:1;min-width:0;font-size:14px;color:#243331;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.st-pop .hd .x{flex:none;width:28px;height:28px;border:0;border-radius:50%;background:transparent;color:#8a9694;
  font-size:18px;line-height:1;cursor:pointer}
.st-pop .hd .x:hover{background:#eef3f2;color:#243331}
.st-pop .bd{padding:16px 18px 6px}
.st-pop .bd input[type=text]{width:100%;height:46px;border:1px solid #dce9e5;border-radius:11px;padding:0 14px;outline:0}
.st-pop .bd textarea{width:100%;min-height:130px;border:1px solid #dce9e5;border-radius:11px;padding:12px 14px;
  line-height:1.7;resize:vertical;outline:0}
.st-pop .bd input[type=text]:focus,.st-pop .bd textarea:focus{border-color:#48b9a7;box-shadow:0 0 0 3px rgba(72,185,167,.12)}
.st-pop .hint{font-size:12px;color:#8a9694;margin-top:8px;line-height:1.6}
.st-pop .ft{display:flex;justify-content:flex-end;gap:8px;padding:12px 18px 16px}
.st-pop .ft button{height:40px;padding:0 18px;border-radius:11px;font:inherit;font-size:13px;font-weight:800;cursor:pointer}
.st-pop .ft .no{border:1px solid #dce9e5;background:#fff;color:#5b6b68}
.st-pop .ft .no:hover{border-color:#9ed9cf;color:#319c8c}
.st-pop .ft .ok{border:0;background:#48b9a7;color:#fff}
.st-pop .ft .ok:hover{background:#319c8c}
</style>
<button type="button" class="st-toggle" id="stToggle"><span class="ic">✎</span><span class="tx">문구 고치기</span></button>
<script>
(function(){
  var CTX = '<%=request.getContextPath()%>';
  var tgl = document.getElementById('stToggle');
  if (!document.querySelector('.st-edit')) { tgl.parentNode.removeChild(tgl); return; }   // 고칠 문구가 없는 화면
  var pop = null, cur = null;

  function esc(s){
    return s.replace(/&/g,'&amp;').replace(/</g,'&lt;').replace(/>/g,'&gt;')
            .replace(/"/g,'&quot;').replace(/'/g,'&#39;');
  }

  /* 켜고 끄기. 켠 상태는 이 창을 닫기 전까지 다른 화면에서도 이어진다 */
  function setMode(on){
    document.body.classList.toggle('st-on', on);
    tgl.querySelector('.tx').textContent = on ? '고치기 끝내기' : '문구 고치기';
    if (!on) closePop();
    try { sessionStorage.setItem('stEdit', on ? '1' : '0'); } catch (e) {}
  }
  tgl.addEventListener('click', function(){
    var on = !document.body.classList.contains('st-on');
    setMode(on);
    if (on) toast('점선으로 표시된 문구를 누르면 고칠 수 있습니다');
  });

  function closePop(){
    if (pop) pop.parentNode.removeChild(pop);
    if (cur) cur.classList.remove('st-cur');
    pop = null; cur = null;
  }

  /* 저장한 문구로 화면을 바꾼다. PageText 가 찍는 모양과 똑같이 만든다 */
  function render(el, raw){
    el.setAttribute('data-raw', raw);
    if (el.tagName === 'OL') {
      var html = '';
      raw.split('\n').forEach(function(l){ l = l.trim(); if (l) html += '<li>' + bold(esc(l)) + '</li>'; });
      el.innerHTML = html;
      return;
    }
    var h = bold(esc(raw));
    if (el.getAttribute('data-multi') === 'Y') h = h.replace(/\n/g, '<br>');
    var tok = el.getAttribute('data-tok');       // {n} · {q} 처럼 화면이 채워 넣는 자리
    if (tok !== null) h = h.split(tok).join(el.getAttribute('data-val'));
    el.innerHTML = h;
  }
  /* [[말]] → <b>말</b> (PageText.bold 와 같다) */
  function bold(s){ return s.replace(/\[\[(.+?)\]\]/g, '<b>$1</b>'); }

  function save(){
    var el = cur, box = pop.querySelector('textarea, input');
    var v = box.value.replace(/\r\n?/g, '\n').trim();
    if (el.getAttribute('data-multi') !== 'Y') v = v.replace(/\n/g, ' ');
    if (!v) return warnField(box, '문구를 비울 수는 없습니다');
    if (v.length > 500) return warnField(box, '문구는 500자까지 적을 수 있습니다');
    if (v === (el.getAttribute('data-raw') || '')) { closePop(); return; }   // 바뀐 것이 없다
    var body = new URLSearchParams();
    body.append('key',     el.getAttribute('data-key'));
    body.append('page',    el.getAttribute('data-page'));
    body.append('multi',   el.getAttribute('data-multi'));
    body.append('content', v);
    fetch(CTX + '/admin/siteTextProc.jsp', { method: 'POST', body: body })
      .then(function(r){ return r.json(); })
      .then(function(res){
        if (res.login) {
          /* 로그인이 풀렸다 — 알린 뒤 로그인 화면으로. 로그인하면 이 화면으로 돌아온다 (MEM-04) */
          toast(res.msg, true);
          var back = location.pathname.substring(CTX.length) + location.search;
          setTimeout(function(){ location.href = CTX + '/member/login.jsp?url=' + encodeURIComponent(back); }, 1500);
          return;
        }
        if (!res.ok) { toast(res.msg, true); return; }
        var wasNone = el.classList.contains('st-none');
        closePop();
        if (wasNone) { location.reload(); return; }   // 표에 없던 문구 — 새로 읽어야 모양이 맞는다
        render(el, v);
        toast(res.msg);
      })
      .catch(function(){ toast('저장하지 못했습니다. 잠시 뒤 다시 눌러 주세요', true); });
  }

  function openPop(el){
    closePop();
    cur = el;
    el.classList.add('st-cur');
    var multi = el.getAttribute('data-multi') === 'Y';
    var raw   = el.getAttribute('data-raw') || '';
    pop = document.createElement('div');
    pop.className = 'st-pop';
    pop.innerHTML = '<div class="hd"><small>문구 고치기</small><b></b><button type="button" class="x" title="닫기">×</button></div>'
      + '<div class="bd">' + (multi ? '<textarea></textarea>' : '<input type="text" maxlength="500">')
      + '<div class="hint"></div></div>'
      + '<div class="ft"><button type="button" class="no">취소</button><button type="button" class="ok">저장</button></div>';
    pop.querySelector('.hd b').textContent = el.getAttribute('data-label') || '문구';
    var hint = [];
    if (el.tagName === 'OL') hint.push('한 줄에 하나씩 적으면 번호가 붙습니다');
    else if (multi)          hint.push('줄을 바꾸면 화면에서도 줄이 바뀝니다');
    if (raw.indexOf('{n}') >= 0) hint.push('{n} 자리에는 숫자가 들어갑니다');
    if (raw.indexOf('{q}') >= 0) hint.push('{q} 자리에는 검색어가 들어갑니다');
    if (raw.indexOf('[[') >= 0)  hint.push('[[ ]] 로 감싼 말은 강조됩니다 (굵게, 큰 제목은 민트색)');
    hint.push(multi ? 'Ctrl + Enter 로 저장' : 'Enter 로 저장');
    pop.querySelector('.hint').textContent = hint.join(' · ');
    var box = pop.querySelector(multi ? 'textarea' : 'input');
    box.value = raw;
    document.body.appendChild(pop);

    /* 문구 바로 아래에 띄운다. 아래 자리가 모자라면 위로, 오른쪽 밖으로 나가면 안쪽으로 당긴다 */
    var r  = el.getBoundingClientRect();
    var vw = document.documentElement.clientWidth, vh = document.documentElement.clientHeight;
    var left = Math.max(16, Math.min(r.left, vw - pop.offsetWidth - 16));
    var top  = (r.bottom + 10 + pop.offsetHeight > vh && r.top - 10 - pop.offsetHeight > 80)
             ? r.top - 10 - pop.offsetHeight : r.bottom + 10;
    pop.style.left = (left + window.pageXOffset) + 'px';
    pop.style.top  = (top  + window.pageYOffset) + 'px';

    pop.querySelector('.ok').onclick = save;
    pop.querySelector('.no').onclick = closePop;
    pop.querySelector('.x').onclick  = closePop;
    box.addEventListener('keydown', function(e){
      if (e.key === 'Escape') closePop();
      else if (e.key === 'Enter' && (!multi || e.ctrlKey)) { e.preventDefault(); save(); }
    });
    box.focus();
    box.setSelectionRange(box.value.length, box.value.length);
  }

  /* 켠 상태에서만 문구를 누르면 창이 뜬다. 꺼져 있으면 아무 일도 없다.
     문서 전체에서 한 번 받는다 — 메인의 CARE 칸처럼 화면 일부를 새로 받아 갈아 끼워도 그대로 된다.
     링크 안의 문구를 눌러도 링크로 넘어가지 않게 막는다 (capture 단계에서 먼저 받는다) */
  document.addEventListener('click', function(e){
    if (!document.body.classList.contains('st-on')) return;
    var el = e.target.closest ? e.target.closest('.st-edit') : null;
    if (!el || (pop && pop.contains(e.target))) return;
    e.preventDefault(); e.stopPropagation();
    openPop(el);
  }, true);
  /* 창 바깥을 누르면 닫는다 (다른 문구를 누른 경우는 위에서 새 창을 연다) */
  document.addEventListener('mousedown', function(e){
    if (pop && !pop.contains(e.target) && !(cur && cur.contains(e.target))
        && !(e.target.closest && e.target.closest('.st-edit'))) closePop();
  });

  var keep = false;
  try { keep = sessionStorage.getItem('stEdit') === '1'; } catch (e) {}
  if (keep) setMode(true);
})();
</script>
<% } %>
</body>
</html>
