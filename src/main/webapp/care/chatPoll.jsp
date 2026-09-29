<%@ page contentType="application/json; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.care.*" %>
<%
String myId = (String) session.getAttribute("idKey");
int linkNo = 0;
int lastNo = 0;

try {
    linkNo = Integer.parseInt(request.getParameter("link_no"));
    lastNo = Integer.parseInt(request.getParameter("last_no"));
} catch (Exception e) {}

if (myId == null || linkNo == 0) {
    out.print("[]");
    return;
}

ChatMgr mgr = new ChatMgr();
if (!mgr.isMember(linkNo, myId)) {
    out.print("[]");
    return;
}

Vector<ChatMessageBean> list = mgr.listNewMessage(linkNo, lastNo);
if (!list.isEmpty()) {
    mgr.readAll(linkNo, myId);
}

StringBuilder json = new StringBuilder();
json.append("[");
for (int i = 0; i < list.size(); i++) {
    ChatMessageBean m = list.get(i);
    String reg = m.getRegDate();
    String timeStr = (reg != null && reg.length() >= 16) ? reg.substring(11, 16) : reg;
    
    String safeContent = m.getContent()
            .replace("\\", "\\\\")
            .replace("\"", "\\\"")
            .replace("\r", "")
            .replace("\n", "\\n");

    if (i > 0) json.append(",");
    json.append("{");
    json.append("\"msg_no\":").append(m.getMsgNo()).append(",");
    json.append("\"sender_id\":\"").append(m.getSenderId()).append("\",");
    json.append("\"content\":\"").append(safeContent).append("\",");
    json.append("\"time\":\"").append(timeStr).append("\"");
    json.append("}");
}
json.append("]");

out.print(json.toString());
%>