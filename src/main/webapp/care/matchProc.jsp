<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="careshare.care.MatchMgr" %>
<%
/* ════════════════════════════════════════════════════════════════
   화면 8 처리 · 매칭 상태 변경 (수락/거절/취소/완료)  담당 : 케어 ②
   기능 : MAT-09, MAT-10, MAT-11, MAT-12
   테이블 : care_link, care_request, caregiver_option
   ════════════════════════════════════════════════════════════════ */

request.setCharacterEncoding("UTF-8");

String idKey = (String) session.getAttribute("idKey");
if (idKey == null) {
	response.sendRedirect(request.getContextPath() + "/member/login.jsp");
	return;
}

String act = request.getParameter("act");
int linkNo = 0;
int requestNo = 0;

try { linkNo = Integer.parseInt(request.getParameter("link_no")); } catch (Exception e) {}
try { requestNo = Integer.parseInt(request.getParameter("request_no")); } catch (Exception e) {}

MatchMgr mgr = new MatchMgr();

if ("accept".equals(act)) {
	// 1) 제안 수락 (MAT-09, MAT-10)
	if (linkNo == 0) {
		out.println("<script>alert('유효하지 않은 요청입니다.'); history.back();</script>");
		return;
	}
	mgr.acceptOffer(linkNo, idKey);
	out.println("<script>");
	out.println("alert('제안을 수락하여 매칭이 확정되었습니다.');");
	out.println("location.href='" + request.getContextPath() + "/care/matchDetail.jsp?link_no=" + linkNo + "';");
	out.println("</script>");

} else if ("reject".equals(act)) {
	// 2) 제안 거절 (MAT-09)
	if (linkNo == 0) {
		out.println("<script>alert('유효하지 않은 요청입니다.'); history.back();</script>");
		return;
	}
	mgr.rejectOffer(linkNo, idKey);
	out.println("<script>");
	out.println("alert('제안을 거절하였습니다.');");
	out.println("location.href='" + request.getContextPath() + "/care/chat.jsp?link_no=" + linkNo + "';");
	out.println("</script>");

} else if ("cancel".equals(act)) {
	// 3) 확정 후 매칭 취소 (MAT-11)
	String cancelReason = request.getParameter("cancel_reason");
	if (requestNo == 0 || cancelReason == null || "".equals(cancelReason.trim())) {
		out.println("<script>alert('취소 사유를 반드시 입력해야 합니다.'); history.back();</script>");
		return;
	}
	mgr.cancelMatch(requestNo, idKey, cancelReason.trim());
	out.println("<script>");
	out.println("alert('매칭이 취소되었습니다.');");
	out.println("location.href='" + request.getContextPath() + "/care/matchDetail.jsp?request_no=" + requestNo + "';");
	out.println("</script>");

} else if ("done".equals(act)) {
	// 4) 돌봄 완료 확인 (MAT-12)
	if (requestNo == 0) {
		out.println("<script>alert('유효하지 않은 요청입니다.'); history.back();</script>");
		return;
	}
	mgr.completeCare(requestNo, idKey);
	out.println("<script>");
	out.println("alert('돌봄 완료 처리가 되었습니다. 돌보미 후기를 작성해 주세요.');");
	out.println("location.href='" + request.getContextPath() + "/care/matchDetail.jsp?request_no=" + requestNo + "';");
	out.println("</script>");

} else {
	out.println("<script>alert('잘못된 접근입니다.'); history.back();</script>");
}
%>