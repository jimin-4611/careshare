<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="careshare.common.*" %>
<%@ page import="careshare.care.*" %>
<%
/* ════════════════════════════════════════════════════════════════
   회원 탈퇴 처리      담당 : 케어 ① (팀장)
   기능 : MEM-07 / 테이블 : member, care_request, rental

   회원 줄을 지우지 않는다. status 를 WITHDRAWN 으로 바꿀 뿐이다.
   글과 후기를 남겨 두어야 하고, 외래키로 묶인 줄이 깨지면 안 되기 때문이다.
   화면에는 "탈퇴한 회원" 으로 나온다.
   ════════════════════════════════════════════════════════════════ */

String loginId = (String) session.getAttribute("idKey");
if (loginId == null) {
	response.sendRedirect(request.getContextPath() + "/member/login.jsp");
	return;
}

MemberMgr mgr = new MemberMgr();

/* msg 로 결과를 알려 준다
     6 = 비밀번호가 다름
     7 = 진행 중인 매칭이나 대여가 있어 탈퇴할 수 없음 (어떤 건인지는 leave.jsp 가 목록으로 보여 준다)
   (10월 6일 수정 — 전에는 7 매칭 / 8 물품으로 나눴다. 이제 막는 건을 한 목록으로 보여 주므로 7 하나로 합쳤다) */
int msg = 0;

/* 1) 정말 본인인지 비밀번호로 확인한다. 링크 한 번으로 탈퇴되면 안 된다. */
if (mgr.loginMember(loginId, request.getParameter("passwd")) != 2) {
	msg = 6;

} else {
	/* 2) 진행 중인 일이 남아 있으면 막는다. 무엇을 막는지는 MemberMgr.listWithdrawBlock 에 적어 두었다 */
	if (mgr.listWithdrawBlock(loginId).size() > 0) {
		msg = 7;
	} else {
		/* 모집 중인 요청서는 취소한다. 남겨 두면 떠난 사람의 요청서에 돌보미가 계속 제안하게 된다.
		   cancelRequest 가 대화하던 돌보미에게 "대화 종료" 알림도 남긴다. */
		RequestMgr   rMgr = new RequestMgr();
		RecommendMgr cMgr = new RecommendMgr();
		java.util.Vector<CareRequestBean> open = rMgr.listByMember(loginId, "RECRUIT");
		for (int i = 0; i < open.size(); i++) {
			rMgr.cancelRequest(open.get(i).getRequestNo(), loginId, "회원 탈퇴");
			cMgr.deleteRecommend(open.get(i).getRequestNo());
		}

		mgr.withdrawMember(loginId);
		session.invalidate();                    // 세션을 비워 로그아웃 상태로 만든다
		response.sendRedirect(request.getContextPath() + "/index.jsp?leave=1");
		return;
	}
}

response.sendRedirect(request.getContextPath() + "/member/leave.jsp?msg=" + msg);
%>
