<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="careshare.share.*" %>
<%@ page import="careshare.common.*" %>
<%@ page import="java.time.LocalDate" %>
<%
/* =========================================================
   대여 신청 처리
   담당 : 쉐어 ①
   기능 : RNT-01
   ========================================================= */

/* 1. 로그인 확인 */
String memberId = (String)session.getAttribute("idKey");

if (memberId == null) {
	response.sendRedirect(request.getContextPath() + "/member/login.jsp");
	return;
}


/* 2. 기본 파라미터 받기 */
int productNo = 0;
int periodDays = 0;

try {
	productNo = Integer.parseInt(request.getParameter("product_no"));
	periodDays = Integer.parseInt(request.getParameter("period"));
} catch (Exception e) {
	response.sendRedirect(request.getContextPath() + "/share/search.jsp");
	return;
}

String startDate = request.getParameter("start_date");

String getType = request.getParameter("get_type");

String userName = request.getParameter("user_name");
String userRelation = request.getParameter("user_relation");
String userPhone = request.getParameter("user_phone");

String visitDate = request.getParameter("visit_date");
String visitTime = request.getParameter("visit_time");

String gradeAgreeYn = request.getParameter("grade_agree_yn");
String requestMemo = request.getParameter("request_memo");


/* 체크박스를 체크하지 않으면 파라미터 자체가 넘어오지 않는다. */
if (gradeAgreeYn == null) {
	gradeAgreeYn = "N";
}


/* 3. 기본값 검증 */
if (productNo <= 0 ||
	startDate == null || startDate.equals("") ||
	periodDays <= 0) {

	response.sendRedirect(
		request.getContextPath()
		+ "/share/rentalForm.jsp?product_no=" + productNo + "&error=input"
	);
	return;
}


/* 4. 반납 예정일은 서버에서 다시 계산한다.
      화면의 due_date 값은 믿지 않는다. */
LocalDate start = null;
LocalDate due = null;

try {
	start = LocalDate.parse(startDate);
	due = start.plusDays(periodDays);
} catch (Exception e) {
	response.sendRedirect(
		request.getContextPath()
		+ "/share/rentalForm.jsp?product_no=" + productNo + "&error=date"
	);
	return;
}


/* 5. 기관 방문일 경우 방문 정보 검증 */
String visitDatetime = null;

if ("VISIT".equals(getType)) {

	if (userName == null || userName.trim().equals("") ||
		userPhone == null || userPhone.trim().equals("") ||
		visitDate == null || visitDate.equals("") ||
		visitTime == null || visitTime.equals("")) {

		response.sendRedirect(
			request.getContextPath()
			+ "/share/rentalForm.jsp?product_no=" + productNo + "&error=visit"
		);
		return;
	}

	visitDatetime = visitDate + " " + visitTime + ":00";
}


/* 6. 제품 확인 */
ItemMgr itemMgr = new ItemMgr();
ProductBean product = itemMgr.getProduct(productNo);

if (product == null) {
	response.sendRedirect(request.getContextPath() + "/share/search.jsp");
	return;
}


/* 7. 최대 대여 기간 확인 */
if (product.getMaxDays() > 0 && periodDays > product.getMaxDays()) {
	response.sendRedirect(
		request.getContextPath()
		+ "/share/rentalForm.jsp?product_no=" + productNo + "&error=period"
	);
	return;
}


/* 8. 현재 대여 가능한 실물이 있는지 다시 확인 */
int[] itemCount = itemMgr.getItemCount(productNo);

if (itemCount[1] <= 0) {
	response.sendRedirect(
		request.getContextPath()
		+ "/share/rentalForm.jsp?product_no=" + productNo + "&error=stock"
	);
	return;
}



/* 9. 대여 신뢰 등급 확인 */
MemberMgr memberMgr = new MemberMgr();
MemberBean member = memberMgr.getMember(memberId);

if (member == null) {
	response.sendRedirect(request.getContextPath() + "/member/login.jsp");
	return;
}

String rentGrade = member.getRentGrade();

RentalMgr mgr = new RentalMgr();

if ("LIMITED".equals(rentGrade)) {
	response.sendRedirect(
		request.getContextPath()
		+ "/share/rentalForm.jsp?product_no=" + productNo
		+ "&error=limited"
	);
	return;
}

if ("CAUTION".equals(rentGrade)) {
	int activeCount = mgr.countActiveRental(memberId);

	if (activeCount >= 1) {
		response.sendRedirect(
			request.getContextPath()
			+ "/share/rentalForm.jsp?product_no=" + productNo
			+ "&error=caution"
		);
		return;
	}
}




/* 10. RentalBean에 신청값 담기 */
RentalBean bean = new RentalBean();

bean.setProductNo(productNo);
bean.setMemberId(memberId);
bean.setStartDate(start.toString());
bean.setPeriodDays(periodDays);
bean.setDueDate(due.toString());

bean.setVisitDatetime(visitDatetime);
bean.setUserName(userName);
bean.setUserRelation(userRelation);
bean.setUserPhone(userPhone);

bean.setGradeAgreeYn(gradeAgreeYn);
bean.setRequestMemo(requestMemo);


/* 11. DB 저장 */
mgr.insertRental(bean);


/* 12. 처리 후 화면 이동 */
response.sendRedirect(
	request.getContextPath() + "/share/search.jsp?rental=ok"
);
%>