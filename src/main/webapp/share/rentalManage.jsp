<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.share.*" %>
<%
/* 화면 16 · 신청·반납 처리   담당 : 쉐어 ②
   기능 : RNT-02 ~ RNT-09, MYP-06 / 테이블 : rental, item, return_alert
   ── 승인할 때 item 1대를 고른다. 이때 item.status 가 ABLE → RENT 로 바뀐다.
   ── 반납 처리하면 RENT → CHECK(점검) 또는 ABLE 로 돌아간다. */
   
request.setAttribute("menu",  "share");
request.setAttribute("title", "신청·반납 처리");
if (!"AGENCY".equals(session.getAttribute("typeKey"))) { response.sendRedirect(request.getContextPath()+"/index.jsp"); return; }
String st = request.getParameter("st");
if (st == null) st = "REQUESTED";

RentalMgr rmgr = new RentalMgr();
ProductMgr pmgr = new ProductMgr();
ItemMgr imgr = new ItemMgr();

int agencyNo = pmgr.getAgencyNo((String)session.getAttribute("idKey"));

/* 해당 기관의 연체 상태 갱신 */
rmgr.updateOverdueRental(agencyNo);

/* 연체 회원 신뢰등급 재산정 */
Vector<String> overdueMembers = rmgr.getOverdueMemberList(agencyNo);

for(String memberId : overdueMembers){
	rmgr.updateRentGrade(memberId);
}

/* 대여 목록 조회 */
Vector<RentalBean> rlist = rmgr.getRentalList(agencyNo);
   // 승인 : mgr.approve(rentalNo, itemNo) 안에서 rental.status='RENT', item.status='RENT' 를 함께 바꾼다
   // 반납 : mgr.doReturn(rentalNo, itemStatus)
%>
<%@ include file="/inc/top.jsp" %>

<script>
	/* 거절 팝업 JS */
	function openReject(rentalNo) {
	    document.getElementById("rejectRentalNo").value = rentalNo;
	    document.getElementById("rejectModal").style.display = "flex";
	}
	
	function closeReject() {
	    document.getElementById("rejectModal").style.display = "none";
	}
	
	/* 점검 팝업 JS */
	function openCheck(rentalNo, itemNo) {
	    document.getElementById("checkRentalNo").value = rentalNo;
	    document.getElementById("checkItemNo").value = itemNo;

	    document.getElementById("checkModal").style.display = "flex";
	}

	function closeCheck() {
	    document.getElementById("checkModal").style.display = "none";
	    document.getElementById("checkForm").reset();
	}
</script>

<style>
main{width:1200px;margin:0 auto;padding:30px 0 80px}
.tb{background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);overflow:hidden;box-shadow:0 5px 18px rgba(35,66,61,.035)}
table.list .nm3{font-weight:700}
table.list .sm{font-size:12px;color:#9ba7a4;display:block;margin-top:3px}
table.list .act2{display:flex;gap:6px;white-space:nowrap}
.sel{height:34px;border:1px solid #dce9e5;border-radius:8px;padding:0 9px;font-size:13px;
  background:#fff;color:var(--text);outline:0}
.late{color:var(--danger);font-weight:700}
.head2{display:flex;align-items:center;margin-bottom:16px}
.head2 .tabs{flex:1}
.head2 .srch{display:flex;gap:8px}
.head2 .srch input{height:40px;width:200px;border:1px solid #dce9e5;border-radius:var(--r-sm);
  padding:0 13px;font-size:14px;outline:0}
  
/* 거절 메시지 팝업 style */
.reject-modal{
  display:none;
  position:fixed;
  inset:0;
  background:rgba(0,0,0,.35);
  align-items:center;
  justify-content:center;
  z-index:1000;
}

.reject-box{
  width:420px;
  background:#fff;
  border-radius:var(--r-lg);
  padding:26px;
}

.reject-box h3{
  margin:0 0 8px;
}

.reject-box p{
  margin:0 0 16px;
  color:var(--sub);
  font-size:14px;
}

.reject-reason{
  width:100%;
  height:100px;
  box-sizing:border-box;
  resize:none;
  border:1px solid var(--line);
  border-radius:var(--r-sm);
  padding:12px;
  font-family:inherit;
  font-size:14px;
  outline:0;
}

.reject-buttons{
  display:flex;
  justify-content:flex-end;
  gap:8px;
  margin-top:16px;
}

/* 점검 처리 팝업 style */
.check-modal {
    display: none;
    position: fixed;
    inset: 0;
    background: rgba(0,0,0,.35);
    align-items: center;
    justify-content: center;
    z-index: 1000;
}

.check-box {
    width: 460px;
    background: #fff;
    border: 1px solid var(--line);
    border-radius: var(--r-lg);
    padding: 24px;
}

.check-box h3 {
    margin: 0 0 6px;
}

.check-desc {
    margin: 0 0 20px;
    color: var(--sub);
    font-size: 13px;
}

.check-box .field {
    margin-bottom: 18px;
}

.check-box textarea {
    width: 100%;
    min-height: 90px;
    box-sizing: border-box;
}

.check-actions {
    display: flex;
    justify-content: flex-end;
    gap: 8px;
    margin-top: 20px;
}
</style>

<section class="page-head">
  <div class="page-head-inner">
    <div class="crumb">복지용구 &nbsp;›&nbsp; <b>신청·반납 처리</b></div>
    <h1>신청과 반납 처리</h1>
    <p>승인하실 때 빌려드릴 실물 1대를 고르십니다. 고르신 물품은 바로 대여 중으로 바뀝니다.</p>
  </div>
</section>

<main>
  <div class="head2">
    <div class="tabs">
      <a class="<%= "REQUESTED".equals(st)?"on":"" %>" href="?st=REQUESTED">승인 대기</a>
      <a class="<%= "APPROVED".equals(st)?"on":"" %>" href="?st=APPROVED">수령 대기</a>
      <a class="<%= "RENTED".equals(st)?"on":"" %>"    href="?st=RENTED">대여 중</a>
      <a class="<%= "RETURNED".equals(st)?"on":"" %>"  href="?st=RETURNED">반납 예정</a>
      <a class="<%= "OVERDUE".equals(st)?"on":"" %>" href="?st=OVERDUE">연체 <b>1</b></a>
      <a class="<%= "DONE".equals(st)?"on":"" %>"    href="?st=DONE">완료</a>
    </div>
    <form class="srch" method="get">
      <input type="hidden" name="st" value="<%=st%>">
      <input type="text" name="keyword" placeholder="신청자 이름 또는 물품">
      <button type="submit" class="btn btn-ghost">찾기</button>
    </form>
  </div>

  <div class="tb">
    <table class="list">
      <thead>
        <tr>
          <th style="width:52px">번호</th>
          <th style="width:100px">물품</th>
          <th style="width:100px">신청자</th>
          <th style="width:200px">기간</th>
          <th style="width:90px">수령</th>
          <th style="width:80px">상태</th>
          <th style="width:230px">처리</th>
        </tr>
      </thead>
      <tbody>
      <!-- 승인 대기 : 실물을 고르고 승인 -->
      <%if("REQUESTED".equals(st)){
	      for(RentalBean rbean : rlist){ 
	      			if(!"REQUESTED".equals(rbean.getStatus())){
	      				continue;
	      			}
	      			
	      			ProductBean pbean = pmgr.getProduct(rbean.getProductNo());
	   %>
	      	<tr>
	      		<td><%=rbean.getRentalNo()%></td>
	      		<td>
	      			<span class="nm3"><%=pbean != null ? pbean.getItemName() : "-" %></span>
	      			<span class="sm"><%=pbean != null ? pbean.getCategory() : "-" %></span>
	      		</td>
	      		<td>
	      			<%=rbean.getUserName()%>
	      			<span class="sm"><%=rbean.getUserPhone()%></span>
	      		</td>
	      		<td>
	      			<%=rbean.getStartDate()%> ~ <%=rbean.getDueDate()%>
	      			<span class="sm"><%=rbean.getPeriodDays()%>일</span>
	      		</td>
	      		<td><span>-</span></td>
	      		<td><span class="badge b-yellow">승인 대기</span></td>
	      		<td>
	      			<%Vector<ItemBean> ilist = imgr.getItemList(rbean.getProductNo());%>
	      			<form class="act2" method="post" action="<%=request.getContextPath()%>/share/rentalProc.jsp">
	      				<input type="hidden" name="act" value="approve">
	      				<input type="hidden" name="rental_no" value="<%=rbean.getRentalNo()%>">
	      				<select class="sel" name="item_no" required>
	      					<option value="">실물 고르기</option>
	      					<%for(ItemBean ibean : ilist){ 
	      							if(!"AVAILABLE".equals(ibean.getStatus())) continue;
	      					%>
	      					<option value="<%=ibean.getItemNo()%>">
	      						<%=ibean.getMgmtNo()%>
	      						(<%=ibean.getGrade()%>)
	      					</option>
	      					<%}%>
	      				</select>
	      				<button type="submit" class="btn btn-primary btn-sm">승인</button>
	      				<button type="button" class="btn btn-ghost btn-sm" onclick="openReject(<%=rbean.getRentalNo()%>)">
	    					거절
						</button>
	      			</form>
	      		</td>
	      	</tr>
      <%
      		}
      	}
      %>
      
      <!-- 수령 대기 : 승인된 실물을 수령 처리 -->
      <%if("APPROVED".equals(st)){
	       for (RentalBean rbean : rlist) {
	    		if (!"APPROVED".equals(rbean.getStatus())) {
	        	continue;
	    		}
	
			    ProductBean pbean = pmgr.getProduct(rbean.getProductNo());
			    ItemBean ibean = imgr.getItem(rbean.getItemNo());
		  %>
		  	<tr>
		  		<td><%=rbean.getRentalNo()%></td>
		  		<td>
		  			<span class="nm3"><%=pbean != null ? pbean.getItemName() : "-" %></span>
		  			<span class="sm"><%=pbean != null ? pbean.getCategory() : "-" %></span>
		  		</td>
		  		<td>
		  			<%=rbean.getUserName()%>
		  			<span class="sm"><%=rbean.getUserPhone()%></span>
		  		</td>
		  		<td>
		  			<%=rbean.getStartDate()%> ~ <%=rbean.getDueDate()%>
	        		<span class="sm"><%=rbean.getPeriodDays()%>일</span>
		  		</td>
		  		<td>방문</td>
		  		<td><span class="badge b-mint">수령 대기</span></td>
		  		<td>
		  			<form method="post" action="<%=request.getContextPath()%>/share/rentalProc.jsp">
		  				<input type="hidden" name="act" value="receive">
		  				<input type="hidden" name="rental_no" value="<%=rbean.getRentalNo()%>">
		  				<input type="hidden" name="item_no" value="<%=rbean.getItemNo()%>">
		  				<button type="submit" class="btn btn-primary btn-sm">수령 처리</button>
		  			</form>
		  			<%if(ibean != null){ %>
		  				<span class="sm"><%=ibean.getMgmtNo()%>(<%=ibean.getGrade()%>)</span>
		  			<%}%>
		  		</td>
		  	</tr>
	  <%
	  		}
      	}
	  %>
	  
      <!-- 대여 중 : 반납 처리 -->
      <%if("RENTED".equals(st)){
      		for(RentalBean rbean : rlist){ 
      			if (!"RENTED".equals(rbean.getStatus())) {
      	            continue;
      	        }

      	        ProductBean pbean = pmgr.getProduct(rbean.getProductNo());
      	        ItemBean ibean = imgr.getItem(rbean.getItemNo());
      %>
      		<tr>
      			<td><%=rbean.getRentalNo()%></td>
      			<td>
      				<span class="nm3"><%=pbean != null ? pbean.getItemName() : "-"%></span>
      				<span class="sm"><%=pbean != null ? pbean.getCategory() : "-"%></span>
      			</td>
      			<td>
      				<%=rbean.getUserName()%>
      				<span class="sm"><%=rbean.getUserPhone()%></span>
      			</td>
      			<td>
      				<%=rbean.getStartDate()%> ~ <%=rbean.getDueDate()%>
      				<span class="sm"><%=rbean.getPeriodDays()%>일</span>
      			</td>
      			<td>방문</td>
      			<td><span class="badge b-yellow">대여 중</span></td>
      			<td>
      				<%if(ibean != null){ %>
      					<form class="act2" method="post" action="<%=request.getContextPath()%>/share/rentalProc.jsp">
      						<input type="hidden" name="act" value="return">
      						<input type="hidden" name="rental_no" value="<%=rbean.getRentalNo()%>">
      						<input type="hidden" name="item_no" value="<%=rbean.getItemNo()%>">
      						<span><%=ibean.getMgmtNo()%>(<%=ibean.getGrade()%>)</span>
      						<button type="submit" class="btn btn-primary btn-sm">반납 처리</button>
      					</form>
      				<%}%>
      			</td>
      		</tr>
      <%
      		}
      	}
      %>
      
      <!-- 점검 대기: 반납된 실물의 상태 점검 -->
      <%if("RETURNED".equals(st)){ 
      		for(RentalBean rbean : rlist){
      			if (!"RETURNED".equals(rbean.getStatus())) {
      	            continue;
      	        }

      	        ProductBean pbean = pmgr.getProduct(rbean.getProductNo());
      	        ItemBean ibean = imgr.getItem(rbean.getItemNo());

      	        if (ibean == null || !"CHECKING".equals(ibean.getStatus())) {
      	            continue;
      	        }
      %>
      		<tr>
      			<td><%=rbean.getRentalNo()%></td>
      			<td>
      				<span class="nm3"><%=pbean != null ? pbean.getItemName() : "-" %></span>
      				<span class="sm"><%=pbean != null ? pbean.getCategory() : "-" %></span>
      			</td>
      			<td><%=rbean.getUserName()%></td>
      			<td>
      				<%=rbean.getStartDate()%> ~ <%=rbean.getDueDate()%>
      				<span class="sm"><%=rbean.getPeriodDays()%>일</span>
      			</td>
      			<td>방문</td>
      			<td><span class="badge b-yellow">점검 대기</span></td>
      			<td>
      				<span><%=ibean.getMgmtNo()%>(<%=ibean.getGrade()%>)</span>
      				<button type="button" class="btn btn-primary btn-sm" onclick="openCheck(<%=rbean.getRentalNo()%>, <%=rbean.getItemNo()%>)">점검 처리</button>
      			</td>
      		</tr>
      <%
      		}
      	}
      %>

      <!-- 연체 -->
      <tr>
        
      </tr>
      </tbody>
    </table>
  </div>

  <div class="pager"><a class="on" href="#">1</a><a href="#">2</a><a href="#">다음</a></div>

  <p style="font-size:13px;color:var(--sub);margin-top:18px;line-height:1.8">
    반납일 3일 전과 당일, 그리고 연체된 날에 이용자에게 자동으로 알림이 갑니다(return_alert).
    자동 알림은 하루에 한 번, 같은 건에 대해 중복해서 보내지 않습니다.
  </p>
  
<!-- 거절 팝업 -->
<div id="rejectModal" class="reject-modal">
    <div class="reject-box">
        <h3>대여 신청 거절</h3>
        <p>거절 사유를 입력해주세요.</p>
        <form method="post" action="<%=request.getContextPath()%>/share/rentalProc.jsp">
            <input type="hidden" name="act" value="reject">
            <input type="hidden" name="rental_no" id="rejectRentalNo">
            <textarea name="reason" class="reject-reason" placeholder="거절 사유를 입력해주세요." required></textarea>
            <div class="reject-buttons">
                <button type="button" class="btn btn-ghost" onclick="closeReject()">취소</button>
                <button type="submit" class="btn btn-primary">거절</button>
            </div>
        </form>
    </div>
</div>

<!-- 점검 처리 팝업 -->
<div id="checkModal" class="check-modal">
    <div class="check-box">
        <h3>반납 실물 점검</h3>
        <p class="check-desc">반납된 실물의 상태를 확인하고 점검 결과를 입력해주세요.</p>
        <form id="checkForm" method="post" action="<%=request.getContextPath()%>/share/rentalProc.jsp">
            <input type="hidden" name="act" value="check">
            <input type="hidden" name="rental_no" id="checkRentalNo">
            <input type="hidden" name="item_no" id="checkItemNo">
            <div class="field">
                <label>점검 결과</label>
                <label>
                    <input type="radio" name="check_result" value="NORMAL" required>
                    <span>정상</span>
                </label>
                <label>
                    <input type="radio" name="check_result" value="REPAIR">
                    <span>수리 필요</span>
                </label>
                <label>
                    <input type="radio" name="check_result" value="DISCARDED">
                    <span>폐기</span>
                </label>
            </div>
            <div class="field">
                <label for="checkMemo">점검 비고</label>
                <textarea id="checkMemo" name="check_memo" maxlength="200" placeholder="점검 내용을 입력해주세요."></textarea>
            </div>
            <div class="field">
                <label>
                    <input type="checkbox" name="clean_yn" value="Y" required>
                    <span>소독 완료</span>
                </label>
            </div>
            <div class="check-actions">
                <button type="button" class="btn btn-ghost" onclick="closeCheck()">취소</button>
                <button type="submit" class="btn btn-primary">점검 완료</button>
            </div>
        </form>
    </div>
</div>
</main>

<%@ include file="/inc/bottom.jsp" %>
