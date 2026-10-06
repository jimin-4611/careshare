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
</body>
</html>
