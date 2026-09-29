<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.share.*" %>
<%
/* 화면 14 · 기관 대시보드   담당 : 쉐어 ②
   기능 : AGN-03, AGN-04 / 테이블 : agency, product, item, rental, return_alert
   ── 기관이 로그인하면 처음 보는 화면. 오늘 할 일이 맨 위에 온다. */
request.setAttribute("menu",  "share");
request.setAttribute("title", "기관 대시보드");
if (!"AGENCY".equals(session.getAttribute("typeKey"))) {
	response.sendRedirect(request.getContextPath() + "/index.jsp");
	return;
}

String loginId = (String) session.getAttribute("idKey");

ProductMgr pmgr = new ProductMgr();
ItemMgr imgr = new ItemMgr();
RentalMgr rmgr = new RentalMgr();

int agencyNo = pmgr.getAgencyNo(loginId);
int[] summary = pmgr.getSummary(agencyNo);
Map<String, Integer> categoryCount = pmgr.getCategoryCount(agencyNo);

Vector<ProductBean> plist = pmgr.getProductList(agencyNo);
Vector<RentalBean> rlist = rmgr.getReturnSchedule(agencyNo);

/* TODO (쉐어 ②)
   AgencyMgr mgr = new AgencyMgr();
   int waitCnt   = mgr.countRental(agencyNo, "WAIT");     // 승인 기다리는 신청
   int todayRtn  = mgr.countReturnToday(agencyNo);        // 오늘 반납 예정
   int overdue   = mgr.countOverdue(agencyNo);            // 연체
   int qnaCnt    = mgr.countQnaNoAnswer(agencyNo);        // 답 없는 질문
   Vector<RentalBean> recent = mgr.listRecent(agencyNo, 5); */
%>
<%@ include file="/inc/top.jsp" %>

<style>
main{width:1200px;margin:0 auto;padding:32px 0 80px}
.kpi{display:grid;grid-template-columns:repeat(4,1fr);gap:14px;margin-bottom:26px}
.k{background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);padding:22px 24px;
  text-decoration:none;color:inherit;display:block;box-shadow:0 5px 18px rgba(35,66,61,.035)}
.k:hover{border-color:#c7e2dc}
.k .lb{font-size:13px;color:var(--sub);margin-bottom:9px}
.k .nm{font-size:34px;font-weight:800;letter-spacing:-.05em;line-height:1;color:#263b37}
.k .nm small{font-size:14px;font-weight:400;color:#9ba7a4;margin-left:3px}
.k .go{font-size:12px;color:var(--mint-dark);margin-top:11px}
.k.alert{border-color:#f0cdbd;background:#fdf7f4}
.k.alert .nm{color:#b5613a}
.k.alert .go{color:#b5613a}
.k.todo{border-color:#bfe4dc;background:var(--mint-soft)}
.k.todo .nm{color:var(--mint-dark)}
.two{display:flex;gap:20px;margin-bottom:26px}
.panel{flex:1;background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);overflow:hidden;box-shadow:0 5px 18px rgba(35,66,61,.035)}
.panel h2{margin:0;padding:18px 22px;font-size:16px;border-bottom:1px solid var(--line);
  display:flex;align-items:center}
.panel h2 a{margin-left:auto;font-size:13px;font-weight:400;color:var(--mint-dark);text-decoration:none}
.panel .r{display:flex;align-items:center;gap:13px;padding:15px 22px;border-bottom:1px solid #f0f4f3}
.panel .r:last-child{border-bottom:0}
.panel .r .t{flex:1;min-width:0}
.panel .r .t b{font-size:14px;display:block;margin-bottom:3px}
.panel .r .t small{font-size:12px;color:var(--sub)}
.panel .r .d{font-size:12px;color:#9ba7a4;flex:none}
.empty2{padding:36px 22px;text-align:center;color:#9ba7a4;font-size:14px}
.bar{background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);padding:22px 24px;box-shadow:0 5px 18px rgba(35,66,61,.035)}
.bar h2{margin:0 0 18px;font-size:16px}
.brow{display:flex;align-items:center;gap:12px;margin-bottom:12px;font-size:13px}
.brow .nm2{width:110px;flex:none;color:#44544f}
.brow .track{flex:1;height:22px;background:#f0f4f3;border-radius:6px;overflow:hidden;display:flex}
.brow .track i{display:block;height:100%;font-style:normal}
.brow .track i.able{background:var(--mint)}
.brow .track i.rent{background:#f0b429}
.brow .track i.fix{background:#d9dfdd}
.brow .vv{width:120px;flex:none;text-align:right;color:#9ba7a4}
.leg{display:flex;gap:18px;font-size:12px;color:var(--sub);margin-top:16px;padding-top:14px;
  border-top:1px solid #f4f7f6}
.leg span{display:flex;align-items:center;gap:6px}
.leg i{width:11px;height:11px;border-radius:3px;font-style:normal}
</style>

<section class="page-head">
  <div class="page-head-inner">
    <h1>해운대복지용구센터</h1>
    <p>오늘 처리하실 일과 물품 현황입니다.</p>
  </div>
</section>

<main>
  <div class="kpi">
    <a class="k todo" href="<%=request.getContextPath()%>/share/rentalManage.jsp?st=WAIT">
      <div class="lb">승인 기다리는 신청</div>
      <div class="nm">4<small>건</small></div>
      <div class="go">지금 처리하기</div>
    </a>
    <a class="k" href="<%=request.getContextPath()%>/share/rentalManage.jsp?st=RETURN">
      <div class="lb">오늘 반납 예정</div>
      <div class="nm">2<small>건</small></div>
      <div class="go">반납 처리로 가기</div>
    </a>
    <a class="k alert" href="<%=request.getContextPath()%>/share/rentalManage.jsp?st=OVERDUE">
      <div class="lb">연체</div>
      <div class="nm">1<small>건</small></div>
      <div class="go">연락하기</div>
    </a>
    <a class="k" href="<%=request.getContextPath()%>/share/qnaManage.jsp">
      <div class="lb">답 없는 질문</div>
      <div class="nm">3<small>건</small></div>
      <div class="go">답변하기</div>
    </a>
  </div>

  <div class="two">
  	 <div class="panel">
      <h2>최근 신청 <a href="<%=request.getContextPath()%>/share/rentalManage.jsp">모두 보기</a></h2>
      <%-- TODO : for (RentalBean r : recent) { ... } --%>
      <div class="r">
        <span class="badge b-yellow">승인 대기</span>
        <span class="t"><b>수동 휠체어 · 이○○</b><small>1개월 · 방문 수령 · 10월 1일 희망</small></span>
        <span class="d">10분 전</span>
      </div>
      <div class="r">
        <span class="badge b-yellow">승인 대기</span>
        <span class="t"><b>전동 침대 · 박○○</b><small>3개월 · 배송 · 설치 문의 있음</small></span>
        <span class="d">1시간 전</span>
      </div>
      <div class="r">
        <span class="badge b-mint">대여 중</span>
        <span class="t"><b>보행 보조기 · 최○○</b><small>1개월 · 반납 예정 10월 20일</small></span>
        <span class="d">어제</span>
      </div>
      <div class="r">
        <span class="badge b-gray">반납 완료</span>
        <span class="t"><b>수동 휠체어 · 정○○</b><small>점검 필요</small></span>
        <span class="d">2일 전</span>
      </div>
    </div>
    
	<div class="panel">
		<h2>반납 예정 <a href="<%=request.getContextPath()%>/share/rentalManage.jsp?st=RETURN">모두 보기</a></h2>
			<%if (rlist.isEmpty()) {%>
					<div class="empty2">반납 예정인 대여가 없습니다.</div>
			<%} else {
					for (RentalBean rbean : rlist) {
			%>
			<div class="r">
				<%if ("OVERDUE".equals(rbean.getStatus())) {%>
					<span class="badge b-danger">연체</span>
				<%} else {%>
					<span class="badge b-yellow">반납 예정</span>
				<%}%>
				<span class="t"> 
					<b><%=rbean.getItemName()%> · <%=rbean.getUserName()%></b>
					<small> <%=rbean.getUserPhone()%> · 반납일 <%=rbean.getDueDate()%></small>
				</span> 
				<span class="d"><%=rbean.getDueDate()%></span>
			</div>
			<%
					}
				}
			%>
		</div>
	</div>

  <div class="bar">
    <h2>물품 현황</h2>
    <%
    for (ProductBean pbean : plist) {
    	int[] itemCount = imgr.getItemCount(pbean.getProductNo());

    	int total = itemCount[0];
    	int available = itemCount[1];
    	int rented = itemCount[2];
    	int fixing = itemCount[3];

    	double availableWidth = 0;
    	double rentedWidth = 0;
    	double fixingWidth = 0;

    	if (total > 0) {
    		availableWidth = (available * 100.0) / total;
    		rentedWidth = (rented * 100.0) / total;
    		fixingWidth = (fixing * 100.0) / total;
    	}
    %>
			<div class="brow">
				<span class="nm2"><%=pbean.getItemName()%></span> 
				<span class="track"> 
				<i class="able" style="width:<%=availableWidth%>%"></i> 
				<i class="rent" style="width:<%=rentedWidth%>%"></i> 
				<i class="fix" style="width:<%=fixingWidth%>%"></i>
				</span> 
				<span class="vv"> <%=available%> / <%=rented%> / <%=fixing%>
					(<%=total%>대)
				</span>
			</div>
		<%}%>
    <div class="leg">
      <span><i style="background:var(--mint)"></i>빌릴 수 있음</span>
      <span><i style="background:#f0b429"></i>대여 중</span>
      <span><i style="background:#d9dfdd"></i>점검·수리</span>
    </div>
  </div>
</main>

<%@ include file="/inc/bottom.jsp" %>
