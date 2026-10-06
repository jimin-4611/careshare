<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.Vector" %>
<%@ page import="careshare.care.CaregiverBean" %>
<%@ page import="careshare.care.CaregiverMgr" %>
<%@ page import="careshare.care.RecommendMgr" %>
<%
/* ════════════════════════════════════════════════════════════════
   화면 9-1 처리 · 활동 상태 바꾸기(쉬어가기 ↔ 활동 재개)      담당 : 케어 ②
   기능 : CGV-05
   테이블 : caregiver, recommend
   ── st = REST(쉬어가기, active_yn='N') / ACTIVE(활동 재개, active_yn='Y')
   ── 승인된 본인만 바꿀 수 있다. 상태가 바뀌면 관련 요청서의 추천을 다시 계산한다.
   ════════════════════════════════════════════════════════════════ */

request.setCharacterEncoding("UTF-8");
String back = request.getContextPath() + "/care/caregiverMypage.jsp";

String memberId = (String) session.getAttribute("idKey");
if (memberId == null) {
	response.sendRedirect(request.getContextPath() + "/member/login.jsp");
	return;
}
if (!"CAREGIVER".equals((String) session.getAttribute("typeKey"))) {
	response.sendRedirect(request.getContextPath() + "/index.jsp");
	return;
}

String st = request.getParameter("st");
if (!"REST".equals(st) && !"ACTIVE".equals(st)) {
	response.sendRedirect(back);
	return;
}

CaregiverMgr mgr = new CaregiverMgr();
CaregiverBean me = mgr.getCaregiver(memberId);
if (me == null || !"APPROVED".equals(me.getApproveStatus())) {    // 승인 전에는 바꿀 상태가 없다
	response.sendRedirect(back);
	return;
}

String active = "ACTIVE".equals(st) ? "Y" : "N";
if (!active.equals(me.getActiveYn())) {
	mgr.updateActiveStatus(memberId, active);

	/* 쉬면 추천에서 빠지고, 다시 시작하면 조건이 맞는 요청서에 들어간다 */
	RecommendMgr rec = new RecommendMgr();
	Vector<Integer> nos = mgr.listRecalcRequestNo(memberId);
	for (int i = 0; i < nos.size(); i++) rec.makeRecommend(nos.get(i).intValue());
}

/* 열린 요청서 목록(requestList.jsp)에서 제안하기를 누르다 바꾼 경우는 그 목록으로 돌아간다 */
String ret = request.getParameter("url");
if (ret != null && ret.startsWith("/care/requestList.jsp")
        && (ret.length() == 21 || ret.charAt(21) == '?')
        && ret.indexOf('\r') < 0 && ret.indexOf('\n') < 0) {
	response.sendRedirect(request.getContextPath() + ret);
	return;
}

response.sendRedirect(back + "?msg=" + ("Y".equals(active) ? "active" : "rest"));
%>
