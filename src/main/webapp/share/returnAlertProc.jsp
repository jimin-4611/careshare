<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="careshare.share.*" %>

<%
/*
 * 반납 알림 신청 처리
 * 담당 : 쉐어 ①
 * 기능 : NTF-01
 * 테이블 : return_alert
 */

String memberId = (String) session.getAttribute("idKey");
String memberType = (String) session.getAttribute("typeKey");

/* 로그인하지 않았거나 이용자가 아니면 처리하지 않는다. */
if (memberId == null || !"USER".equals(memberType)) {
	response.sendRedirect(request.getContextPath() + "/member/login.jsp");
	return;
}

String productNoValue = request.getParameter("product_no");
String agencyNoValue = request.getParameter("agency_no");

if (productNoValue == null || agencyNoValue == null) {
	response.sendRedirect(request.getContextPath() + "/share/search.jsp");
	return;
}

int productNo = 0;
int agencyNo = 0;

try {

	productNo = Integer.parseInt(productNoValue);
	agencyNo = Integer.parseInt(agencyNoValue);

} catch (NumberFormatException e) {

	response.sendRedirect(request.getContextPath() + "/share/search.jsp");
	return;
}

ProductMgr productMgr = new ProductMgr();
ProductBean product = productMgr.getProduct(productNo);

if (product == null || product.getAgencyNo() != agencyNo) {
	response.sendRedirect(request.getContextPath() + "/share/search.jsp");
	return;
}

ReturnAlertMgr returnAlertMgr = new ReturnAlertMgr();
ItemMgr itemMgr = new ItemMgr();

/* 현재 실제 대여 중인 물품이 있을 때만 신청 */
if (itemMgr.hasRentedItem(productNo)) {

	/* 같은 제품의 미처리 신청이 없을 때만 저장 */
	if (!returnAlertMgr.hasAlert(productNo, memberId)) {

		returnAlertMgr.insertAlert(productNo, memberId);
	}
}

response.sendRedirect(
	request.getContextPath()
	+ "/share/agencyDetail.jsp?agency_no="
	+ agencyNo
);


%>
