<%@page import="careshare.share.ProductBean"%>
<%@page import="java.util.Vector"%>
<%@page import="careshare.share.ProductMgr"%>
<%@ page contentType="text/html; charset=UTF-8" %>
<%
/* ════════════════════════════════════════════════════════════════
   제품 등록 / 수정
   신규 등록 : productForm.jsp
   제품 수정 : productForm.jsp?no=제품번호
   ════════════════════════════════════════════════════════════════ */

request.setAttribute("menu", "share");
request.setAttribute("title", "제품 등록");

/* 로그인 확인 — 기관 회원만 접근 가능 */
if (session.getAttribute("idKey") == null || !"AGENCY".equals(session.getAttribute("typeKey"))) {
    response.sendRedirect(
        request.getContextPath() + "/member/login.jsp"
    );
    return;
}
%>
<%
	ProductMgr pmgr = new ProductMgr();
	Vector<String> categoryList = pmgr.getCategoryList();

	int productNo = 0;
	ProductBean pbean = null;
	
	try{
		productNo = Integer.parseInt(request.getParameter("no"));
	}catch(Exception e){
		productNo = 0;
	}
	
	if(productNo > 0){
		pbean = pmgr.getProduct(productNo);
	}
	
	boolean isEdit = (pbean != null);
%>

<%@ include file="/inc/top.jsp" %>
<script>
<<<<<<< HEAD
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

/* 월 대여료 천 단위 콤마 표시 */
document.addEventListener("DOMContentLoaded", function() {
    const rentFeeDisplay = document.getElementById("rentFeeDisplay");
    const rentFee = document.getElementById("rentFee");
    rentFeeDisplay.addEventListener("input", function() {
        // 숫자가 아닌 문자 제거
        let value = this.value.replace(/[^0-9]/g, "");
        
        // 앞쪽 불필요한 0 제거
        value = value.replace(/^0+(?=\d)/, "");

        // 서버로 전송할 값
        rentFee.value = value;

        // 화면에는 천 단위 콤마 표시
        this.value = value
            ? Number(value).toLocaleString("ko-KR")
            : "";
    });
});
</script>

<style>
/* productForm 전용 */
.product-form{
    max-width:900px;
    margin:35px auto 60px;
}

.form-box{
    border:1px solid #dfe7e5;
    border-radius:16px;
    background:#fff;
    padding:35px 40px;

    display:flex;
    gap:45px;
    align-items:flex-start;
}

/* 왼쪽 사진 영역 */
.photo-area{
    width:230px;
    flex:none;
}

.photo-box{
    width:230px;
    height:230px;
    border:1px solid #ccd8d5;
    border-radius:14px;
    background:#f7faf9;

    display:flex;
    align-items:center;
    justify-content:center;

    color:#8a9694;
    font-size:14px;
    overflow:hidden;
}

.photo-box img{
    width:100%;
    height:100%;
    object-fit:cover;
}

.photo-file{
    margin-top:12px;
    width:100%;
    font-size:13px;
}

/* 오른쪽 입력 영역 */
.form-area{
    flex:1;
}

.form-row{
    margin-bottom:18px;
}

.form-row label{
    display:block;
    margin-bottom:7px;
    font-size:13px;
    font-weight:700;
}

.form-row input[type="text"],
.form-row input[type="number"],
.form-row select{
    width:100%;
    box-sizing:border-box;

    padding:11px 12px;
    border:1px solid #d5dfdd;
    border-radius:9px;

    font-size:14px;
    background:#fff;
}

.form-row input:focus,
.form-row select:focus{
    outline:none;
    border-color:var(--mint-dark);
}

.fee-box{
    display:flex;
    align-items:center;
    gap:8px;
}

.fee-box input{
    flex:1;
}

.radio-box{
    display:flex;
    gap:22px;
    align-items:center;
}

.radio-box label{
    display:flex;
    align-items:center;
    gap:5px;
    margin:0;
    font-weight:400;
}

/* 버튼 */
.form-action{
    display:flex;
    justify-content:flex-end;
    gap:8px;
    margin-top:30px;
}
</style>

<section class="page-head">
    <div class="page-head-inner">
        <div style="flex:1">
            <div class="crumb">
                물품 관리 &nbsp;›&nbsp;
                <b><%=isEdit ? "제품 수정" : "제품 등록"%></b>
            </div>
            <h1><%=isEdit ? "제품 수정" : "제품 등록"%></h1>
            <p>
                <%=isEdit ? "등록된 제품의 기본 정보를 수정합니다." : "대여할 제품의 기본 정보를 등록합니다. <br> 실물은 제품 등록 후 별도로 추가할 수 있습니다." %>
            </p>
        </div>
    </div>
</section>

<main class="wrap">
    <div class="product-form">
        <form method="post" action="<%=request.getContextPath()%>/share/productProc.jsp">
        <%if(isEdit) {%>
        	<input type="hidden" name="product_no" value="<%=pbean.getProductNo()%>">
        <%}%>
=======
	/* 선택한 제품 사진 미리보기 */
	function previewImage(input) {
		const preview = document.getElementById("photoPreview");
		if (input.files && input.files[0]) {
			const reader = new FileReader();
			reader.onload = function(e) {
				preview.innerHTML = '<img src="' + e.target.result + '" alt="제품 사진">';
			};
			reader.readAsDataURL(input.files[0]);
		} else {
			preview.innerHTML = "제품 사진";
		}

	/* 월 대여료 천 단위 콤마 표시 */
	const rentFeeDisplay = document.getElementById("rentFeeDisplay");
	const rentFee = document.getElementById("rentFee");

	rentFeeDisplay.addEventListener("input", function() {

		// 숫자가 아닌 문자 제거
		let value = this.value.replace(/[^0-9]/g, "");

		// 앞쪽 불필요한 0 제거
		value = value.replace(/^0+(?=\d)/, "");

		// 서버로 전송할 값은 콤마 없는 숫자로 저장
		rentFee.value = value;

		// 화면에는 천 단위 콤마 표시
		this.value = value ? Number(value).toLocaleString("ko-KR") : "";
	});
</script>

<style>
/* productForm 전용 */
.product-form{
    max-width:900px;
    margin:35px auto 60px;
}

.form-box{
    border:1px solid #dfe7e5;
    border-radius:16px;
    background:#fff;
    padding:35px 40px;

    display:flex;
    gap:45px;
    align-items:flex-start;
}

/* 왼쪽 사진 영역 */
.photo-area{
    width:230px;
    flex:none;
}

.photo-box{
    width:230px;
    height:230px;
    border:1px solid #ccd8d5;
    border-radius:14px;
    background:#f7faf9;

    display:flex;
    align-items:center;
    justify-content:center;

    color:#8a9694;
    font-size:14px;
    overflow:hidden;
}

.photo-box img{
    width:100%;
    height:100%;
    object-fit:cover;
}

.photo-file{
    margin-top:12px;
    width:100%;
    font-size:13px;
}

/* 오른쪽 입력 영역 */
.form-area{
    flex:1;
}

.form-row{
    margin-bottom:18px;
}

.form-row label{
    display:block;
    margin-bottom:7px;
    font-size:13px;
    font-weight:700;
}

.form-row input[type="text"],
.form-row input[type="number"],
.form-row select{
    width:100%;
    box-sizing:border-box;

    padding:11px 12px;
    border:1px solid #d5dfdd;
    border-radius:9px;

    font-size:14px;
    background:#fff;
}

.form-row input:focus,
.form-row select:focus{
    outline:none;
    border-color:var(--mint-dark);
}

.fee-box{
    display:flex;
    align-items:center;
    gap:8px;
}

.fee-box input{
    flex:1;
}

.radio-box{
    display:flex;
    gap:22px;
    align-items:center;
}

.radio-box label{
    display:flex;
    align-items:center;
    gap:5px;
    margin:0;
    font-weight:400;
}

/* 버튼 */
.form-action{
    display:flex;
    justify-content:flex-end;
    gap:8px;
    margin-top:30px;
}
</style>

<section class="page-head">
    <div class="page-head-inner">
        <div style="flex:1">
            <div class="crumb">
                물품 관리 &nbsp;›&nbsp;
                <b><%=isEdit ? "제품 수정" : "제품 등록"%></b>
            </div>
            <h1><%=isEdit ? "제품 수정" : "제품 등록"%></h1>
            <p>
                <%=isEdit ? "등록된 제품의 기본 정보를 수정합니다." : "대여할 제품의 기본 정보를 등록합니다. <br> 실물은 제품 등록 후 별도로 추가할 수 있습니다." %>
            </p>
        </div>
    </div>
</section>

<main class="wrap">
    <div class="product-form">
        <form method="post" action="<%=request.getContextPath()%>/share/productProc.jsp" enctype="multipart/form-data">
>>>>>>> refs/heads/main
            <div class="form-box">
                <!-- 제품 사진 -->
                <div class="photo-area">
                    <div class="photo-box" id="photoPreview">
                        제품 사진
                    </div>
                    <input type="file"
                           name="photo"
                           id="photo"
                           class="photo-file"
                           accept="image/*"
                           onchange="previewImage(this)">
                </div>

                <!-- 제품 정보 -->
                <div class="form-area">
                    <div class="form-row">
                        <label for="itemName">제품명</label>
                        <input type="text"
                               id="itemName"
                               name="item_name"
                               value="<%=isEdit ? pbean.getItemName() : ""%>"
                               placeholder="제품명을 입력하세요"
                               required>
                    </div>
                    <div class="form-row">
                        <label for="category">분류</label>
    					<select id="category" name="category" required>
        				<option value="">분류 선택</option>
						<%for (String categoryName : categoryList) {
								boolean selected = isEdit && categoryName.equals(pbean.getCategory());
						%>
            				<option value="<%=categoryName%>"
								<%=selected ? "selected" : ""%>>
								<%=categoryName%>
							</option>
						<%}%>
    					</select>
                    </div>

                    <div class="form-row">
                        <label for="maker">제조사</label>
                        <input type="text"
                               id="maker"
                               name="maker"
                               value="<%=isEdit && pbean.getMaker() != null ? pbean.getMaker() : ""%>"
                               placeholder="제조사를 입력하세요">
                    </div>

                    <div class="form-row">
                        <label for="modelName">모델명</label>
                        <input type="text"
                               id="modelName"
                               name="model_name"
                               value="<%=isEdit && pbean.getModelName() != null ? pbean.getModelName() : ""%>"
                               placeholder="모델명을 입력하세요">
                    </div>

                    <div class="form-row">
                        <label for="spec">규격</label>
                        <input type="text"
                               id="spec"
                               name="spec"
                               value="<%=isEdit && pbean.getSpec() != null ? pbean.getSpec() : ""%>"
                               placeholder="제품 규격을 입력하세요">
                    </div>

                    <div class="form-row">
                        <label for="rentFee">월 대여료</label>
                        <div class="fee-box">
                       		<!-- 화면에 표시되는 금액 -->
							<input type="text" 
								id="rentFeeDisplay" 
								inputmode="numeric" 
								value="<%=isEdit ? String.format("%,d", pbean.getRentFee()) : ""%>"
								placeholder="0" 
								autocomplete="off"> 
							
							<!-- 서버로 전송되는 실제 숫자 -->
							<input type="hidden" id="rentFee" name="rent_fee" value="<%=isEdit ? pbean.getRentFee() : ""%>"> 
							<span>원</span>
                        </div>
                    </div>
                    
                    <div class="form-row">
                    	<label for="maxDays">최대 대여 기간</label>
                    	<div class="fee-box">
                    		<input type="number" 
                    			id="maxDays" 
                    			name="max_days" 
                    			min="1"  
                    			value="<%=isEdit ? pbean.getMaxDays() : ""%>" 
                    			placeholder="30">
                    		<span>일</span>
                    	</div>
                    </div>

                    <div class="form-row">
                        <label>급여 적용</label>
                        <div class="radio-box">
                            <label>
                                <input type="radio"
                                       name="benefit_yn"
                                       value="Y" <%=!isEdit || "Y".equals(pbean.getBenefitYn()) ? "checked" : ""%>>
                                적용
                            </label>
                            <label>
                                <input type="radio"
                                       name="benefit_yn"
                                       value="N" <%=isEdit && "N".equals(pbean.getBenefitYn()) ? "checked" : ""%>>
                                미적용
                            </label>
                        </div>
                    </div>

                    <!-- 버튼 -->
                    <div class="form-action">
                        <a class="btn btn-ghost" href="<%=request.getContextPath()%>/share/itemList.jsp">취소</a>
                        <button type="submit" class="btn btn-primary">
                            <%=isEdit ? "수정" : "등록" %>
                        </button>
                    </div>
                </div>
            </div>
        </form>
    </div>
</main>
<%@ include file="/inc/bottom.jsp" %>