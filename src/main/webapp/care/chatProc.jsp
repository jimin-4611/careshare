<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="careshare.care.ChatMgr" %>
<%
/* ════════════════════════════════════════════════════════════════
   화면 7 처리 · 대화 메시지 전송      담당 : 케어 ②
   기능 : MAT-06
   테이블 : chat_message, care_link
   ── 처리 파일이라 화면을 내보내지 않는다. 결과는 sendRedirect 로 알려 준다.
   ── 대화방은 스크롤이 올라가지 않게 chatSend.jsp(JSON)로 보낸다. 이 파일은 자바스크립트를 쓰지 못할 때를 위한 길이고,
      검사는 chatSend.jsp 와 똑같이 한다.
   ════════════════════════════════════════════════════════════════ */

request.setCharacterEncoding("UTF-8");
String ctx = request.getContextPath();

String idKey = (String) session.getAttribute("idKey");
if (idKey == null) {
	response.sendRedirect(ctx + "/member/login.jsp");
	return;
}

int linkNo = 0;
try {
	linkNo = Integer.parseInt(request.getParameter("link_no"));
} catch (Exception e) {}

String content = request.getParameter("content");
content = (content == null) ? "" : content.trim();
String back = ctx + "/care/chat.jsp?link_no=" + linkNo;

ChatMgr mgr = new ChatMgr();

/* 대화방에 낀 사람인지 · 비었는지 · 500자 · 안내 글머리 흉내 · 종료된 대화 · 확정 전 연락처 — chatSend.jsp · chatStart.jsp 와 같은 검사(ChatMgr.checkSend)
   "[제안]" · "[돌봄 요청]" 글머리는 시스템이 남기는 안내 메시지의 표식이라 사용자가 흉내 내면 제안한 사람을 읽는 규칙(MatchMgr.getOfferer)이 속는다 */
String bad = mgr.checkSend(linkNo, idKey, content);
if ("perm".equals(bad)) {                                           // 대화방에 낀 사람만 보낼 수 있다
	response.sendRedirect(ctx + "/care/chatList.jsp");
	return;
}
if ("empty".equals(bad)) {                                          // 빈 글은 말없이 돌아간다
	response.sendRedirect(back);
	return;
}
if (bad != null) {                                                  // long / marker / ended / contact
	response.sendRedirect(back + "&err=" + bad);
	return;
}

mgr.insertMessage(linkNo, idKey, content);
response.sendRedirect(back);
%>
