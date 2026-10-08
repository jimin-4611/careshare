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

<%-- 토스트와 관리자 문구 고치기는 조각 파일로 뗐다 (10월 7일). 주소 찾기 작은 창도 같이 쓴다 --%>
<%@ include file="/WEB-INF/jspf/toast.jspf" %>
<%@ include file="/WEB-INF/jspf/siteTextEdit.jspf" %>
<%-- 대화방을 겹창(iframe, ?embed=1)으로 열었을 때는 안쪽 화면에 말풍선·도우미를 또 띄우지 않는다 --%>
<% if (!"1".equals(request.getParameter("embed"))) { %>
<%@ include file="/inc/chatdock.jsp" %>
<%@ include file="/inc/chatbot.jsp" %>
<% } %>
</body>
</html>
