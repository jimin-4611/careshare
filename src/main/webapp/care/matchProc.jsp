<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="careshare.care.CareLinkBean" %>
<%@ page import="careshare.care.CareRequestBean" %>
<%@ page import="careshare.care.MatchMgr" %>
<%
/* ════════════════════════════════════════════════════════════════
   화면 8 처리 · 매칭 상태 변경 (수락/거절/취소/완료)  담당 : 케어 ②
   기능 : MAT-09, MAT-10, MAT-11, MAT-12
   테이블 : care_link, care_request, caregiver_option
   ── 처리 파일이라 화면을 내보내지 않는다. 결과는 sendRedirect 로 알려 주고,
      돌아간 화면(chat.jsp · matchDetail.jsp)이 msg(성공) · err(실패) 코드를 읽어 안내한다.
   ── Mgr 는 실패해도 예외를 밖으로 던지지 않으므로, 처리한 뒤 상태를 다시 읽어 정말 바뀌었는지 본다.
   ── 수락은 ver(수락하려는 사람이 본 제안의 버전)을 함께 받는다. 돌보미가 그 사이 제안을 고쳤으면 수락하지 않는다.
   ── 취소는 계약 종료일 전까지, 완료는 계약 종료일이 지난 뒤에만 한다.
   ════════════════════════════════════════════════════════════════ */

request.setCharacterEncoding("UTF-8");
String ctx = request.getContextPath();

String idKey = (String) session.getAttribute("idKey");
if (idKey == null) {
	response.sendRedirect(ctx + "/member/login.jsp");
	return;
}

String act = request.getParameter("act");
int linkNo = 0;
int requestNo = 0;

try { linkNo = Integer.parseInt(request.getParameter("link_no")); } catch (Exception e) {}
try { requestNo = Integer.parseInt(request.getParameter("request_no")); } catch (Exception e) {}

MatchMgr mgr = new MatchMgr();

if ("accept".equals(act) || "reject".equals(act)) {
	// 1) 제안 수락·거절 (MAT-09, MAT-10) — 대화방 연결 번호로 일한다
	if (linkNo == 0 || !mgr.isMember(linkNo, idKey)) {
		response.sendRedirect(ctx + "/care/home.jsp");
		return;
	}
	boolean accept = "accept".equals(act);
	String ver = request.getParameter("ver");
	boolean changed = false;
	boolean cgvOk = true;     // 돌보미가 지금 확정될 수 있는 상태인지 (쉬는 중·정지·탈퇴·제한 등급이면 수락할 수 없다)
	if (accept) {
		CareLinkBean cur = mgr.getLink(linkNo);
		changed = ver != null && cur != null && "OFFERED".equals(cur.getStatus()) && !ver.equals(MatchMgr.offerVersion(cur));
		if (!changed) {
			cgvOk = mgr.isCaregiverConfirmable(linkNo);
			if (cgvOk) mgr.acceptOffer(linkNo, idKey, ver);
		}
	} else {
		mgr.rejectOffer(linkNo, idKey);
	}

	CareLinkBean after = mgr.getLink(linkNo);
	String want = accept ? "ACCEPTED" : "REJECTED";
	boolean done = after != null && want.equals(after.getStatus());
	if (accept) {
		response.sendRedirect(ctx + (done ? "/care/matchDetail.jsp?link_no=" + linkNo + "&msg=accepted"
		                                  : "/care/chat.jsp?link_no=" + linkNo + (changed ? "&err=changed" : !cgvOk ? "&err=cgv" : "&err=accept")));
	} else {
		response.sendRedirect(ctx + "/care/chat.jsp?link_no=" + linkNo + (done ? "&msg=rejected" : "&err=reject"));
	}

} else if ("end".equals(act)) {
	// 1-2) 수락 전의 대화·제안 끝내기 — 문의 종료 · 제안(돌봄 요청) 철회. 두 사람 누구나 할 수 있고 신뢰 등급에는 영향이 없다.
	//      수락된 뒤의 거절은 아래의 "확정 뒤 취소" 이고, 먼저 취소하는 쪽이 패널티를 받는다.
	if (linkNo == 0 || !mgr.isMember(linkNo, idKey)) {
		response.sendRedirect(ctx + "/care/home.jsp");
		return;
	}
	boolean ended = mgr.endLink(linkNo, idKey);
	response.sendRedirect(ctx + "/care/chat.jsp?link_no=" + linkNo + (ended ? "&msg=ended" : "&err=end"));

} else if ("cancel".equals(act) || "done".equals(act)) {
	// 2) 확정 뒤 취소(MAT-11) · 돌봄 완료(MAT-12) — 요청서 번호로 일한다
	if (requestNo == 0 && linkNo > 0 && mgr.isMember(linkNo, idKey)) {   // 매칭 상세는 연결 번호만 보낸다
		CareLinkBean lk = mgr.getLink(linkNo);
		if (lk != null) requestNo = lk.getRequestNo();
	}
	if (requestNo == 0) {
		response.sendRedirect(ctx + "/care/home.jsp");
		return;
	}
	int back = mgr.getMatchLinkNo(requestNo, idKey);              // 당사자인지도 함께 확인된다
	if (back == 0) {
		response.sendRedirect(ctx + "/care/home.jsp");
		return;
	}
	String backUrl = ctx + "/care/matchDetail.jsp?link_no=" + back;

	if ("cancel".equals(act)) {
		String reason = request.getParameter("cancel_reason");
		if (reason == null || "".equals(reason.trim())) {
			response.sendRedirect(backUrl + "&err=reason");
			return;
		}
		if (reason.trim().length() > 200) reason = reason.trim().substring(0, 200);
		if (!mgr.canCancel(requestNo)) {                             // 계약 종료일이 지났으면 취소가 아니라 완료로 마무리한다
			response.sendRedirect(backUrl + "&err=cancelLate");
			return;
		}
		mgr.cancelMatch(requestNo, idKey, reason.trim());
		CareRequestBean q = mgr.getRequest(requestNo);
		response.sendRedirect(backUrl + (q != null && "CANCELED".equals(q.getStatus()) ? "&msg=cancel" : "&err=cancel"));
	} else {
		if (!mgr.canComplete(requestNo)) {                           // 돌봄 기간(계약 종료일)이 지난 뒤에만 완료할 수 있다
			response.sendRedirect(backUrl + "&err=doneEarly");
			return;
		}
		mgr.completeCare(requestNo, idKey);
		CareRequestBean q = mgr.getRequest(requestNo);
		response.sendRedirect(backUrl + (q != null && "DONE".equals(q.getStatus()) ? "&msg=done" : "&err=done"));
	}

} else {
	response.sendRedirect(ctx + "/care/home.jsp");
}
%>
