<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="careshare.care.CareLinkBean" %>
<%@ page import="careshare.care.CareRequestBean" %>
<%@ page import="careshare.care.MatchMgr" %>
<%
/* ════════════════════════════════════════════════════════════════
   화면 8 처리 · 돌보미 후기/평점 등록  담당 : 케어 ②
   기능 : MAT-13
   테이블 : care_request, caregiver
   ── 처리 파일이라 화면을 내보내지 않는다. 돌아간 매칭 상세(8)가 msg · err 코드로 안내한다.
   ── 완료된 매칭에 1회만 쓸 수 있다 (Mgr 의 where 절이 막는다). 저장된 뒤 다시 읽어 확인한다.
   ════════════════════════════════════════════════════════════════ */

request.setCharacterEncoding("UTF-8");
String ctx = request.getContextPath();

String idKey = (String) session.getAttribute("idKey");
if (idKey == null) {
	response.sendRedirect(ctx + "/member/login.jsp");
	return;
}

int requestNo = 0;
int rating = 0;
try { requestNo = Integer.parseInt(request.getParameter("request_no")); } catch (Exception e) {}
try { rating = Integer.parseInt(request.getParameter("rating")); } catch (Exception e) {}

String review = request.getParameter("review");

MatchMgr mgr = new MatchMgr();
int givenLink = 0;
try { givenLink = Integer.parseInt(request.getParameter("link_no")); } catch (Exception e) {}
if (requestNo == 0 && givenLink > 0 && mgr.isMember(givenLink, idKey)) {       // 매칭 상세는 연결 번호만 보낸다
	CareLinkBean lk = mgr.getLink(givenLink);
	if (lk != null) requestNo = lk.getRequestNo();
}
int linkNo = (requestNo == 0) ? 0 : mgr.getMatchLinkNo(requestNo, idKey);     // 당사자인지도 함께 확인된다
if (linkNo == 0) {
	response.sendRedirect(ctx + "/care/home.jsp");
	return;
}
String backUrl = ctx + "/care/matchDetail.jsp?link_no=" + linkNo;

if (rating < 1 || rating > 5 || review == null || "".equals(review.trim())) {
	response.sendRedirect(backUrl + "&err=review");
	return;
}
if (review.trim().length() > 1000) review = review.trim().substring(0, 1000);

// 이미 후기를 쓴 매칭이면 저장하지 않고 알려 준다 (후기는 1회만, MAT-13)
CareRequestBean before = mgr.getRequest(requestNo);
if (before != null && before.getRating() > 0) {
	response.sendRedirect(backUrl + "&err=reviewdone");
	return;
}

mgr.insertReview(requestNo, idKey, rating, review.trim());

CareRequestBean q = mgr.getRequest(requestNo);
response.sendRedirect(backUrl + (q != null && q.getRating() > 0 ? "&msg=reviewed" : "&err=reviewfail"));
%>
