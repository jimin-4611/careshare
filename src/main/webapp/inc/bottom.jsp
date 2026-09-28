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
/* 공통 안내 문구 — toast("저장되었어요") 로 호출한다 */
function toast(msg){
  var t = document.getElementById('toast');
  document.getElementById('toastText').textContent = msg;
  t.classList.add('show');
  clearTimeout(window.__tt);
  window.__tt = setTimeout(function(){ t.classList.remove('show'); }, 1800);
}
</script>
</body>
</html>
