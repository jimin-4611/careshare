<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="careshare.common.*" %>
<%
/* ════════════════════════════════════════════════════════════════
   돌봄 프로필 · 관심 태그 저장      담당 : 케어 ① (팀장)
   기능 : MEM-06, MYP-08 / 테이블 : member, member_option
   마이페이지(화면 22)의 "돌봄 프로필" 칸에서 부른다.

   저장한 값은 커뮤니티 홈의 맞춤 글(CMU-01)과
   돌봄 찾기 홈의 맞춤 돌보미 추천(MAT-15)에 바로 쓰인다.
   ════════════════════════════════════════════════════════════════ */

String loginId = (String) session.getAttribute("idKey");
if (loginId == null) {
	response.sendRedirect(request.getContextPath() + "/member/login.jsp");
	return;
}

MemberMgr mgr = new MemberMgr();

/* 1) 돌봄 대상 — 보호자는 한 분 이상 골라야 한다 (회원가입과 같은 규칙, 10월 8일 추가) */
if ("USER".equals(session.getAttribute("typeKey"))) {
	boolean anyTarget = false;
	String[] targets = request.getParameterValues("target");
	if (targets != null) {
		for (String t : targets) {
			if ("SENIOR".equals(t) || "DISABLED".equals(t) || "INFANT".equals(t) || "ETC".equals(t)) anyTarget = true;
		}
	}
	if (!anyTarget) {
		response.sendRedirect(request.getContextPath() + "/mypage/index.jsp?tab=profile&msg=p2");
		return;
	}
}
mgr.saveTarget(loginId, request.getParameterValues("target"), request.getParameter("target_etc"));

/* 2) 활동 지역 — 부산 안의 구·군만 받는다 */
String gu = request.getParameter("gu");
String[] GU = { "강서구", "금정구", "기장군", "남구", "동구", "동래구", "부산진구", "북구",
                "사상구", "사하구", "서구", "수영구", "연제구", "영도구", "중구", "해운대구" };
for (int i = 0; i < GU.length; i++) {
	if (GU[i].equals(gu)) {
		mgr.updateGu(loginId, gu);
		session.setAttribute("guKey", gu);      // 헤더와 용품 찾기가 읽는 값도 같이 바꾼다
		break;
	}
}

/* 3) 관심 태그 — 최대 3개는 saveInterestTag 가 지킨다 */
mgr.saveInterestTag(loginId, request.getParameterValues("tag"), request.getParameterValues("tag_alarm"));

response.sendRedirect(request.getContextPath() + "/mypage/index.jsp?tab=profile&msg=p1");
%>
