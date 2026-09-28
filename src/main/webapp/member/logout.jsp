<%@ page contentType="text/html; charset=UTF-8" %>
<%
/* 로그아웃   담당 : 케어 ① (팀장) · 기능 MEM-05
   세션을 통째로 없앤다. 값 하나씩 지우면 빠뜨리는 것이 생긴다. */

session.invalidate();
response.sendRedirect(request.getContextPath() + "/index.jsp");
%>
