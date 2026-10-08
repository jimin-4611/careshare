<%@ page contentType="application/json; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.care.*" %>
<%!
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
/* 화면 7 · 대화방 자동 확인 (MAT-16)   담당 : 케어 ②
   1.5초마다 대화방이 부른다. JSON 한 덩어리로 돌려준다.
     msgs        새 메시지 (last_no 보다 큰 번호)
     unread_mine 내가 보낸 메시지 중 상대가 아직 안 읽은 번호 — 말풍선 옆 "1" 을 남기고 지우는 데 쓴다
     state       연결 상태 · 요청서 상태 · 제안 버전. 달라지면 화면이 새로 고쳐서 버튼을 바꾼다
     typing      상대가 지금 글을 치고 있는지 (chatTyping.jsp 가 4초 안에 기록을 남겼는지)
     ended       종료된 대화인지
   내용은 여기서 JSON 으로만 이스케이프한다. 화면은 textContent 로 넣어서 HTML 로 해석되지 않게 한다. */
String myId = (String) session.getAttribute("idKey");
int linkNo = 0;
int lastNo = 0;
try {
	linkNo = Integer.parseInt(request.getParameter("link_no"));
	lastNo = Integer.parseInt(request.getParameter("last_no"));
} catch (Exception e) {}

ChatMgr mgr = new ChatMgr();
if (myId == null || linkNo == 0 || !mgr.isMember(linkNo, myId)) {
	out.print("{\"msgs\":[],\"unread_mine\":[],\"state\":\"\",\"ended\":true}");
	return;
}

Vector<ChatMessageBean> list = mgr.listNewMessage(linkNo, lastNo);
boolean fromPartner = false;
for (ChatMessageBean m : list) if (!m.getSenderId().equals(myId)) fromPartner = true;
if (fromPartner) mgr.readAll(linkNo, myId);                 // 열려 있는 방에서 도착한 상대 메시지는 바로 읽은 것으로 본다

StringBuilder json = new StringBuilder("{\"msgs\":[");
for (int i = 0; i < list.size(); i++) {
	ChatMessageBean m = list.get(i);
	String reg = m.getRegDate();
	String date = (reg != null && reg.length() >= 10) ? reg.substring(0, 10) : "";
	String time = (reg != null && reg.length() >= 16) ? reg.substring(11, 16) : "";
	if (i > 0) json.append(",");
	json.append("{\"msg_no\":").append(m.getMsgNo())
	    .append(",\"sender_id\":\"").append(jq(m.getSenderId())).append("\"")
	    .append(",\"content\":\"").append(jq(m.getContent())).append("\"")
	    .append(",\"date\":\"").append(jq(date)).append("\"")
	    .append(",\"time\":\"").append(jq(time)).append("\"")
	    .append(",\"file_no\":").append(m.getFileNo())
	    .append(",\"file_name\":\"").append(jq(m.getFileName())).append("\"")
	    .append(",\"file_size\":").append(m.getFileSize()).append("}");
}
json.append("],\"unread_mine\":[");
Vector<Integer> um = mgr.listUnreadMine(linkNo, myId);
for (int i = 0; i < um.size(); i++) { if (i > 0) json.append(","); json.append(um.get(i)); }

CareLinkBean link = mgr.getLink(linkNo, myId);
String state = (link == null) ? "" : link.getStatus() + "|" + link.getRequestStatus() + "|" + MatchMgr.offerVersion(link);
json.append("],\"state\":\"").append(jq(state)).append("\",\"ended\":").append(mgr.isRoomEnded(linkNo))
    .append(",\"typing\":").append(ChatMgr.isPartnerTyping(linkNo, myId)).append("}");
out.print(json.toString());
%>
