<%@page import="java.time.temporal.ChronoUnit"%>
<%@page import="java.time.LocalDateTime"%>
<%@page import="java.time.format.DateTimeFormatter"%>
<%@page import="careshare.community.BoardMgr"%>
<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.share.*" %>
<%@ page import="careshare.common.*" %>
<%@ page import="java.time.LocalDate" %>
<%@ page import="java.time.temporal.ChronoUnit" %>

<%-- HTML 특수문자를 이스케이프하여 화면에서 태그로 해석되지 않도록 처리 --%>
<%!
private String escapeHtml(String value) {
    if (value == null) return "";
    return value.replace("&", "&amp;")
                .replace("<", "&lt;")
                .replace(">", "&gt;")
                .replace("\"", "&quot;")
                .replace("'", "&#39;");
}
%>

<%
/* 화면 14 · 기관 대시보드   담당 : 쉐어 ②
   기능 : AGN-03, AGN-04 / 테이블 : agency, product, item, rental, return_alert
   ── 기관이 로그인하면 처음 보는 화면. 오늘 할 일이 맨 위에 온다. */
request.setAttribute("menu",  "dashboard"); // 기관 대시보드 메뉴 활성화
request.setAttribute("title", "기관 대시보드");
if (!"AGENCY".equals(session.getAttribute("typeKey"))) {
	response.sendRedirect(request.getContextPath() + "/index.jsp");
	return;
}

String loginId = (String) session.getAttribute("idKey");

ProductMgr pmgr = new ProductMgr();
ItemMgr imgr = new ItemMgr();
RentalMgr rmgr = new RentalMgr();
AgencyMgr amgr = new AgencyMgr();
BoardMgr bmgr = new BoardMgr();

int agencyNo = pmgr.getAgencyNo(loginId);
AgencyBean agency = amgr.getAgency(agencyNo);

/* 기관 정보가 없는 경우 메인 페이지로 이동 */
if (agencyNo <= 0 || agency == null) {
    response.sendRedirect(request.getContextPath() + "/index.jsp");
    return;
}

int requestedCount = rmgr.countRequestedRental(agencyNo);
int todayReturnCount = rmgr.countTodayReturn(agencyNo);
rmgr.updateOverdueRental(agencyNo);
int overdueCount = rmgr.countOverdueRental(agencyNo);
int unansweredCount = bmgr.countUnansweredAgencyQna(agencyNo);

Vector<ProductBean> plist = pmgr.getProductList(agencyNo); // 물품 현황 리스트
Vector<RentalBean> rlist = rmgr.getReturnSchedule(agencyNo); // 반납 예정 리스트
Vector<RentalBean> recentList = rmgr.getRecentRentalList(agencyNo); // 최근 신청 리스트

PageText pageTxt = new PageText("share/dashboard", "ADMIN".equals(session.getAttribute("typeKey")));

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
    <h1><%=escapeHtml(agency.getAgencyName())%></h1>
    <p><%=pageTxt.text("share.dashboard.head.desc")%></p>
  </div>
</section>

<main>
  <div class="kpi">
    <a class="k todo" href="<%=request.getContextPath()%>/share/rentalManage.jsp?st=REQUESTED">
      <div class="lb"><%=pageTxt.text("share.dashboard.kpi.requested")%></div>
      <div class="nm"><%=requestedCount%><small>건</small></div>
      <div class="go">지금 처리하기</div>
    </a>
    <a class="k" href="<%=request.getContextPath()%>/share/rentalManage.jsp?st=RENTED">
      <div class="lb"><%=pageTxt.text("share.dashboard.kpi.return")%></div>
      <div class="nm"><%=todayReturnCount%><small>건</small></div>
      <div class="go">반납 처리로 가기</div>
    </a>
    <a class="k alert" href="<%=request.getContextPath()%>/share/rentalManage.jsp?st=OVERDUE">
      <div class="lb"><%=pageTxt.text("share.dashboard.kpi.overdue")%></div>
      <div class="nm"><%=overdueCount%><small>건</small></div>
      <div class="go">연락하기</div>
    </a>
    <a class="k" href="<%=request.getContextPath()%>/share/qnaManage.jsp">
      <div class="lb"><%=pageTxt.text("share.dashboard.kpi.unanswered")%></div>
      <div class="nm"><%=unansweredCount%><small>건</small></div>
      <div class="go">답변하기</div>
    </a>
  </div>

  <div class="two">
  	 <div class="panel">
      	<h2>
      		<%=pageTxt.text("share.dashboard.recent.title")%>
      		<a href="<%=request.getContextPath()%>/share/rentalManage.jsp">모두 보기</a>
      	</h2>
      	<%if(recentList.isEmpty()){ %>
      			<div class="empty"><%=pageTxt.text("share.dashboard.recent.empty")%></div>
      	<%}else { 
      			for(RentalBean rbean : recentList){
      				String statusName = "";
      				String statusClass = "badge";
      				
      				/*
      				 * 신청 일시(regDate)를 기준으로
      				 * "방금 전", "10분 전", "2시간 전", "어제" 형태로 표시
      				 */
      				String relativeTime = "";

      				try {
      				    String regDate = rbean.getRegDate();

      				    if (regDate != null && !regDate.trim().isEmpty()) {
      				        DateTimeFormatter formatter =
      				                DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss");

      				        LocalDateTime regDateTime =
      				                LocalDateTime.parse(regDate, formatter);

      				        LocalDateTime now = LocalDateTime.now();

      				        long minutes = ChronoUnit.MINUTES.between(regDateTime, now);
      				        long hours = ChronoUnit.HOURS.between(regDateTime, now);
      				        long days = ChronoUnit.DAYS.between(regDateTime, now);

      				        if (minutes < 1) {
      				            relativeTime = "방금 전";
      				        } else if (minutes < 60) {
      				            relativeTime = minutes + "분 전";
      				        } else if (hours < 24) {
      				            relativeTime = hours + "시간 전";
      				        } else if (days == 1) {
      				            relativeTime = "어제";
      				        } else {
      				            relativeTime = days + "일 전";
      				        }
      				    }
      				} catch (Exception e) {
      				    // 날짜 형식 문제가 있어도 대시보드 전체가 오류 나지 않도록 처리
      				    relativeTime = "";
      				}
      				
      				if ("REQUESTED".equals(rbean.getStatus())) {
      			        statusName = "승인 대기";
      			     	statusClass = "badge b-yellow";
      			    } else if ("APPROVED".equals(rbean.getStatus())) {
      			        statusName = "승인 완료";
      			        statusClass = "badge b-mint";
      			    } else if ("REJECTED".equals(rbean.getStatus())) {
      			        statusName = "승인 거절";
      			        statusClass = "badge b-danger";
      			    } else if ("CANCELED".equals(rbean.getStatus())) {
      			        statusName = "신청 취소";
      			        statusClass = "badge b-gray";
      			    } else if ("RENTED".equals(rbean.getStatus())) {
      			        statusName = "대여 중";
      			        statusClass = "badge b-yellow";
      			    } else if ("OVERDUE".equals(rbean.getStatus())) {
      			        statusName = "연체";
      			        statusClass = "badge b-danger";
      			    } else if ("RETURNED".equals(rbean.getStatus())) {
      			        statusName = "반납 완료";
      			        statusClass = "badge b-gray";
      			    }
      	%>
      			<div class="r">
        			<span class="<%=statusClass %>"><%=statusName%></span>
					<span class="t">
						<b><%=escapeHtml(rbean.getItemName())%> · <%=escapeHtml(rbean.getUserName())%></b>
            			<small>신청일 <%=escapeHtml(rbean.getRegDate())%></small>
        			</span>
        			<!-- 경과시간 표시 -->
        			<span class="d"><%=relativeTime%></span>
    			</div>	
      	<%
      			}
      		}      	
      	%>
     </div>
    
	<div class="panel">
		<h2>
			<%=pageTxt.text("share.dashboard.return.title")%>
			<a href="<%=request.getContextPath()%>/share/rentalManage.jsp?st=RENTED">모두 보기</a>
		</h2>
			<%if (rlist.isEmpty()) {%>
					<div class="empty2"><%=pageTxt.text("share.dashboard.return.empty")%></div>
			<%} else {
					for (RentalBean rbean : rlist) {
			%>
			<div class="r">
				<%
					    LocalDate today = LocalDate.now();
					    LocalDate dueDate = LocalDate.parse(rbean.getDueDate());
					    long dDay = ChronoUnit.DAYS.between(today, dueDate);
				%>
				<% if ("OVERDUE".equals(rbean.getStatus())) { %>
				    <span class="badge b-danger">연체</span>
				<% } else if (dDay > 7) { %>
				    <span class="badge b-yellow">반납 예정</span>
				<% } else if (dDay > 0) { %>
				    <span class="badge b-yellow">D-<%=dDay%></span>
				<% } else { %>
				    <span class="badge b-yellow">오늘</span>
				<% } %>
				<span class="t"> 
					<b><%=escapeHtml(rbean.getItemName())%> · <%=escapeHtml(rbean.getUserName())%></b>
					<small> <%=escapeHtml(rbean.getUserPhone())%> · 반납일 <%=escapeHtml(rbean.getDueDate())%></small>
				</span> 
				<span class="d"><%=escapeHtml(rbean.getDueDate())%></span>
			</div>
			<%
					}
				}
			%>
		</div>
	</div>

  <div class="bar">
    <h2><%=pageTxt.text("share.dashboard.item.title")%></h2>
    <%
    for (ProductBean pbean : plist) {
    	int[] itemCount = imgr.getItemStatusCount(pbean.getProductNo());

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
				<span class="nm2"><%=escapeHtml(pbean.getItemName())%></span> 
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
