<%@ page contentType="application/json; charset=UTF-8" trimDirectiveWhitespaces="true" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.care.CareLinkBean" %>
<%@ page import="careshare.care.ChatMgr" %>
<%!
	static String jq(String s) {
		if (s == null) return "";
		StringBuilder b = new StringBuilder();
		for (int i = 0; i < s.length(); i++) {
			char c = s.charAt(i);
			if (c == '"' || c == '\\') b.append('\\').append(c);
			else if (c == '\n') b.append("\\n");
			else if (c == '\r') b.append("\\r");
			else if (c == '\t') b.append("\\t");
			else if (c < 0x20 || c == '<' || c == '>' || c == '&' || c == 0x2028 || c == 0x2029) b.append(String.format("\\u%04x", (int) c));
			else b.append(c);
		}
		return b.toString();
	}
%>
<%
/* 모든 화면 오른쪽 아래의 채팅 말풍선(inc/chatdock.jsp)이 5초마다 부른다.   담당 : 케어 ②
   안 읽은 메시지 총 개수와, 진행 중인 대화방(마지막 메시지가 최근인 순 8개)의 이름·마지막 메시지·안 읽은 수를 JSON 으로 돌려준다.
     total  안 읽은 메시지 총 개수 (진행 중인 대화만. 종료된 대화는 세지 않는다)
     rooms  대화방 목록 — no(연결 번호) · name(확정 전이면 가려진 이름) · role(상대 역할) · last · when · unread
     has    진행 중인 대화방이 하나라도 있는지 (말풍선을 보일지 정한다)
   이름 가리기·안 읽은 수 세는 규칙은 대화방 목록(chatList.jsp)과 같은 ChatMgr 를 쓴다. */
String myId = (String) session.getAttribute("idKey");
String myType = (String) session.getAttribute("typeKey");
if (myId == null || (!"USER".equals(myType) && !"CAREGIVER".equals(myType))) {
	out.print("{\"total\":0,\"rooms\":[],\"has\":false}");
	return;
}

ChatMgr mgr = new ChatMgr();
boolean isCgv = "CAREGIVER".equals(myType);

// 보호자로서의 대화 + (돌보미 회원이면) 돌보미로서의 대화를 합친다
Vector<CareLinkBean> all = new Vector<CareLinkBean>();
Vector<String> roleOf = new Vector<String>();
int total = mgr.countUnreadMessage(myId, "GUARD");
for (CareLinkBean b : mgr.listRoom(myId, "GUARD", "ACTIVE", "new", 0, 8)) { all.add(b); roleOf.add("돌보미"); }
if (isCgv) {
	total += mgr.countUnreadMessage(myId, "CARE");
	for (CareLinkBean b : mgr.listRoom(myId, "CARE", "ACTIVE", "new", 0, 8)) { all.add(b); roleOf.add("보호자"); }
}

// 마지막 메시지가 최근인 순으로 8개 (날짜 문자열이 "2026-10-08 13:20:11" 꼴이라 글자 비교가 시간 순이다)
Integer[] idx = new Integer[all.size()];
for (int i = 0; i < idx.length; i++) idx[i] = i;
final Vector<CareLinkBean> fAll = all;
Arrays.sort(idx, new Comparator<Integer>() {
	public int compare(Integer x, Integer y) {
		String a = fAll.get(x).getLastDate(), b = fAll.get(y).getLastDate();
		return (b == null ? "" : b).compareTo(a == null ? "" : a);
	}
});

String today = java.time.LocalDate.now().toString();
StringBuilder json = new StringBuilder();
json.append("{\"total\":").append(total).append(",\"rooms\":[");
int n = Math.min(8, idx.length);
for (int k = 0; k < n; k++) {
	CareLinkBean l = all.get(idx[k]);
	String last = l.getLastMsg() == null ? "" : l.getLastMsg().replace("\r", " ").replace("\n", " ");
	if (last.length() > 40) last = last.substring(0, 40) + "…";
	String dt = l.getLastDate();
	String when = (dt == null || dt.length() < 16) ? "" : (dt.substring(0, 10).equals(today) ? dt.substring(11, 16) : dt.substring(5, 10));
	if (k > 0) json.append(",");
	json.append("{\"no\":").append(l.getLinkNo())
	    .append(",\"name\":\"").append(jq(l.getCaregiverName())).append("\"")
	    .append(",\"role\":\"").append(roleOf.get(idx[k])).append("\"")
	    .append(",\"last\":\"").append(jq(last)).append("\"")
	    .append(",\"when\":\"").append(jq(when)).append("\"")
	    .append(",\"unread\":").append(l.getUnreadCount()).append("}");
}
json.append("],\"has\":").append(idx.length > 0).append("}");
out.print(json);
%>
