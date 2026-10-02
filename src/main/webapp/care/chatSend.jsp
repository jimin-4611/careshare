<%@ page contentType="application/json; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.care.*" %>
<%!
	/* JSON 문자열 이스케이프 — 따옴표·역슬래시·줄바꿈·제어 문자 */
	static String jq(String s) {
		if (s == null) return "";
		StringBuilder sb = new StringBuilder();
		for (int i = 0; i < s.length(); i++) {
			char c = s.charAt(i);
			if (c == '"') sb.append("\\\"");
			else if (c == '\\') sb.append("\\\\");
			else if (c == '\n') sb.append("\\n");
			else if (c == '\r') sb.append("\\r");
			else if (c == '\t') sb.append("\\t");
			else if (c < 0x20) sb.append(String.format("\\u%04x", (int) c));
			else sb.append(c);
		}
		return sb.toString();
	}
%>
<%
/* ════════════════════════════════════════════════════════════════
   화면 7 처리 · 메시지 전송 (새로고침 없이 보내는 용)      담당 : 케어 ②
   기능 : MAT-06
   테이블 : chat_message, care_link
   ── 대화방이 화면을 다시 불러오지 않고(스크롤이 위로 올라가지 않게) 메시지를 보내는 데 쓴다.
      그래서 다른 처리 파일과 달리 sendRedirect 대신 JSON 으로 결과를 돌려준다 (chatPoll.jsp 와 같은 예외).
   ── 서버에서 다시 검사한다 : 대화에 낀 사람인지 · 종료된 대화인지 · 안내 메시지 글머리를 흉내 내는지 ·
      확정 전에 연락처를 보내는지. 화면 검사는 건너뛸 수 있기 때문이다.
   ════════════════════════════════════════════════════════════════ */

request.setCharacterEncoding("UTF-8");
String myId = (String) session.getAttribute("idKey");
if (myId == null) { out.print("{\"ok\":false,\"err\":\"login\"}"); return; }

int linkNo = 0;
try { linkNo = Integer.parseInt(request.getParameter("link_no")); } catch (Exception e) {}
String content = request.getParameter("content");
content = (content == null) ? "" : content.trim();

ChatMgr mgr = new ChatMgr();
if (linkNo == 0 || !mgr.isMember(linkNo, myId)) { out.print("{\"ok\":false,\"err\":\"perm\"}"); return; }
if (content.length() == 0)                       { out.print("{\"ok\":false,\"err\":\"empty\"}"); return; }
if (content.length() > 1000)                     { out.print("{\"ok\":false,\"err\":\"long\"}"); return; }
if (MatchMgr.isMarker(content))                  { out.print("{\"ok\":false,\"err\":\"marker\"}"); return; }
if (mgr.isRoomEnded(linkNo))                     { out.print("{\"ok\":false,\"err\":\"ended\"}"); return; }

CareLinkBean link = mgr.getLink(linkNo, myId);
if (link == null)                                { out.print("{\"ok\":false,\"err\":\"perm\"}"); return; }
if (!MatchMgr.isDisclosed(link.getStatus(), link.getRequestStatus()) && MatchMgr.hasContact(content)) {
	out.print("{\"ok\":false,\"err\":\"contact\"}");
	return;
}

mgr.insertMessage(linkNo, myId, content);

int no = mgr.lastMsgNoBy(linkNo, myId);
String date = "", time = "";
for (ChatMessageBean m : mgr.listNewMessage(linkNo, no - 1)) {
	if (m.getMsgNo() == no && m.getRegDate() != null && m.getRegDate().length() >= 16) {
		date = m.getRegDate().substring(0, 10);
		time = m.getRegDate().substring(11, 16);
	}
}
out.print("{\"ok\":true,\"msg_no\":" + no + ",\"date\":\"" + jq(date) + "\",\"time\":\"" + jq(time) + "\"}");
%>
