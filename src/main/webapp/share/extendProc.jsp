<%@page import="careshare.common.AlarmMgr"%>
<%@page import="careshare.common.AlarmBean"%>
<%@page import="careshare.share.AgencyBean"%>
<%@page import="careshare.share.AgencyMgr"%>
<%@page import="careshare.share.ProductBean"%>
<%@page import="careshare.share.ProductMgr"%>
<%@page import="careshare.share.RentalBean"%>
<%@page import="careshare.share.RentalMgr"%>
<%@ page contentType="text/html; charset=UTF-8" %>
<%
/* 대여 연장 신청 처리 (RNT-09) */

/* 일반 이용자 로그인 확인 */
String memberId = (String)session.getAttribute("idKey");

if (memberId == null) {
	response.sendRedirect(request.getContextPath() + "/member/login.jsp");
	return;
}

/* USER, CAREGIVER 둘 다 연장 신청 가능 */
String memberType = (String) session.getAttribute("typeKey");

if (!"USER".equals(memberType) && !"CAREGIVER".equals(memberType)) {
    response.sendRedirect(request.getContextPath() + "/index.jsp");
    return;
}

int rentalNo = 0;
int extDays = 0;

try {
	rentalNo = Integer.parseInt(request.getParameter("rental_no"));
	extDays = Integer.parseInt(request.getParameter("ext_days"));
} catch (Exception e) {
	response.sendRedirect(request.getContextPath() + "/mypage/index.jsp?tab=rental");
	return;
}

/* 연장 일수는 1일 이상 */
if (extDays <= 0) {
	response.sendRedirect(request.getContextPath() + "/mypage/index.jsp?tab=rental");
	return;
}

/* 대여 정보 확인 */
RentalMgr rmgr = new RentalMgr();
RentalBean rental = rmgr.getRental(rentalNo);

if (rental == null) {
	response.sendRedirect(request.getContextPath() + "/mypage/index.jsp?tab=rental");
	return;
}

/* 본인의 대여 건인지 확인 */
if (!memberId.equals(rental.getMemberId())) {
	response.sendRedirect(request.getContextPath() + "/mypage/index.jsp?tab=rental");
	return;
}

/* 대여 중인 건만 연장 가능 / OVERDUE 등 다른 상태는 연장 불가 */
if (!"RENTED".equals(rental.getStatus())) {
	response.sendRedirect(request.getContextPath() + "/mypage/index.jsp?tab=rental");
	return;
}

/* 이미 연장 승인 대기 중이면 중복 신청 불가 */
if ("REQUESTED".equals(rental.getExtStatus())) {
	response.sendRedirect(request.getContextPath() + "/mypage/index.jsp?tab=rental");
	return;
}

/* 제품의 최대 대여 기간 확인 */
ProductMgr pmgr = new ProductMgr();
ProductBean product = pmgr.getProduct(rental.getProductNo());

if (product == null) {
	response.sendRedirect(request.getContextPath() + "/mypage/index.jsp?tab=rental");
	return;
}

if (rental.getPeriodDays() + extDays > product.getMaxDays()) {
	response.sendRedirect(request.getContextPath() + "/mypage/index.jsp?tab=rental");
	return;
}

/* 연장 신청 */
rmgr.requestExtension(rentalNo, memberId, extDays);

/* 해당 제품의 기관에 알림 */
AgencyMgr agencyMgr = new AgencyMgr();
AgencyBean agency = agencyMgr.getAgency(product.getAgencyNo());

if (agency != null && agency.getMemberId() != null && !agency.getMemberId().trim().isEmpty()) {

	AlarmBean alarm = new AlarmBean();

	alarm.setMemberId(agency.getMemberId());
	alarm.setAlarmKind("RENTAL");
	alarm.setContent(
		"대여번호 #" + rentalNo
		+ "의 " + extDays
		+ "일 연장 신청이 접수되었습니다."
	);
	alarm.setLinkUrl("/share/rentalManage.jsp?st=RENTED");

	new AlarmMgr().insertAlarm(alarm);
}

/* 마이페이지 대여 내역으로 복귀 */
response.sendRedirect(
	request.getContextPath() + "/mypage/index.jsp?tab=rental"
);
return;
%>