<%@page import="careshare.share.ProductBean"%>
<%@page import="careshare.share.ItemBean"%>
<%@page import="careshare.share.ProductMgr"%>
<%@page import="careshare.share.ItemMgr"%>
<%@ page contentType="text/html; charset=UTF-8"%>

<%
/* ════════════════════════════════════════════════════════════════
실물 등록 / 수정
신규 등록 : itemForm.jsp?product_no=제품번호
실물 수정 : itemForm.jsp?no=실물번호
════════════════════════════════════════════════════════════════ */

request.setAttribute("menu", "agency");
request.setAttribute("title", "실물 등록");

/* 로그인 확인 — 기관 회원만 접근 가능 */
if (session.getAttribute("idKey") == null || !"AGENCY".equals(session.getAttribute("typeKey"))) {
    response.sendRedirect(
        request.getContextPath() + "/member/login.jsp"
    );
    return;
}
%>
<%
ItemMgr imgr = new ItemMgr();
ProductMgr pmgr = new ProductMgr();

int itemNo = 0;
try {
	itemNo = Integer.parseInt(request.getParameter("no"));
} catch (Exception e) {
	itemNo = 0;
}

ItemBean ibean = null;
if (itemNo > 0) {
	ibean = imgr.getItem(itemNo);
}

boolean isEdit = (ibean != null);

int productNo = 0;

/* 실물 처리 후 물품 관리 화면의 기존 위치로 돌아가기 위한 정보 */
int nowPage = 1;
try {
    nowPage = Integer.parseInt(request.getParameter("nowPage"));
} catch (Exception e) {
    nowPage = 1;
}

String category = request.getParameter("category");
if (category == null) {
    category = "";
}

if (isEdit) {
	productNo = ibean.getProductNo();
} else {
	try {
		productNo = Integer.parseInt(request.getParameter("product_no"));
	} catch (Exception e) {
		productNo = 0;
	}
}

ProductBean product = null;

if (productNo > 0) {
    product = pmgr.getProduct(productNo);
}

/* 로그인한 기관 번호 확인 */
String memberId = (String) session.getAttribute("idKey");
int agencyNo = pmgr.getAgencyNo(memberId);

/* 잘못된 실물 번호 또는 다른 기관 제품 접근 차단 */
if ((itemNo > 0 && ibean == null)
        || agencyNo <= 0
        || product == null
        || product.getAgencyNo() != agencyNo) {

    response.sendRedirect(request.getContextPath() + "/share/itemList.jsp");
    return;
}
%>

<%@ include file="/inc/top.jsp"%>

<script>
/* 선택한 실물 사진 미리보기 */
function previewImage(input) {
	const preview = document.getElementById("photoPreview");

	if (input.files && input.files[0]) {
		const reader = new FileReader();

		reader.onload = function(e) {
			preview.innerHTML = '<img src="' + e.target.result + '" alt="실물 사진">';
		};

		reader.readAsDataURL(input.files[0]);
	} else {
		preview.innerHTML = "실물 사진";
	}
}

/* 이전 화면 복귀 시 선택된 첨부파일 초기화 */
window.addEventListener("pageshow", function () {
    document.querySelectorAll('input[type="file"]').forEach(function (input) {
        input.value = "";
    });
});
</script>

<style>
.product-form {
	max-width: 900px;
	margin: 35px auto 60px;
}

.form-box {
	border: 1px solid #dfe7e5;
	border-radius: 16px;
	background: #fff;
	padding: 35px 40px;
	display: flex;
	gap: 45px;
	align-items: flex-start;
}

/* 왼쪽 사진 영역 */
.photo-area {
	width: 230px;
	flex: none;
}

.photo-box {
	width: 230px;
	height: 230px;
	border: 1px solid #ccd8d5;
	border-radius: 14px;
	background: #f7faf9;
	display: flex;
	align-items: center;
	justify-content: center;
	color: #8a9694;
	font-size: 14px;
	overflow: hidden;
}

.photo-box img {
	width: 100%;
	height: 100%;
	object-fit: cover;
}

.photo-file {
	margin-top: 12px;
	width: 100%;
	font-size: 13px;
}

/* 오른쪽 입력 영역 */
.form-area {
	flex: 1;
}

.form-row {
	margin-bottom: 18px;
}

.form-row label {
	display: block;
	margin-bottom: 7px;
	font-size: 13px;
	font-weight: 700;
}

.form-row input[type="text"], .form-row input[type="number"], .form-row input[type="date"],
	.form-row select {
	width: 100%;
	box-sizing: border-box;
	padding: 11px 12px;
	border: 1px solid #d5dfdd;
	border-radius: 9px;
	font-size: 14px;
	background: #fff;
}

.form-row input:focus, .form-row select:focus {
	outline: none;
	border-color: var(--mint-dark);
}

.form-row input[readonly] {
	background: #f7faf9;
}

.radio-box {
	display: flex;
	gap: 22px;
	align-items: center;
}

.radio-box label {
	display: flex;
	align-items: center;
	gap: 5px;
	margin: 0;
	font-weight: 400;
}

/* 도움말 */
.form-help {
	margin-top: 7px;
	font-size: 12px;
	color: var(--sub);
}

/* 버튼 */
.form-action {
	display: flex;
	justify-content: flex-end;
	gap: 8px;
	margin-top: 30px;
}
</style>

<section class="page-head">
	<div class="page-head-inner">
		<div style="flex: 1">
			<div class="crumb">
				물품 관리 &nbsp;›&nbsp; <b><%=isEdit ? "실물 수정" : "실물 등록"%></b>
			</div>
			<h1><%=isEdit ? "실물 수정" : "실물 등록"%></h1>
			<p>
				<%=isEdit
					? "등록된 실물의 상태와 정보를 수정합니다."
					: "제품에 속한 실물을 등록합니다. <br> 같은 상태의 실물은 한 번에 여러 대 등록할 수 있습니다."
				%>
			</p>
		</div>
	</div>
</section>

<main class="wrap">
	<div class="product-form">
		<form method="post" action="<%=request.getContextPath()%>/share/itemProc.jsp" enctype="multipart/form-data">
			<input type="hidden" name="product_no" value="<%=productNo%>">
			
			<!-- 저장 후 기존 제품 목록 페이지와 카테고리를 복원하기 위한 값 -->
			<input type="hidden" name="nowPage" value="<%=nowPage%>">
			<input type="hidden" name="category" value="<%=category%>">
			<% if (isEdit) { %>
				<input type="hidden" name="item_no" value="<%=ibean.getItemNo()%>">
			<% } else { %>
				<input type="hidden" name="status" value="AVAILABLE">
			<% } %>
			
			<div class="form-box">
				<!-- 실물 사진 -->
				<div class="photo-area">
					<div class="photo-box" id="photoPreview">
						<%if (isEdit && imgr.getItemFile(itemNo) != null) {%>
							<img src="<%=request.getContextPath()%>/share/itemImage.jsp?item_no=<%=itemNo%>">
						<%} else {%>
							실물 사진
						<%}%>
					</div>
					<input type="file" 
						name="photo" 
						id="photo" 
						class="photo-file"
						accept="image/*" 
						onchange="previewImage(this)"
						<%=isEdit ? "" : "required"%>>
				</div>

				<!-- 실물 정보 -->
				<div class="form-area">
					<!-- 제품 -->
					<div class="form-row">
						<label for="productName">제품</label>
						<% if (product != null) { %>
						<input type="text" id="productName"
							value="<%=product.getItemName()%><%
									   if (product.getModelName() != null && !product.getModelName().equals("")) {
										   out.print(" · " + product.getModelName());
									   }
								   %>"
							readonly>
						<% } else { %>
						<input type="text" 
							id="productName" 
							value="제품 정보를 확인할 수 없습니다."
							readonly>
						<% } %>
					</div>

					<% if (isEdit) { %>
						<!-- 관리번호 -->
						<div class="form-row">
							<label for="mgmtNo">관리번호</label> 
							<input type="text" id="mgmtNo"
								name="mgmt_no" 
								value="<%=ibean.getMgmtNo()%>"  
								readonly>
							<div class="form-help">관리번호는 변경할 수 없습니다.</div>
						</div>
					<% } else { %>
						<!-- 등록 수량 -->
						<div class="form-row">
							<label for="quantity">등록 수량</label> 
							<input type="number"
								id="quantity" 
								name="quantity" 
								value="1" 
								min="1" 
								required>
							<div class="form-help">같은 상태 등급의 실물을 한 번에 등록합니다.</div>
						</div>
					<% } %>

					<!-- 상태 등급 -->
					<div class="form-row">
						<label>상태 등급</label>
						<div class="radio-box">
							<label> 
							<input type="radio" name="grade" value="H"
								<%=isEdit && "H".equals(ibean.getGrade()) ? "checked" : ""%> required> 
								상
							</label> 
							<label> 
							<input type="radio" name="grade" value="M"
								<%=isEdit && "M".equals(ibean.getGrade()) ? "checked" : ""%>>
								중
							</label> 
							<label> 
							<input type="radio" name="grade" value="L"
								<%=isEdit && "L".equals(ibean.getGrade()) ? "checked" : ""%>>
								하
							</label>
						</div>
					</div>

					<% if (isEdit) { %>
						<!-- 현재 상태 -->
						<div class="form-row">
							<%
								String currentStatus = ibean.getStatus();
								boolean rentalLocked = "RESERVED".equals(currentStatus) || "RENTED".equals(currentStatus);
								boolean discardedLocked = "DISCARDED".equals(currentStatus);
								boolean statusLocked = rentalLocked || discardedLocked;
							%>
							<label for="status">현재 상태</label>
							<select id="status" name="status" required
        						<%=statusLocked ? "disabled" : ""%>>
							
							    <% if (statusLocked) { %>
    								<option value="<%=currentStatus%>" selected>
								        <%= discardedLocked ? "폐기"
								            : "RESERVED".equals(currentStatus) ? "예약됨" : "대여 중" %>
								    </option>
								<% } else { %>
							        <option value="AVAILABLE"
							            <%="AVAILABLE".equals(currentStatus) ? "selected" : ""%>>
							            대여 가능
							        </option>
							
							        <option value="CHECKING"
							            <%="CHECKING".equals(currentStatus) ? "selected" : ""%>>
							            점검·소독 중
							        </option>
							
							        <option value="REPAIR"
							            <%="REPAIR".equals(currentStatus) ? "selected" : ""%>>
							            수리 중
							        </option>
							
							        <option value="DISCARDED"
							            <%="DISCARDED".equals(currentStatus) ? "selected" : ""%>>
							            폐기
							        </option>
							    <% } %>
							</select>

							<% if (statusLocked) { %>
							    <input type="hidden" name="status" value="<%=currentStatus%>">
							    <small>
							        <%= discardedLocked
							            ? "폐기된 실물은 상태를 변경할 수 없습니다."
							            : "예약·대여 중인 실물은 대여 관리에서 상태가 변경됩니다." %>
							    </small>
							<% } %>
						</div>
					<% } %>

					<!-- 최근 소독일 -->
					<div class="form-row">
						<label for="lastCleanDate">최근 소독일</label> 
						<input type="date"
							id="lastCleanDate" 
							name="last_clean_date"
							value="<%=isEdit && ibean.getLastCleanDate() != null ? ibean.getLastCleanDate() : ""%>">
					</div>

					<% if (!isEdit) { %>
						<div class="notice-line">
							관리번호는 등록 시 자동으로 부여되며, 등록된 실물은 대여 가능 상태로 시작합니다.
						</div>
					<% } %>

					<!-- 버튼 -->
					<div class="form-action">
						<a class="btn btn-ghost"
							href="<%=request.getContextPath()%>/share/itemList.jsp?sel=<%=productNo%>">
							취소 </a>
						<button type="submit" class="btn btn-primary">
							<%=isEdit ? "수정" : "실물 등록"%>
						</button>
					</div>
				</div>
			</div>
		</form>
	</div>
</main>

<%@ include file="/inc/bottom.jsp"%>