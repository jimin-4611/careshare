<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="careshare.care.CareLinkBean" %>
<%@ page import="careshare.care.ChatMgr" %>
<%@ page import="careshare.care.MatchMgr" %>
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

// 당사자 확인 — 대화방에 낀 사람만 보낼 수 있다
if (linkNo == 0 || !mgr.isMember(linkNo, idKey)) {
	response.sendRedirect(ctx + "/care/chatList.jsp");
	return;
}

/* "[제안]" · "[돌봄 요청]" 글머리는 제안·요청을 보낼 때 시스템이 남기는 안내 메시지의 표식이다.
   사용자가 흉내 내면 누가 제안을 보냈는지 읽는 규칙(MatchMgr.getOfferer)이 속으므로 보내지 않는다 */
if (content.length() == 0 || content.length() > 1000 || MatchMgr.isMarker(content)) {
	response.sendRedirect(back);
	return;
}
if (mgr.isRoomEnded(linkNo)) {                                    // 종료된 대화에는 보낼 수 없다
	response.sendRedirect(back + "&err=ended");
	return;
}
CareLinkBean link = mgr.getLink(linkNo, idKey);
if (link != null && !MatchMgr.isDisclosed(link.getStatus(), link.getRequestStatus()) && MatchMgr.hasContact(content)) {
	response.sendRedirect(back + "&err=contact");                 // 확정 전에는 연락처를 주고받을 수 없다
	return;
}

mgr.insertMessage(linkNo, idKey, content);
response.sendRedirect(back);
%>
