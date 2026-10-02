<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="careshare.care.ChatMgr" %>
<%@ page import="careshare.care.MatchMgr" %>
<%
/* ════════════════════════════════════════════════════════════════
   화면 7 처리 · 대화 메시지 전송      담당 : 케어 ②
   기능 : MAT-06
   테이블 : chat_message, care_link
   ── 처리 파일이라 화면을 내보내지 않는다. 결과는 sendRedirect 로 알려 준다.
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

/* "[제안]" · "[돌봄 요청]" 글머리는 제안·요청을 보낼 때 시스템이 남기는 안내 메시지의 표식이다.
   사용자가 흉내 내면 누가 제안을 보냈는지 읽는 규칙(MatchMgr.getOfferer)이 속으므로 보내지 않는다 */
if (linkNo == 0 || content == null || "".equals(content.trim()) || MatchMgr.isMarker(content.trim())) {
	response.sendRedirect(ctx + "/care/chat.jsp?link_no=" + linkNo);
	return;
}

ChatMgr mgr = new ChatMgr();

// 당사자 확인 — 대화방에 낀 사람만 보낼 수 있다
if (!mgr.isMember(linkNo, idKey)) {
	response.sendRedirect(ctx + "/care/home.jsp");
	return;
}

// 메시지 저장, 돌보미 응답률 갱신, 상대방 알림
mgr.insertMessage(linkNo, idKey, content.trim());

// 대화방으로 복귀
response.sendRedirect(ctx + "/care/chat.jsp?link_no=" + linkNo);
%>
