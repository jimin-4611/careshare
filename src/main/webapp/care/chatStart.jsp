<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="careshare.care.CaregiverBean" %>
<%@ page import="careshare.care.CaregiverMgr" %>
<%@ page import="careshare.care.ChatMgr" %>
<%@ page import="careshare.care.MatchMgr" %>
<%
/* ════════════════════════════════════════════════════════════════
   화면 6-2 처리 · 문의하기(연결 만들기)      담당 : 케어 ②
   기능 : MAT-06
   테이블 : care_link, chat_message
   ── 요청서와 돌보미 한 쌍의 연결은 하나만 생긴다. 이미 있으면 그 대화방으로 보낸다.
   ── 한 요청서의 진행 중 연결은 최대 5개(신뢰 등급이 주의이면 3개)다.
   ── 돌보미는 보호자의 상위라 돌보미도 문의할 수 있다. 회원 유형은 보지 않고,
      "본인의 모집 중 요청서인가"(checkInquiry)가 진짜 방어다. 자기 자신에게는 문의하지 못한다.
   ════════════════════════════════════════════════════════════════ */

request.setCharacterEncoding("UTF-8");
String ctx = request.getContextPath();

String memberId = (String) session.getAttribute("idKey");
if (memberId == null) {
	/* 이 파일은 폼(POST)으로 받은 값으로 일하므로 로그인 뒤에는 돌보미 프로필로 돌아간다 (MEM-04).
	   아이디는 글자·숫자·밑줄일 때만 붙인다 */
	String bid = request.getParameter("id");
	String bno = request.getParameter("request_no");           // 고른 요청서도 그대로 이어지게 한다 (숫자만)
	String back = "/care/home.jsp";
	if (bid != null && bid.matches("[A-Za-z0-9_]+")) {
		back = "/care/caregiverProfile.jsp?id=" + bid + ((bno != null && bno.matches("[0-9]+")) ? "&request_no=" + bno : "");
	}
	response.sendRedirect(ctx + "/member/login.jsp?url=" + java.net.URLEncoder.encode(back, "UTF-8"));
	return;
}

String cgvId = request.getParameter("id");
int requestNo = 0;
try { requestNo = Integer.parseInt(request.getParameter("request_no")); } catch (Exception e) {}
if (cgvId == null || "".equals(cgvId) || requestNo == 0) {
	response.sendRedirect(ctx + "/care/home.jsp");
	return;
}
String profile = ctx + "/care/caregiverProfile.jsp?id=" + java.net.URLEncoder.encode(cgvId, "UTF-8");

if (cgvId.equals(memberId)) {                                // 자기 프로필에 자기가 문의하는 것 방지
	response.sendRedirect(ctx + "/care/caregiverMypage.jsp");
	return;
}

// 문의를 받을 수 있는 돌보미인지 — 승인되고 활동 중이어야 한다
CaregiverMgr cMgr = new CaregiverMgr();
CaregiverBean cgv = cMgr.getCaregiver(cgvId);
if (cgv == null || !"APPROVED".equals(cgv.getApproveStatus()) || !"Y".equals(cgv.getActiveYn())) {
	response.sendRedirect(ctx + "/care/home.jsp");
	return;
}

ChatMgr mgr = new ChatMgr();

// 이미 이어진 사이면 새로 만들지 않고 그 대화방으로 간다
int linkNo = mgr.getLinkNo(requestNo, cgvId);
if (linkNo == 0) {
	int ck = mgr.checkInquiry(requestNo, memberId);          // 0 가능 / 1 내 요청서 아님·모집 중 아님 / 2 한도 초과
	if (ck != 0) {
		response.sendRedirect(profile + "&err=ask" + ck);
		return;
	}
	mgr.insertLink(requestNo, cgvId, "USER");
	linkNo = mgr.getLinkNo(requestNo, cgvId);
	if (linkNo == 0) {                                       // 저장이 안 됐다
		response.sendRedirect(profile + "&err=ask3");
		return;
	}
}

// 처음 남길 말이 있으면 첫 메시지로 저장한다
String content = request.getParameter("content");
if (content != null && !"".equals(content.trim()) && !MatchMgr.isMarker(content.trim())) {   // 안내 메시지 표식은 흉내 낼 수 없다
	mgr.insertMessage(linkNo, memberId, content.trim());
}

response.sendRedirect(ctx + "/care/chat.jsp?link_no=" + linkNo);
%>
