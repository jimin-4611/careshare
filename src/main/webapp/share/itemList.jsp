<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.share.*" %>
<%
/* ════════════════════════════════════════════════════════════════
   화면 15 · 기관 물품 관리      담당 : 쉐어 ②
   기능 : ITM-01 ~ ITM-05
   테이블 : product, item
   ════════════════════════════════════════════════════════════════ */

request.setAttribute("menu",  "share");            // 헤더 메뉴 활성화
request.setAttribute("title", "보유 물품 관리");   // 브라우저 탭 제목

/* 로그인 확인 — 기관 회원만 들어올 수 있다 */
if (session.getAttribute("idKey") == null || !"AGENCY".equals(session.getAttribute("typeKey"))) {
	response.sendRedirect(request.getContextPath() + "/member/login.jsp");
	return;
}

/* 검색 조건 */
String category = request.getParameter("category");
if (category == null) category = "";
int nowPage = 1;
try { nowPage = Integer.parseInt(request.getParameter("nowPage")); } catch (Exception e2) {}

// Mgr 연결
ProductMgr pmgr = new ProductMgr();
ItemMgr imgr = new ItemMgr();

String memberId = (String)session.getAttribute("idKey");
int agencyNo = pmgr.getAgencyNo(memberId);
int totalRecord = pmgr.getProductCount(agencyNo, category);

int numPerPage = 5;
int pagePerBlock = 5;

int totalPage = 0;
int totalBlock = 0;
int nowBlock = 1;

int start = (nowPage * numPerPage) - numPerPage;

totalPage = (int)Math.ceil((double)totalRecord / numPerPage);
totalBlock = (int)Math.ceil((double)totalPage / pagePerBlock);
nowBlock = (int)Math.ceil((double)nowPage / pagePerBlock);

Vector<ProductBean> plist = pmgr.getProductList(agencyNo, category, start, numPerPage);
int[] sum = pmgr.getSummary(agencyNo);
int[] categoryCount = pmgr.getCategoryCount(agencyNo);

int selProductNo = 0;
if(request.getParameter("product_no") != null){
	selProductNo = Integer.parseInt(request.getParameter("product_no"));
} else if(plist.size() > 0) {
	selProductNo = plist.get(0).getProductNo();
}

String selProductName = "";
for(int i = 0; i < plist.size(); i++){
	 ProductBean pbean = plist.get(i);
	 
	 if(pbean.getProductNo() == selProductNo){
		 selProductName = pbean.getItemName();
		 break;
	 }
}

Vector<ItemBean> ilist = new Vector<ItemBean>();
if(selProductNo != 0){
	ilist = imgr.getItemList(selProductNo);
}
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
</style>

<section class="page-head">
  <div class="page-head-inner">
    <div style="flex:1">
      <div class="crumb">물품 관리 &nbsp;›&nbsp; <b>보유 물품</b></div>
      <h1>보유 물품 관리</h1>
      <p>제품은 모델 단위, 실물은 개별 1대입니다. 대여 가능 수량은 실물 상태로 계산됩니다.</p>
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

  <!-- ═══ 제품 목록 ═══ -->
  <div class="sec">
    <div class="sec-head">
      <div>
        <h2>제품 목록</h2>
        <p>행을 선택하면 아래에 그 제품의 실물 목록이 표시됩니다.</p>
      </div>
    </div>
    
    <div class="tabs">
			<a class="<%="".equals(category) ? "on" : ""%>" href="?category=">전체 
				<span class="n"><%=categoryCount[0]%></span>
			</a> 
			<a class="<%="이동 보조".equals(category) ? "on" : ""%>"
				href="?category=이동 보조"> 이동 보조 <span class="n"><%=categoryCount[1]%></span>
			</a> 
			<a class="<%="배변 관련".equals(category) ? "on" : ""%>"
				href="?category=배변 관련"> 배변 관련 <span class="n"><%=categoryCount[2]%></span>
			</a> 
			<a class="<%="목욕 관련".equals(category) ? "on" : ""%>"
				href="?category=목욕 관련"> 목욕 관련 <span class="n"><%=categoryCount[3]%></span>
			</a> 
			<a class="<%="침대 · 침구".equals(category) ? "on" : ""%>"
				href="?category=침대 · 침구"> 침대 · 침구 <span class="n"><%=categoryCount[4]%></span>
			</a> 
			<a class="<%="보행 보조".equals(category) ? "on" : ""%>"
				href="?category=보행 보조"> 보행 보조 <span class="n"><%=categoryCount[5]%></span>
			</a> 
			<a class="<%="자세 유지".equals(category) ? "on" : ""%>"
				href="?category=자세 유지"> 자세 유지 <span class="n"><%=categoryCount[6]%></span>
			</a>
		</div>

    <table class="list">
    	<thead>
	        <tr>
	          <th style="width:230px">제품</th>
	          <th style="width:110px">분류</th>
	          <th style="width:130px">모델 · 규격</th>
	          <th style="width:104px" class="r">월 대여료</th>
	          <th style="width:80px"  class="c">급여</th>
	          <th style="width:110px" class="c">보유 / 가능</th>
	          <th style="width:150px" class="r">관리</th>
	        </tr>
      </thead>
      <tbody>
		<% for (int i = 0; i < plist.size(); i++) {
	    		ProductBean pbean = plist.get(i);
	    		boolean sel = (pbean.getProductNo() == selProductNo);
	    		int[] itemCount = imgr.getItemCount(pbean.getProductNo());
		%>
		    <tr class="<%=sel ? "on" : ""%>"
		        onclick="location.href='?product_no=<%=pbean.getProductNo()%>&category=<%=category%>'">
		        <td>
		            <div class="pname">
		                <span>
		                    <b><%=pbean.getItemName()%></b>
		                    <small><%=pbean.getMaker()%></small>
		                </span>
		            </div>
		        </td>
		        <td><%=pbean.getCategory()%></td>
		        <td><%=pbean.getModelName()%> · <%=pbean.getSpec()%></td>
		        <td class="r">
		            <b><%=String.format("%,d", pbean.getRentFee())%>원</b>
		        </td>
		        <td class="c">
		            <span class="badge <%= "Y".equals(pbean.getBenefitYn()) ? "b-yellow" : "b-gray" %>">
		                <%= "Y".equals(pbean.getBenefitYn()) ? "적용" : "미적용" %>
		            </span>
		        </td>
		        <td class="c"><%=itemCount[0]%>대 / 
		        	<b><span style="color:var(--mint-dark); font-weight:700;">
						<%=itemCount[1]%>대
    				</span></b>
    			</td>
		        <td class="r">
		            <div class="act">
							<a class="btn btn-ghost btn-sm"
								href="?product_no=<%=pbean.getProductNo()%>&category=<%=category%>"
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
	
    <%-- TODO : 페이징도 Mgr 의 전체 건수로 계산한다. ch15 페이징 코드를 그대로 쓰면 된다 --%>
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
	      <div>
	        <h2>실물 목록 — <%=selProductName%></h2>
	        <p>대여 가능 수량은 이 목록의 상태로 자동 계산됩니다. 사진은 필수입니다.</p>
	      </div>
	      <a class="btn btn-ghost btn-sm" href="<%=request.getContextPath()%>/share/itemForm.jsp">+ 실물 추가 (묶음 등록)</a>
	    </div>
	    <%if(ilist.size() == 0){ %>
	    	<div class="empty">
	    		<p>등록된 실물이 없습니다.</p>
	    		<span>이 제품의 실물을 등록해 주세요.</span>
	    	</div>
	    <%} else {%>
		    <table class="list">
		      <thead>
		        <tr>
		          <th style="width:120px">관리번호</th>
		          <th style="width:70px"  class="c">등급</th>
		          <th style="width:110px" class="c">상태</th>
		          <th style="width:120px">최근 소독일</th>
		          <th style="width:140px">대여자</th>
		          <th style="width:120px">반납 예정일</th>
		          <th class="r">처리</th>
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
						} else if ("RENTED".equals(item.getStatus())) {
							status = "대여 중";
						} else if ("CHECKING".equals(item.getStatus())) {
							status = "점검 중";
						} else if ("REPAIR".equals(item.getStatus())) {
							status = "수리 중";
						} else {
							status = item.getStatus();
						}
						
						String[] rentalInfo = null;
						if("RENTED".equals(item.getStatus())){
							rentalInfo = imgr.getRentalInfo(item.getItemNo());
						}
				%>
					<tr>
						<td><b><%=item.getMgmtNo()%></b></td>
						<td class="c"><span class="badge b-mint"><%=grade%></span></td>
						<td class="c"><span class="badge"><%=status%></span></td>
						<td><%=item.getLastCleanDate()%></td>
						<td class="c"><%=rentalInfo != null && rentalInfo[0] != null ? rentalInfo[0] : "-"%></td>
						<td class="c"><%=rentalInfo != null && rentalInfo[1] != null ? rentalInfo[1] : "-" %></td>
						<td class="r">
							<div class="act">
							<%if("RENTED".equals(item.getStatus()) && rentalInfo != null && rentalInfo[2] != null){ %>
								<a class="btn btn-ghost btn-sm"
									href="<%=request.getContextPath()%>/share/rentalManage.jsp?rental_no=<%=rentalInfo[2]%>">
									반납 처리 
								</a>
							<%}else if("CHECKING".equals(item.getStatus())){ %>
								<a class="btn btn-ghost btn-sm"
									href="<%=request.getContextPath()%>/share/rentalManage.jsp?item_no=<%=item.getItemNo()%>">
									점검 완료 </a>
							<%}else if("REPAIR".equals(item.getStatus())){ %>
								<a class="btn btn-ghost btn-sm"
									href="<%=request.getContextPath()%>/share/itemForm.jsp?no=<%=item.getItemNo()%>">
									수리 완료
								</a>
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
    <input type="hidden" name="category" value="<%=category%>">
</form>
</main>
<%@ include file="/inc/bottom.jsp" %>
