<%@ page contentType="application/json; charset=UTF-8" trimDirectiveWhitespaces="true" %>
<%@ page import="careshare.common.*" %>
<%!
	/* 돌려줄 JSON 한 줄. 문구 안의 따옴표와 역슬래시가 JSON 을 깨지 않게 바꾼다 */
	static String res(boolean ok, String msg) {
		String m = (msg == null) ? "" : msg.replace("\\", "\\\\").replace("\"", "\\\"");
		return "{\"ok\":" + ok + ",\"msg\":\"" + m + "\"}";
	}
	/* 로그인이 풀린 경우. 화면이 이 값을 보고 로그인 화면으로 보낸다 */
	static String resLogin() {
		return "{\"ok\":false,\"login\":true,\"msg\":\"로그인이 풀렸습니다. 다시 로그인해 주세요.\"}";
	}
%>
<%
/* ════════════════════════════════════════════════════════════════
   화면 안내 문구 저장 (관리자)      담당 : 케어 ① (팀장)
   테이블 : site_text

   ★ 화면이 없는 처리 파일이다. 관리자가 화면 위의 연필로 문구를 고치면
     bottom.jsp 의 스크립트가 여기로 보내고(fetch), 결과를 JSON 한 줄로 받는다.
     받은 결과로 화면의 문구를 바로 바꾸므로 화면을 다시 열지 않는다.
   ★ 관리자인지 여기서 다시 본다. 연필은 관리자에게만 보이지만
     주소로 직접 보낼 수 있기 때문이다.
   보내는 값 : key(문구 이름) · page(화면) · content(새 문구) · multi(여러 줄 Y/N, 표에 없던 문구일 때만 쓴다)
   ════════════════════════════════════════════════════════════════ */
String adminId = (String) session.getAttribute("idKey");
/* 로그인이 풀린 것과 관리자가 아닌 것을 나눠 알린다 (10월 6일 수정).
   개발 중에는 자바 파일이 바뀌면 톰캣이 프로그램을 다시 올리면서 로그인이 풀린다.
   그때 "관리자만 고칠 수 있습니다" 라고 하면 관리자로 보이는 화면과 맞지 않아 헷갈린다. */
if (adminId == null) {
	out.print(resLogin());
	return;
}
if (!"ADMIN".equals(session.getAttribute("typeKey"))) {
	out.print(res(false, "관리자만 문구를 고칠 수 있습니다."));
	return;
}
if (!"POST".equalsIgnoreCase(request.getMethod())) {
	out.print(res(false, "잘못된 요청입니다."));
	return;
}

String key     = request.getParameter("key");
String pageKey = request.getParameter("page");
String content = request.getParameter("content");

/* 문구 이름과 화면 이름은 정해 둔 모양만 받는다 (예 care.home.need.title · care/home) */
if (key == null || !key.matches("[a-z0-9._]{1,50}")
 || pageKey == null || !pageKey.matches("[a-z0-9/_]{1,30}")) {
	out.print(res(false, "고칠 문구를 찾지 못했습니다."));
	return;
}

SiteTextMgr mgr = new SiteTextMgr();
SiteTextBean old = mgr.getText(key);
/* 이미 등록된 문구는 원래 속한 화면에서만 고친다.
   DB 에 아직 없는 문구를 PageText 화면에서 처음 채우는 기존 기능은 그대로 둔다. */
if (old != null && !pageKey.equals(old.getPageKey())) {
	out.print(res(false, "고칠 문구를 찾지 못했습니다."));
	return;
}
/* 여러 줄 문구인지는 표의 값을 따른다. 표에 없던 문구만 화면이 보낸 값(multi)을 쓴다 */
boolean multi = (old != null) ? "Y".equals(old.getMultiYn()) : "Y".equals(request.getParameter("multi"));

/* 줄바꿈을 하나로 맞추고 앞뒤 빈칸을 뗀다. 한 줄 문구는 줄바꿈을 빈칸으로 바꾼다 */
content = (content == null) ? "" : content.replace("\r\n", "\n").replace("\r", "\n").trim();
if (!multi) content = content.replace("\n", " ");
if (content.length() == 0) {
	out.print(res(false, "문구를 비울 수는 없습니다."));
	return;
}
if (content.length() > 500) {
	out.print(res(false, "문구는 500자까지 적을 수 있습니다."));
	return;
}

if (old == null) {
	/* 화면에는 이름이 있는데 표에 줄이 없던 문구 — 새로 넣는다 */
	SiteTextBean bean = new SiteTextBean();
	bean.setTextKey(key);
	bean.setPageKey(pageKey);
	bean.setLabel(key);
	bean.setContent(content);
	bean.setMultiYn(multi ? "Y" : "N");
	bean.setUpdId(adminId);
	mgr.insertText(bean);
} else {
	mgr.updateText(key, content, adminId);
}

/* 정말 저장됐는지 다시 읽어 본다. Mgr 는 실패해도 알려 주지 않는다 */
SiteTextBean now = mgr.getText(key);
if (now == null || !content.equals(now.getContent())) {
	out.print(res(false, "저장하지 못했습니다. 잠시 뒤 다시 눌러 주세요."));
	return;
}
out.print(res(true, "문구를 고쳤습니다."));
%>
