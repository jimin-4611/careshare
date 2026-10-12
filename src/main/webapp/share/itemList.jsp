<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.share.*" %>
<%@ page import="careshare.common.*" %>

<%!
private String escapeHtml(String value) {
    if (value == null) return "";
    return value
        .replace("&", "&amp;")
        .replace("<", "&lt;")
        .replace(">", "&gt;")
        .replace("\"", "&quot;")
        .replace("'", "&#39;");
}
%>

<%
/* ════════════════════════════════════════════════════════════════
   화면 15 · 기관 물품 관리      담당 : 쉐어 ②
   기능 : ITM-01 ~ ITM-05
   테이블 : product, item
   ════════════════════════════════════════════════════════════════ */

request.setAttribute("menu",  "agency");            // 헤더 메뉴 활성화
request.setAttribute("title", "보유 물품 관리");   // 브라우저 탭 제목

/* 로그인 확인 — 기관 회원만 들어올 수 있다 */
if (session.getAttribute("idKey") == null || !"AGENCY".equals(session.getAttribute("typeKey"))) {
	response.sendRedirect(request.getContextPath() + "/member/login.jsp");
	return;
}

/* 대상 유형 검색 조건 */
String targetType = request.getParameter("target_type");

/* 허용된 대상 유형만 사용 */
if (!"SENIOR".equals(targetType) && !"DISABLED".equals(targetType) && !"INFANT".equals(targetType)) {
    targetType = "";
}

int nowPage = 1;
try { nowPage = Integer.parseInt(request.getParameter("nowPage")); } catch (Exception e2) {}

// Mgr 연결
ProductMgr pmgr = new ProductMgr();
ItemMgr imgr = new ItemMgr();

String memberId = (String)session.getAttribute("idKey");
int agencyNo = pmgr.getAgencyNo(memberId);
int totalRecord = pmgr.getProductCount(agencyNo, targetType);

int numPerPage = 5;
int pagePerBlock = 5;

int totalPage = 0;
int totalBlock = 0;
int nowBlock = 1;

int start = (nowPage * numPerPage) - numPerPage;

totalPage = (int)Math.ceil((double)totalRecord / numPerPage);
totalBlock = (int)Math.ceil((double)totalPage / pagePerBlock);
nowBlock = (int)Math.ceil((double)nowPage / pagePerBlock);

Vector<ProductBean> plist = pmgr.getProductList(agencyNo, targetType, start, numPerPage);
int[] sum = pmgr.getSummary(agencyNo);

Map<String, Integer> targetTypeCount = pmgr.getTargetTypeCount(agencyNo);

int seniorCount = targetTypeCount.get("SENIOR") != null
        ? targetTypeCount.get("SENIOR") : 0;

int disabledCount = targetTypeCount.get("DISABLED") != null
        ? targetTypeCount.get("DISABLED") : 0;

int infantCount = targetTypeCount.get("INFANT") != null
        ? targetTypeCount.get("INFANT") : 0;

int totalTargetCount = seniorCount + disabledCount + infantCount;

int selProductNo = 0;
String productNoParam = request.getParameter("product_no");

/* product_no가 실제 숫자값으로 전달된 경우에만 선택 제품 번호로 사용 */
if (productNoParam != null && !productNoParam.trim().isEmpty()) {
    try {
        selProductNo = Integer.parseInt(productNoParam);
    } catch (NumberFormatException e) {
        selProductNo = 0;
    }
}

/* 선택 제품이 없으면 현재 페이지의 첫 번째 제품을 기본 선택 */
if (selProductNo == 0 && plist.size() > 0) {
    selProductNo = plist.get(0).getProductNo();
}

String selProductName = "";

if (selProductNo != 0) {
    ProductBean selProduct = pmgr.getProduct(selProductNo);

    /*
     * 다른 기관의 제품 번호를 직접 입력한 경우
     * 해당 제품의 실물 목록을 조회하지 않도록 차단
     */
    if (selProduct == null || selProduct.getAgencyNo() != agencyNo) {
        selProductNo = 0;
    } else {
        selProductName = selProduct.getItemName();
    }
}

Vector<ItemBean> ilist = new Vector<ItemBean>();
if (selProductNo != 0) ilist = imgr.getItemList(selProductNo);

PageText pageTxt = new PageText("share/itemlist", "ADMIN".equals(session.getAttribute("typeKey")));
%>
<%@ include file="/inc/top.jsp" %>
<script>
	function pageing(page){
		document.pageFrm.nowPage.value = page;
		document.pageFrm.submit();
	}

	function sendBlock(block){
		document.pageFrm.nowPage.value = <%=pagePerBlock%> * (block - 1) + 1;
		document.pageFrm.submit();
	}
	
	let repairItemNo = 0;
	let repairProductNo = 0;

	/* 수리·소독 완료 팝업 열기 */
	function openRepairModal(itemNo, productNo) {
	    repairItemNo = itemNo;
	    repairProductNo = productNo;

	    document.getElementById("repairModal").style.display = "flex";
	}

	/* 수리·소독 완료 팝업 닫기 */
	function closeRepairModal() {
	    document.getElementById("repairModal").style.display = "none";

	    repairItemNo = 0;
	    repairProductNo = 0;
	}

	/* 수리·소독 완료 처리 */
	function completeRepair() {
	    if (repairItemNo <= 0 || repairProductNo <= 0) {
	        return;
	    }

	    const cleanDate = document.getElementById("repairCleanDate").value;

	    if (!cleanDate) {
	        alert("소독일을 선택해 주세요.");
	        return;
	    }

	    location.href =
	        "<%=request.getContextPath()%>/share/itemProc.jsp"
	        + "?act=repairComplete"
	        + "&item_no=" + repairItemNo
	        + "&product_no=" + repairProductNo
	        + "&clean_date=" + encodeURIComponent(cleanDate);
	}
</script>

<style>
/* 이 화면 전용 — 요약 타일(.sum)은 기관 대시보드·마이페이지에서도 쓰므로
   팀장이 careshare.css 로 옮길 예정이다. 옮겨지면 이 블록에서 지운다. */
.sec{margin-bottom:30px}
.sec-head{display:flex;align-items:flex-end;justify-content:space-between;margin-bottom:14px}
.sec-head h2{margin:0;font-size:19px}
.sec-head p{margin:5px 0 0;font-size:13px;color:var(--sub)}
.thumb-sm{width:44px;height:44px;border-radius:11px;flex:none;
  background:linear-gradient(145deg,#edf7f5,#f7f5ef);display:grid;place-items:center;color:#7d9b95}
.pname{display:flex;align-items:center;gap:11px}
.pname b{font-size:14px;display:block}
.pname small{font-size:12px;color:#8a9694;display:block;margin-top:2px}
.act{display:flex;gap:6px;justify-content:flex-end}
.page-head-inner{display:flex;align-items:flex-end}

/* 수리·소독 완료 팝업 */
.repair-modal {
    display: none;
    position: fixed;
    inset: 0;
    background: rgba(0, 0, 0, .35);
    align-items: center;
    justify-content: center;
    z-index: 1000;
}

.repair-box {
    width: 420px;
    background: #fff;
    border: 1px solid var(--line);
    border-radius: var(--r-lg);
    padding: 24px;
}

.repair-box h3 {
    margin: 0 0 6px;
}

.repair-desc {
    margin: 0 0 20px;
    color: var(--sub);
    font-size: 13px;
    line-height: 1.6;
}

.repair-actions {
    display: flex;
    justify-content: flex-end;
    gap: 8px;
    margin-top: 20px;
}
</style>

<section class="page-head">
  <div class="page-head-inner">
    <div style="flex:1">
      <div class="crumb">물품 관리 &nbsp;›&nbsp; <b>보유 물품</b></div>
      <h1><%=pageTxt.text("share.itemlist.head.title")%></h1>
      <p><%=pageTxt.text("share.itemlist.head.desc")%></p>
    </div>
    <a class="btn btn-primary" href="<%=request.getContextPath()%>/share/productForm.jsp">+ 제품 등록</a>
  </div>
</section>

<main class="wrap">

  <!-- ═══ 요약 ═══ -->
  <div class="sum">
    <div><b><%=sum[0]%></b><span>등록 제품</span></div>
    <div><b><%=sum[1]%></b><span>보유 실물</span></div>
    <div><b><%=sum[2]%></b><span>대여 가능</span></div>
    <div><b><%=sum[3]%></b><span>대여 중</span></div>
    <div class="warn"><b><%=sum[4]%></b><span>점검·수리 중</span></div>
  </div>

  <!--  제품 목록 -->
  <div class="sec">
    <div class="sec-head">
      <div>
        <h2><%=pageTxt.text("share.itemlist.product.title")%></h2>
        <p><%=pageTxt.text("share.itemlist.product.desc")%></p>
      </div>
    </div>
    
    <div class="tabs">
	    <a class="tab <%=targetType.equals("") ? "on" : ""%>" href="?target_type=">전체 <b>(<%=sum[0]%>)</b></a>
	    <a class="tab <%=targetType.equals("SENIOR") ? "on" : ""%>" href="?target_type=SENIOR">어르신 복구용구 <b>(<%=seniorCount%>)</b></a>
    	<a class="tab <%=targetType.equals("DISABLED") ? "on" : ""%>" href="?target_type=DISABLED">장애인 보조기기 <b>(<%=disabledCount%>)</b></a>
    	<a class="tab <%=targetType.equals("INFANT") ? "on" : ""%>" href="?target_type=INFANT">영유아 용품 <b>(<%=infantCount%>)</b></a>
	</div>

    <table class="list">
    	<thead>
	        <tr>
	          <th style="width: 100px">제품</th>
	          <th style="width: 120px">분류</th>
	          <th style="width: 200px">모델 · 규격</th>
	          <th style="width: 100px">월 대여료</th>
	          <th style="width: 100px">급여</th>
	          <th style="width: 100px">보유 / 가능</th>
	          <th style="width: 50px">관리</th>
	        </tr>
      </thead>
      <tbody>
		<% for (int i = 0; i < plist.size(); i++) {
	    		ProductBean pbean = plist.get(i);
	    		boolean sel = (pbean.getProductNo() == selProductNo);
	    		int[] itemCount = imgr.getItemCount(pbean.getProductNo());
		%>
			<!-- 제품 행 클릭 시 해당 제품의 실물 목록을 표시하고 현재 페이지 유지 -->
		    <tr class="<%=sel ? "on" : ""%>"
		        onclick="location.href='<%=request.getContextPath()%>/share/itemList.jsp?product_no=<%=pbean.getProductNo()%>&target_type=<%=targetType%>&nowPage=<%=nowPage%>#item-section'">
		        <td>
		            <div class="pname">
		                <%-- 제품 대표 사진 썸네일 — 사진이 없으면 빈 칸으로 둔다 --%>
		                <span class="thumb-sm" style="overflow:hidden">
		                    <img src="<%=request.getContextPath()%>/share/productImage.jsp?product_no=<%=pbean.getProductNo()%>"
		                         alt="" style="width:100%;height:100%;object-fit:cover"
		                         onerror="this.remove();">
		                </span>
		                <span>
		                    <b><%=escapeHtml(pbean.getItemName())%></b>
		                    <small><%=escapeHtml(pbean.getMaker())%></small>
		                </span>
		            </div>
		        </td>
		        <td><%=escapeHtml(pbean.getCategory())%></td>
		        <td><%=escapeHtml(pbean.getModelName())%> · <%=escapeHtml(pbean.getSpec())%></td>
		        <td>
		            <b><%=String.format("%,d", pbean.getRentFee())%>원</b>
		        </td>
		        <td>
		            <span class="badge <%= "Y".equals(pbean.getBenefitYn()) ? "b-yellow" : "b-gray" %>">
		                <%= "Y".equals(pbean.getBenefitYn()) ? "적용" : "미적용" %>
		            </span>
		        </td>
		        <td><%=itemCount[0]%>대 / 
		        	<b><span style="color:var(--mint-dark); font-weight:700;">
						<%=itemCount[1]%>대
    				</span></b>
    			</td>
		        <td>
		            <div class="act">
		            		<!-- 제품 행 클릭과 동일한 선택 상태를 사용 -->
							<a class="btn btn-ghost btn-sm"
								href="<%=request.getContextPath()%>/share/itemList.jsp?product_no=<%=pbean.getProductNo()%>&target_type=<%=targetType%>&nowPage=<%=nowPage%>#item-section"
								onclick="event.stopPropagation();"> 실물 관리 
							</a> 
							<a
								class="btn btn-ghost btn-sm"
								href="<%=request.getContextPath()%>/share/productForm.jsp?no=<%=pbean.getProductNo()%>"
								onclick="event.stopPropagation();"> 수정 
							</a>
						</div>
		        </td>
		    </tr>
		<%}%>
		</tbody>
	</table>
	
	<div class="pager">
		<!-- 이전 블럭 -->
		<%if (nowBlock > 1) {%>
			<a href="javascript:sendBlock('<%=nowBlock - 1%>')"> 이전 </a>
		<%}%>
		
		<!-- 페이지 번호 -->
		<%
			int pageStart = (nowBlock - 1) * pagePerBlock + 1;
			int pageEnd = (pageStart + pagePerBlock) <= totalPage ? pageStart + pagePerBlock : totalPage + 1;
			for (; pageStart < pageEnd; pageStart++) {
		%>
			<a class="<%=pageStart == nowPage ? "on" : ""%>"
				href="javascript:pageing('<%=pageStart%>')"> <%=pageStart%>
			</a>
		<%}%>

		<!-- 다음 블럭 -->
		<%if (totalBlock > nowBlock) {%>
			<a href="javascript:sendBlock('<%=nowBlock + 1%>')"> 다음 </a>
		<%}%>
	</div>

	<!-- ═══ 실물 목록 ═══ -->
	<%if (plist.size() > 0) {%>
	  <div class="sec">
	    <div class="sec-head">
	      <div id="item-section">
	        <h2><%=pageTxt.text("share.itemlist.item.title")%> — <%=escapeHtml(selProductName)%></h2>
	        <p><%=pageTxt.text("share.itemlist.item.desc")%></p>
	      </div>
	      	<!-- 실물 등록 후 현재 제품 목록 페이지로 돌아오기 위한 정보 전달 -->
			<a class="btn btn-ghost btn-sm"
				href="<%=request.getContextPath()%>/share/itemForm.jsp?product_no=<%=selProductNo%>&nowPage=<%=nowPage%>&target_type=<%=targetType%>">
				+ 실물 추가 (묶음 등록)
			</a>
		  </div>
	    <%if(ilist.size() == 0){ %>
	    	<div class="empty">
	    		<p><%=pageTxt.text("share.itemlist.item.empty.title")%></p>
	    		<span><%=pageTxt.text("share.itemlist.item.empty.desc")%></span>
	    	</div>
	    <%} else {%>
		    <table class="list">
		      <thead>
		        <tr>
		          <th style="width:130px">관리번호</th>
		          <th style="width:70px">등급</th>
		          <th style="width:110px">상태</th>
		          <th style="width:120px">최근 소독일</th>
		          <th style="width:120px">대여자</th>
		          <th style="width:120px">반납 예정일</th>
		          <th style="width:100px;">처리</th>
		        </tr>
		      </thead>
		      <tbody>
				<% for (int i = 0; i < ilist.size(); i++) {
						ItemBean item = ilist.get(i);
						String grade = "";
						if ("H".equals(item.getGrade())) {
							grade = "상";
						} else if ("M".equals(item.getGrade())) {
							grade = "중";
						} else if ("L".equals(item.getGrade())) {
							grade = "하";
						}
						
						String status = "";
						if ("AVAILABLE".equals(item.getStatus())) {
							status = "대여 가능";
						} else if ("RESERVED".equals(item.getStatus())) {
							status = "예약 중";
						}else if ("RENTED".equals(item.getStatus())) {
							status = "대여 중";
						}else if ("CHECKING".equals(item.getStatus())) {
							status = "점검 중";
						} else if ("REPAIR".equals(item.getStatus())) {
							status = "수리 중";
						}else if ("DISCARDED".equals(item.getStatus())) {
							status = "폐기"; 
						}else {
							status = item.getStatus();
						}
						
						String[] rentalInfo = null;
						if("RENTED".equals(item.getStatus())){
							rentalInfo = imgr.getRentalInfo(item.getItemNo());
						}
				%>
					<tr>
						<td><b><%=escapeHtml(item.getMgmtNo())%></b></td>
						<td><span class="badge b-mint"><%=grade%></span></td>
						<td><span class="badge"><%=escapeHtml(status)%></span></td>
						<td><%=escapeHtml(item.getLastCleanDate())%></td>
						<td><%=escapeHtml(rentalInfo != null && rentalInfo[0] != null ? rentalInfo[0] : "-")%></td>
						<td><%=escapeHtml(rentalInfo != null && rentalInfo[1] != null ? rentalInfo[1] : "-")%></td>
						<td>
							<div class="act">
							<%if("RENTED".equals(item.getStatus()) && rentalInfo != null && rentalInfo[2] != null){ %>
								<a class="btn btn-ghost btn-sm"
									href="<%=request.getContextPath()%>/share/rentalManage.jsp?st=RENTED&rental_no=<%=rentalInfo[2]%>">
									반납 처리 
								</a>
							<%}else if("REPAIR".equals(item.getStatus())){ %>
								<button type="button" class="btn btn-ghost btn-sm" onclick="openRepairModal(<%=item.getItemNo()%>, <%=item.getProductNo()%>)">
									수리·소독 완료
								</button>
							<%}else {%>
								<a class="btn btn-ghost btn-sm"
									href="<%=request.getContextPath()%>/share/itemForm.jsp?no=<%=item.getItemNo()%>">
									수정
								</a>
							<%}%>
							</div>
						</td>
					</tr>
					<%}%>
				</tbody>
	    	</table>
	    <%}%>
	  </div>
	<%}%>
	<form name="pageFrm" method="get">
    <input type="hidden" name="nowPage" value="<%=nowPage%>">
    <input type="hidden" name="target_type" value="<%=targetType%>">
</form>
</main>

<!-- 수리·소독 완료 모달 -->
<div id="repairModal" class="repair-modal">
    <div class="repair-box">
        <h3><%=pageTxt.text("share.itemlist.repair.title")%></h3>
        <p class="repair-desc">
            <%=pageTxt.text("share.itemlist.repair.desc")%>
        </p>
        <div class="field" style="margin-top: 16px;">
        	<label for="repairCleanDate">소독일</label>
        	<input type="date" id="repairCleanDate" max="<%=java.time.LocalDate.now()%>" value="<%=java.time.LocalDate.now()%>">
        	<div class="hint">소독을 완료한 날짜를 선택해 주세요.</div>
        </div>
        <div class="repair-actions">
            <button type="button" class="btn btn-ghost btn-sm" onclick="closeRepairModal()">
                취소
            </button>
            <button type="button" class="btn btn-primary btn-sm" onclick="completeRepair()">
                완료 처리
            </button>
        </div>
    </div>
</div>

<%@ include file="/inc/bottom.jsp" %>
