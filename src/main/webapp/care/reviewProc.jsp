<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="careshare.care.MatchMgr" %>
<%
/* ════════════════════════════════════════════════════════════════
   화면 8 처리 · 돌보미 후기/평점 등록  담당 : 케어 ②
   기능 : MAT-13
   테이블 : care_request, caregiver
   ════════════════════════════════════════════════════════════════ */

request.setCharacterEncoding("UTF-8");

String idKey = (String) session.getAttribute("idKey");
if (idKey == null) {
	response.sendRedirect(request.getContextPath() + "/member/login.jsp");
	return;
}

int requestNo = 0;
int rating = 0;
try { requestNo = Integer.parseInt(request.getParameter("request_no")); } catch (Exception e) {}
try { rating = Integer.parseInt(request.getParameter("rating")); } catch (Exception e) {}

String review = request.getParameter("review");

if (requestNo == 0 || rating < 1 || rating > 5 || review == null || "".equals(review.trim())) {
	out.println("<script>");
	out.println("alert('평점(1~5점)과 후기 내용을 모두 바르게 입력해 주세요.');");
	out.println("history.back();");
	out.println("</script>");
	return;
}

MatchMgr mgr = new MatchMgr();
mgr.insertReview(requestNo, idKey, rating, review.trim());

out.println("<script>");
out.println("alert('돌보미 후기가 등록되었습니다.');");
out.println("location.href='" + request.getContextPath() + "/care/matchDetail.jsp?request_no=" + requestNo + "';");
out.println("</script>");
%>