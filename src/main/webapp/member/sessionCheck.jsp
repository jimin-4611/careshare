<%@ page contentType="application/json; charset=UTF-8" session="false" trimDirectiveWhitespaces="true" %>
<%
/* 중복 로그인 확인 — 로그인한 화면(inc/top.jsp)이 3초마다 부른다.   담당 : 케어 ① (팀장)  (10월 12일 추가)
   session="false" 라서 이 파일은 새 세션을 만들지 않는다.
   끊긴 세션인지는 KickedSessionFilter 가 먼저 보고 표시(요청 속성 · csKicked 쿠키)해 둔다.
   돌려주는 값 : {"kicked":true} 다른 곳의 로그인 때문에 끊겼다 / {"kicked":false} 그대로다 */
response.setHeader("Cache-Control", "no-store");
boolean kicked = Boolean.TRUE.equals(request.getAttribute("csKicked"));
jakarta.servlet.http.Cookie[] cks = request.getCookies();
if (cks != null) {
	for (jakarta.servlet.http.Cookie ck : cks) {
		if ("csKicked".equals(ck.getName())) kicked = true;
	}
}
out.print("{\"kicked\":" + kicked + "}");
%>
