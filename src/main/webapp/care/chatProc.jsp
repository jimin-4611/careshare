<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="careshare.care.ChatMgr" %>
<%
/* ════════════════════════════════════════════════════════════════
   화면 7 처리 · 대화 메시지 전송      담당 : 케어 ②
   기능 : MAT-06
   테이블 : chat_message, care_link
   ════════════════════════════════════════════════════════════════ */

request.setCharacterEncoding("UTF-8");

String idKey = (String) session.getAttribute("idKey");
if (idKey == null) {
	response.sendRedirect(request.getContextPath() + "/member/login.jsp");
	return;
}

int linkNo = 0;
try {
	linkNo = Integer.parseInt(request.getParameter("link_no"));
} catch (Exception e) {}

String content = request.getParameter("content");

if (linkNo == 0 || content == null || "".equals(content.trim())) {
	response.sendRedirect(request.getContextPath() + "/care/chat.jsp?link_no=" + linkNo);
	return;
}

ChatMgr mgr = new ChatMgr();

// 당사자 확인
if (!mgr.isMember(linkNo, idKey)) {
	out.println("<script>");
	out.println("alert('대화에 참여할 권한이 없습니다.');");
	out.println("history.back();");
	out.println("</script>");
	return;
}

// 메시지 저장 및 돌보미 응답률 자동 갱신
mgr.insertMessage(linkNo, idKey, content.trim());

// 대화방으로 복귀
response.sendRedirect(request.getContextPath() + "/care/chat.jsp?link_no=" + linkNo);
%>