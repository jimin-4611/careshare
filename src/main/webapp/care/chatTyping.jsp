<%@ page contentType="application/json; charset=UTF-8" trimDirectiveWhitespaces="true" %>
<%@ page import="careshare.care.ChatMgr" %>
<%
/* 화면 7 · "입력 중" 알림 (MAT-16)   담당 : 케어 ②
   대화방에서 글을 치는 동안 2초마다 부른다. 글 내용은 받지 않고, "지금 치고 있다" 는 사실만 서버 메모리에 4초 동안 둔다.
   act=stop 이면 기록을 지운다 (입력칸을 비웠을 때). 상대는 chatPoll.jsp 의 typing 으로 본다.
   대화방에 낀 사람만, 끝나지 않은 대화에서만 기록한다. */
request.setCharacterEncoding("UTF-8");
String myId = (String) session.getAttribute("idKey");
int linkNo = 0;
try { linkNo = Integer.parseInt(request.getParameter("link_no")); } catch (Exception e) {}

ChatMgr mgr = new ChatMgr();
if (myId == null || linkNo == 0 || !mgr.isMember(linkNo, myId)) {
	out.print("{\"ok\":false}");
	return;
}
if ("stop".equals(request.getParameter("act"))) {
	ChatMgr.clearTyping(linkNo, myId);
} else if (!mgr.isRoomEnded(linkNo)) {
	ChatMgr.markTyping(linkNo, myId);
}
out.print("{\"ok\":true}");
%>
