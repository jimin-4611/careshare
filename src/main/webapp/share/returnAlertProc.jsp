<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="careshare.share.*" %>

<%
/*
 * 반납 알림 신청·취소 처리
 * 담당 : 쉐어 ①
 * 기능 : NTF-01
 * 테이블 : return_alert
 */

// [2026-10-08 수정] GET 요청을 통한 반납 알림 신청·취소 차단
if (!"POST".equalsIgnoreCase(request.getMethod())) {
	response.sendRedirect(request.getContextPath() + "/share/search.jsp");
	return;
}

String memberId = (String) session.getAttribute("idKey");
String memberType = (String) session.getAttribute("typeKey");

/* 로그인하지 않았거나 이용자가 아니면 처리하지 않는다. */
if (memberId == null || !"USER".equals(memberType)) {
	response.sendRedirect(request.getContextPath() + "/member/login.jsp");
	return;
}

String productNoValue = request.getParameter("product_no");
String agencyNoValue = request.getParameter("agency_no");
String act = request.getParameter("act");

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

String resultCode = null;

/* 취소는 현재 수량과 관계없이 본인의 유효 신청만 취소한다. */
if ("cancel".equals(act)) {
	resultCode = returnAlertMgr.cancelAlert(productNo, memberId)
			? "alertCancelOk" : "alertCancelFail";

/* 신청은 제품의 실물·재고 상태를 서버에서 다시 검증한다. */
} else if (act == null || act.trim().isEmpty()) {
	int[] itemStatusCount = itemMgr.getItemStatusCount(productNo);
	int totalCount = itemStatusCount[0];
	int availableCount = itemStatusCount[1];
	int rentedCount = itemStatusCount[2];

	if (totalCount <= 0 || availableCount > 0 || rentedCount <= 0) {
		resultCode = "alertApplyCondition";
	} else if (returnAlertMgr.insertAlert(productNo, memberId)) {
		resultCode = "alertApplyOk";
	} else if (returnAlertMgr.hasAlert(productNo, memberId)) {
		/* DB 처리 실패를 성공으로 표시하지 않고, 유효 신청 중복만 구분한다. */
		resultCode = "alertAlready";
	} else {
		resultCode = "alertApplyFail";
	}

} else {
	/* 정의하지 않은 동작은 DB 처리 없이 실패로 돌려보낸다. */
	resultCode = "alertApplyFail";
}

response.sendRedirect(
	request.getContextPath()
	+ "/share/agencyDetail.jsp?agency_no="
	+ agencyNo
	+ "&msg="
	+ resultCode
);


%>
