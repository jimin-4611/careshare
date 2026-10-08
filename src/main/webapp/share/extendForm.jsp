<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="careshare.share.*" %>
<%
request.setAttribute("menu", "mypage");
request.setAttribute("title", "대여 연장 신청");

/* 로그인 및 회원 유형 확인 */
if (session.getAttribute("idKey") == null) {
	response.sendRedirect(request.getContextPath() + "/member/login.jsp");
	return;
}

/* USER, CAREGIVER 접근 가능 */
String memberType = (String) session.getAttribute("typeKey");

if (!"USER".equals(memberType) && !"CAREGIVER".equals(memberType)) {
    response.sendRedirect(request.getContextPath() + "/index.jsp");
    return;
}

/* 대여 번호 확인 */
int rentalNo = 0;

try {
	rentalNo = Integer.parseInt(request.getParameter("rental_no"));
} catch (Exception e) {
	response.sendRedirect(request.getContextPath() + "/mypage/index.jsp?tab=rental");
	return;
}

RentalMgr rmgr = new RentalMgr();
ProductMgr pmgr = new ProductMgr();

RentalBean rental = rmgr.getRental(rentalNo);

/* 존재하지 않는 대여 건 */
if (rental == null) {
	response.sendRedirect(request.getContextPath() + "/mypage/index.jsp?tab=rental");
	return;
}

/* 본인의 대여 건만 접근 가능 */
String loginMemberId = (String)session.getAttribute("idKey");

if (!loginMemberId.equals(rental.getMemberId())) {
	response.sendRedirect(request.getContextPath() + "/mypage/index.jsp?tab=rental");
	return;
}

/* 대여 중인 건만 연장 가능 */
if (!"RENTED".equals(rental.getStatus())) {
	response.sendRedirect(request.getContextPath() + "/mypage/index.jsp?tab=rental");
	return;
}

/* 이미 연장 승인 대기 중이면 다시 신청할 수 없음 */
if ("REQUESTED".equals(rental.getExtStatus())) {
	response.sendRedirect(request.getContextPath() + "/mypage/index.jsp?tab=rental");
	return;
}

ProductBean product = pmgr.getProduct(rental.getProductNo());

if (product == null) {
	response.sendRedirect(request.getContextPath() + "/mypage/index.jsp?tab=rental");
	return;
}

/* 앞으로 연장할 수 있는 최대 일수 */
int remainDays = product.getMaxDays() - rental.getPeriodDays();

if (remainDays <= 0) {
	response.sendRedirect(request.getContextPath() + "/mypage/index.jsp?tab=rental");
	return;
}
%>
<%@ include file="/inc/top.jsp" %>

<style>
main{
	width:900px;
	margin:0 auto;
	padding:30px 0 100px;
}

.extend-box{
	max-width:620px;
	margin:0 auto;
}

.info-row{
	display:flex;
	justify-content:space-between;
	gap:20px;
	padding:13px 0;
	border-bottom:1px solid var(--line);
	font-size:14px;
}

.info-row span{
	color:var(--sub);
}

.info-row b{
	text-align:right;
}

.actions{
	display:flex;
	justify-content:flex-end;
	gap:8px;
	margin-top:22px;
}
</style>

<section class="page-head">
	<div class="page-head-inner">
		<div class="crumb">나의 이용 &nbsp;›&nbsp; <b>대여 연장</b></div>
		<h1>대여 연장 신청</h1>
		<p>현재 대여 기간과 제품의 최대 대여 기간 안에서 연장을 신청할 수 있습니다.</p>
	</div>
</section>
<main>
	<div class="extend-box">
		<div class="form-sec">
			<h2>현재 대여 정보</h2>
			<div class="info-row">
				<span>대여 번호</span>
				<b><%=rental.getRentalNo()%></b>
			</div>
			<div class="info-row">
				<span>현재 대여 기간</span>
				<b><%=rental.getPeriodDays()%>일</b>
			</div>
			<div class="info-row">
				<span>현재 반납 예정일</span>
				<b><%=rental.getDueDate()%></b>
			</div>
			<div class="info-row">
				<span>최대 대여 기간</span>
				<b><%=product.getMaxDays()%>일</b>
			</div>
			<div class="info-row">
				<span>추가 가능한 기간</span>
				<b>최대 <%=remainDays%>일</b>
			</div>
		</div>
		<form method="post" action="<%=request.getContextPath()%>/share/extendProc.jsp">
			<input type="hidden" name="rental_no" value="<%=rental.getRentalNo()%>">
			<div class="form-sec">
				<h2>연장 기간<span class="req">*</span></h2>
				<p class="sh">추가로 대여할 일수를 입력해 주세요.</p>
				<div class="field">
					<label>연장 일수</label>
					<input type="number" name="ext_days" min="1" max="<%=remainDays%>" required>
				</div>
			</div>
			<div class="actions">
				<a class="btn btn-ghost" href="<%=request.getContextPath()%>/mypage/index.jsp?tab=rental">
					취소
				</a>
				<button type="submit" class="btn btn-primary">
					연장 신청
				</button>
			</div>
		</form>
	</div>
</main>

<%@ include file="/inc/bottom.jsp" %>