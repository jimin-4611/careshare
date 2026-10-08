<%@ page contentType="application/json; charset=UTF-8" trimDirectiveWhitespaces="true" %>
<%@ page import="java.io.File" %>
<%@ page import="java.nio.file.Files" %>
<%@ page import="java.nio.file.StandardCopyOption" %>
<%@ page import="java.util.Vector" %>
<%@ page import="com.oreilly.servlet.MultipartRequest" %>
<%@ page import="com.oreilly.servlet.multipart.DefaultFileRenamePolicy" %>
<%@ page import="careshare.care.ChatMessageBean" %>
<%@ page import="careshare.care.ChatMgr" %>
<%@ page import="careshare.common.UploadPath" %>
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
/* 화면 7 처리 · 대화방 파일 첨부 (MAT-06)   담당 : 케어 ②
   대화방의 클립 버튼이 파일 한 개를 multipart 로 보낸다(link_no, file). 결과는 JSON 한 덩어리 — 화면을 다시 불러오지 않는다.
   ── 그 대화방의 당사자인지 · 종료된 대화가 아닌지 · 파일 이름이 괜찮은지는 글 메시지와 같은 검사(ChatMgr.checkSend)를 쓴다.
   ── 그림 · PDF · 문서(jpg png gif webp pdf doc docx hwp hwpx xls xlsx ppt pptx txt) 만, 파일 하나 5MB 까지.
   ── 파일은 웹으로 직접 열리지 않는 폴더(UploadPath.CHAT)에 안전한 이름(아이디_시간_번호.확장자)으로 저장하고,
      upload_file 에는 use_kind = CHAT, target_no = 메시지 번호로 남긴다. 받는 길은 ChatFileServlet(당사자만).
   ── 오류 : login · perm · ended · empty · contact · long · type(종류) · big(크기) · save(저장 실패) */
request.setCharacterEncoding("UTF-8");
String myId = (String) session.getAttribute("idKey");
if (myId == null) { out.print("{\"ok\":false,\"err\":\"login\"}"); return; }

String tempDir = UploadPath.ROOT + "/temp";
new File(tempDir).mkdirs();
new File(UploadPath.CHAT).mkdirs();

MultipartRequest multi = null;
try {
	multi = new MultipartRequest(request, tempDir, UploadPath.MAX_SIZE + 1024 * 1024, "UTF-8", new DefaultFileRenamePolicy());
} catch (Exception e) {
	out.print("{\"ok\":false,\"err\":\"big\"}");                 // 요청이 너무 크면 여기서 막힌다
	return;
}

File tmp = multi.getFile("file");
try {
	int linkNo = 0;
	try { linkNo = Integer.parseInt(multi.getParameter("link_no")); } catch (Exception e) {}
	if (tmp == null) { out.print("{\"ok\":false,\"err\":\"empty\"}"); return; }

	// 보여 줄 파일 이름 — 경로 글자와 제어 문자를 지우고 100자로 줄인다 (확장자는 남긴다)
	String origin = multi.getOriginalFileName("file");
	origin = (origin == null) ? "" : origin.replaceAll("[\\\\/:*?\"<>|\\p{Cntrl}]", "_").trim();
	String ext = UploadPath.ext(origin);
	if (origin.length() > 100) origin = origin.substring(0, 100 - ext.length() - 1) + "." + ext;

	if (!UploadPath.isChatExt(origin))              { out.print("{\"ok\":false,\"err\":\"type\"}"); return; }
	if (tmp.length() == 0 || tmp.length() > UploadPath.MAX_SIZE) { out.print("{\"ok\":false,\"err\":\"big\"}"); return; }

	ChatMgr mgr = new ChatMgr();
	String bad = mgr.checkSend(linkNo, myId, ChatMgr.MARK_FILE + origin);        // 당사자 · 종료 · 파일 이름의 연락처
	if (bad != null) { out.print("{\"ok\":false,\"err\":\"" + bad + "\"}"); return; }

	String saved = myId + "_" + System.currentTimeMillis() + "_" + (int) (Math.random() * 10000) + "." + ext;
	File dest = new File(UploadPath.CHAT, saved);
	Files.move(tmp.toPath(), dest.toPath(), StandardCopyOption.REPLACE_EXISTING);

	int msgNo = mgr.insertFileMessage(linkNo, myId, origin, saved, dest.length());
	if (msgNo == 0) {
		dest.delete();
		out.print("{\"ok\":false,\"err\":\"save\"}");
		return;
	}

	String date = "", time = "";
	int fileNo = 0, size = 0;
	String name = origin;
	for (ChatMessageBean m : mgr.listNewMessage(linkNo, msgNo - 1)) {
		if (m.getMsgNo() == msgNo) {
			if (m.getRegDate() != null && m.getRegDate().length() >= 16) { date = m.getRegDate().substring(0, 10); time = m.getRegDate().substring(11, 16); }
			fileNo = m.getFileNo();
			size = m.getFileSize();
			if (m.getFileName() != null) name = m.getFileName();
		}
	}
	out.print("{\"ok\":true,\"msg_no\":" + msgNo + ",\"date\":\"" + jq(date) + "\",\"time\":\"" + jq(time) + "\""
	        + ",\"file_no\":" + fileNo + ",\"file_name\":\"" + jq(name) + "\",\"file_size\":" + size + "}");
} finally {
	if (tmp != null && tmp.exists()) tmp.delete();                  // 옮기지 못한 임시 파일은 지운다
}
%>
