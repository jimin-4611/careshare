<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.share.*" %>
<%@ page import="careshare.common.*" %>
<%@ page import="java.util.Vector" %>
<%@ page import="careshare.share.ProductBean" %>
<%@ page import="careshare.share.ProductMgr" %>
<%@ page import= "careshare.share.ItemMgr" %>
<%@ page import="careshare.community.BoardMgr" %>
<%@ page import="careshare.community.BoardBean" %>
<%@ page import="careshare.community.AnswerMgr" %>
<%@ page import="careshare.community.AnswerBean" %>
<%!
  static String agencyTextHtml(String value) {
    if (value == null) return "";
    return value.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")
        .replace("\"", "&quot;").replace("'", "&#39;");
  }

  static String agencyTextHtmlWithBreaks(String value) {
    return agencyTextHtml(value).replace("\r\n", "<br>")
        .replace("\r", "<br>").replace("\n", "<br>");
  }
%>
<%
/* 화면 11 · 기관 상세   담당 : 쉐어 ①
   기능 : SCH-03, NTF-01, CMU-14, STA-01, RNT-01 진입 / 테이블 : agency, product, item, answer, board, rental
   ── 상세 틀(화면 6)과 같은 구조다. 좌 본문 + 우 액션 카드. */
request.setAttribute("menu",  "share");
request.setAttribute("title", "기관 상세");
PageText pageTxt = new PageText("share/agencydetail", "ADMIN".equals(session.getAttribute("typeKey")));

String agencyNoValue = request.getParameter("agency_no");
if (agencyNoValue == null || agencyNoValue.trim().isEmpty()) {
	%>
	<script>
		alert('승인되지 않은 기관입니다.');
		location.replace('<%=request.getContextPath()%>/share/search.jsp');
	</script>
	<%
	return;
}

int agencyNo = 0;
try {
	agencyNo = Integer.parseInt(agencyNoValue);
} catch (NumberFormatException e2) {
	%>
	<script>
		alert('승인되지 않은 기관입니다.');
		location.replace('<%=request.getContextPath()%>/share/search.jsp');
	</script>
	<%
	return;
}

String loginType = (String) session.getAttribute("typeKey");
String loginId = (String) session.getAttribute("idKey");
String alertMessage = null;
String alertMessageCode = request.getParameter("msg");

if ("alertApplyOk".equals(alertMessageCode)) {
	alertMessage = "반납 알림 신청이 완료되었습니다.";
} else if ("alertAlready".equals(alertMessageCode)) {
	alertMessage = "이미 반납 알림을 신청한 물품입니다.";
} else if ("alertApplyCondition".equals(alertMessageCode)) {
	alertMessage = "현재 반납 알림을 신청할 수 없는 물품입니다.";
} else if ("alertApplyFail".equals(alertMessageCode)) {
	alertMessage = "반납 알림 신청에 실패했습니다. 다시 시도해 주세요.";
} else if ("alertCancelOk".equals(alertMessageCode)) {
	alertMessage = "반납 알림 신청이 취소되었습니다.";
} else if ("alertCancelFail".equals(alertMessageCode)) {
	alertMessage = "반납 알림 신청을 취소하지 못했습니다.";
}

AgencyMgr agencyMgr = new AgencyMgr();
AgencyBean agency = agencyMgr.getAgency(agencyNo);
ReturnAlertMgr returnAlertMgr = new ReturnAlertMgr();

if (agency == null) {
	%>
	<script>
		alert('승인되지 않은 기관입니다.');
		location.replace('<%=request.getContextPath()%>/share/search.jsp');
	</script>
	<%
	return;
}

boolean approvedAgency = "APPROVED".equals(agency.getApproveStatus());
boolean adminAccess = "ADMIN".equals(loginType);
boolean agencyOwnerAccess = loginId != null && loginId.equals(agency.getMemberId());

if (!approvedAgency && !adminAccess && !agencyOwnerAccess) {
	%>
	<script>
		alert('승인되지 않은 기관입니다.');
		location.replace('<%=request.getContextPath()%>/share/search.jsp');
	</script>
	<%
	return;
}

HashMap<String, Number> reviewSummary = agencyMgr.getReviewSummary(agencyNo);
double agencyAvgSatisfaction = reviewSummary.get("avgSatisfaction").doubleValue();
int agencyReviewCount = reviewSummary.get("reviewCount").intValue();

ProductMgr productMgr = new ProductMgr();
Vector<ProductBean> productList = productMgr.getProductList(agencyNo);
ItemMgr itemMgr = new ItemMgr();
int[] summary = productMgr.getSummary(agencyNo);
BoardMgr boardMgr = new BoardMgr();
Vector<BoardBean> qnaList = boardMgr.listAgencyQna(agencyNo);
Vector<BoardBean> reviewList = boardMgr.listAgencyReview(agencyNo);
AnswerMgr answerMgr = new AnswerMgr();

/* TODO (쉐어 ①)
   AgencyMgr mgr = new AgencyMgr();
   AgencyBean a = mgr.getAgency(agencyNo);
   Vector<ProductBean> plist = mgr.listProduct(agencyNo);   // 재고 있는 것만
   Vector<AnswerBean>  qna   = mgr.listQna(agencyNo); */
%>
<%@ include file="/inc/top.jsp" %>

<style>
main{width:1200px;margin:0 auto;padding:32px 0 80px;display:flex;gap:24px;align-items:flex-start}
.detail-col{flex:1;min-width:0}
.side-col{width:320px;flex:none;position:sticky;top:98px}
.a-top{display:flex;gap:22px;align-items:flex-start;margin-bottom:24px}
.a-top .ph{width:132px;height:132px;border-radius:var(--r-md);flex:none;background:#dcf2ed;
  color:#237f72;display:grid;place-items:center;font-size:15px;font-weight:700;text-align:center;
  line-height:1.6;padding:10px}
.a-top .tx{flex:1;min-width:0}
.a-top h1{margin:0 0 7px;font-size:25px;letter-spacing:-.04em}
.a-top .sub2{color:var(--sub);font-size:14px;margin-bottom:14px;line-height:1.7}
.a-top .mt{display:flex;gap:26px;padding-top:14px;border-top:1px solid var(--line);font-size:13px;color:var(--sub)}
.a-top .mt b{display:block;font-size:18px;color:#263b37;font-weight:800;line-height:1.4}
.a-top .mt .star{color:#c99a1f}
.blk{margin-bottom:26px}
.blk h2{font-size:17px;margin:0 0 12px}
.dl{display:grid;grid-template-columns:110px 1fr;gap:9px 14px;font-size:14px;margin:0}
.dl dt{color:var(--sub)}
.dl dd{margin:0}
.pgrid{display:grid;grid-template-columns:repeat(3,1fr);gap:12px}
.pgrid > .empty{grid-column:1/-1}
.pcard{padding:16px;text-decoration:none;color:inherit;display:flex;flex-direction:column;
  min-height:100%;transition:transform .15s,border-color .15s}
a.pcard:hover{border-color:var(--mint);transform:translateY(-2px)}
.pcard .im{height:96px;border-radius:var(--r-sm);background:var(--bg);color:var(--sub);
  display:grid;place-items:center;font-size:12px;margin-bottom:11px}
/* 제품 대표 사진 — 사진이 없으면 onerror 로 '물품 사진' 글자를 보여 준다 */
.pcard .im{overflow:hidden}
.pcard .im img{width:100%;height:100%;object-fit:cover;display:block}
.pcard h4{margin:0 0 5px;font-size:15px}
.pcard .ct{font-size:12px;color:var(--sub);margin-bottom:12px;min-height:18px}
.pcard-info{border-top:1px solid var(--line);padding-top:11px;margin-top:auto;display:grid;gap:6px}
.pcard-line{font-size:13px;color:var(--sub);line-height:1.55}
.pcard-line b{color:var(--text);font-weight:800}
.pcard-line .available-count{color:var(--mint-dark)}
.pcard-fee{margin-top:2px;font-size:15px;font-weight:800;color:var(--text)}
.pcard-actions{display:flex;align-items:center;gap:8px;margin-top:12px;min-height:40px}
.pcard-actions > a,.pcard-actions > form,.pcard-actions > .btn{flex:1;min-width:0;margin:0}
.pcard-actions .btn{width:100%;padding-left:10px;padding-right:10px;white-space:nowrap}
.pcard-actions .btn-none{background:#eef2f1;border-color:#d7e0dd;color:#9ba7a4;cursor:default}
.qa{border-top:1px solid #eef3f1;padding:16px 0}
.qa:first-of-type{border-top:0;padding-top:0}
.qa .q{display:flex;gap:9px;font-size:14px;margin-bottom:9px}
.qa .q i{font-style:normal;font-weight:800;color:var(--mint-dark);flex:none}
.qa .a2{display:flex;gap:9px;font-size:14px;color:#44544f;background:var(--bg);
  border-radius:var(--r-sm);padding:12px 14px;line-height:1.7}
.qa .a2 i{font-style:normal;font-weight:800;color:#8a9694;flex:none}
.qa .tm{font-size:12px;color:#9ba7a4;margin-top:7px}
.act{background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);padding:22px;margin-bottom:16px;box-shadow:0 5px 18px rgba(35,66,61,.035)}
.act h3{margin:0 0 14px;font-size:15px}
.act .btn{width:100%;margin-bottom:8px}
.act .btn:last-child{margin-bottom:0}
.map{height:150px;border-radius:var(--r-sm);background:#eef3f1;color:#a8b5b2;display:grid;
  place-items:center;font-size:13px;margin-bottom:14px}
</style>

<section class="page-head">
  <div class="page-head-inner">
    <div class="crumb">복지용구 &nbsp;›&nbsp; <b>기관 상세</b></div>
    <h1><%= pageTxt.text("share.agencydetail.head.title") %></h1>
    <p><%= pageTxt.text("share.agencydetail.head.desc") %></p>
  </div>
</section>

<main>
  <div class="detail-col">
	<% if (alertMessage != null) { %>
	<div class="card" role="status"><%=alertMessage%></div>
	<% } %>

    <div class="a-top">
      <div class="ph">기관 사진</div>
      <div class="tx">
       <h1>
			<%=agencyTextHtml(agency.getAgencyName())%>
			<%
			if ("APPROVED".equals(agency.getApproveStatus())) {
			%>
				<span class="badge b-mint">승인</span>
			<%
			} else if ("PENDING".equals(agency.getApproveStatus())) {
			%>
				<span class="badge b-yellow">승인 대기</span>
			<%
			} else if ("REJECTED".equals(agency.getApproveStatus())) {
			%>
				<span class="badge b-danger">반려</span>
			<%
			}
			%>
		</h1>
       <div class="sub2">
			<%=agencyTextHtml(agency.getAddr1())%>
			<%
			if (agency.getAddr2() != null && !agency.getAddr2().equals("")) {
			%>
				<%=agencyTextHtml(agency.getAddr2())%>
			<%
			}
			%>
			<br>
			<%=agencyTextHtml(agency.getPhone())%> · <%=agencyTextHtml(agency.getOpenTime())%>
		</div>
        <div class="mt">
          <div><b class="star"><%=agencyReviewCount > 0 ? String.format("%.1f", agencyAvgSatisfaction) : "-"%></b>평균 평점</div>
          <div><b><%=agencyReviewCount%></b>후기</div>
          <div><b><%=summary[0]%></b>보유 품목</div>
          <div><b><%=summary[2]%></b>빌릴 수 있음</div>
        </div>
      </div>
    </div>

    <div class="blk">
      <h2><%= pageTxt.text("share.agencydetail.guide.title") %></h2>
      <dl class="dl">
        <dt>대여 방법</dt><dd><%= pageTxt.text("share.agencydetail.guide.method") %></dd>
        <dt>대여 기간</dt><dd><%= pageTxt.text("share.agencydetail.guide.period") %></dd>
        <dt>보증금</dt><dd><%= pageTxt.text("share.agencydetail.guide.deposit") %></dd>
        <dt>배송</dt><dd><%= pageTxt.text("share.agencydetail.guide.delivery") %></dd>
        <dt>연체</dt><dd><%= pageTxt.text("share.agencydetail.guide.overdue") %></dd>
      </dl>
    </div>

    <div class="blk">
      <h2><%= pageTxt.text("share.agencydetail.intro.title") %></h2>
      <p style="font-size:14px;line-height:1.8;color:#44544f;margin:0">
        <%=agencyTextHtmlWithBreaks(agency.getIntro()) %>
      </p>
    </div>

    <div class="blk">
      <h2><%= pageTxt.text("share.agencydetail.products.title") %> <span style="font-weight:400;color:#9ba7a4;font-size:14px"><%=productList.size()%>개 (※ 현재 대여 중인 실물이 있는 제품만 반납 알림을 신청할 수 있습니다.)</span></h2>

	<div class="pgrid">
		<%
		if (productList.size() == 0) {
		%>
			<div class="empty">
				<%= pageTxt.text("share.agencydetail.products.empty") %>
			</div>
		<%
		} else {
			for (int i = 0; i < productList.size(); i++) {
				ProductBean product = productList.get(i);
				
			int[] itemStatusCount = itemMgr.getItemStatusCount(product.getProductNo());
			int totalCount = itemStatusCount[0];
			int availableCount = itemStatusCount[1];
			int rentedCount = itemStatusCount[2];

			boolean hasReturnAlert = false;

			if ("USER".equals(loginType) && loginId != null
					&& totalCount > 0 && availableCount == 0 && rentedCount > 0) {
				hasReturnAlert = returnAlertMgr.hasAlert(
					product.getProductNo(),
					loginId
				);
			}
		%>
		
	<div class="card pcard">

	<div class="im">
		<img src="<%=request.getContextPath()%>/share/productImage.jsp?product_no=<%=product.getProductNo()%>"
		     alt="물품 사진"
		     onerror="this.parentNode.textContent='물품 사진';">
	</div>

	<h4><%=agencyTextHtml(product.getItemName())%></h4>

	<div class="ct">
		<%=agencyTextHtml(product.getMaker())%>

		<%
		if (product.getModelName() != null
				&& !product.getModelName().equals("")) {
		%>
			· <%=agencyTextHtml(product.getModelName())%>
		<%
		}
		%>
	</div>

	<div class="pcard-info">

		<div class="pcard-line">
			전체 <b><%=totalCount%>개</b> · 대여 가능
			<b class="available-count"><%=availableCount%>개</b>
		</div>

		<div class="pcard-line">
			평균 만족도
			<b><%=String.format("%.1f", product.getAvgSatisfaction())%></b>
			· 누적 대여
			<b><%=product.getRentalCount()%>회</b>
		</div>

		<div class="pcard-fee">
			월 <%=String.format("%,d", product.getRentFee())%>원
		</div>

	</div>

	<div class="pcard-actions">
	<%
	if (availableCount > 0) {
	%>
			<a href="<%=request.getContextPath()%>/share/rentalForm.jsp?product_no=<%=product.getProductNo()%>"
			   class="btn btn-primary btn-sm">
				대여 신청
			</a>
	<%
	} else if (!hasReturnAlert) {
	%>
			<button type="button" class="btn btn-ghost btn-sm btn-none" disabled>
				수량 없음
			</button>
	<%
	}
	%>

	<%
	if ("USER".equals(loginType)
			&& totalCount > 0 && availableCount == 0 && rentedCount > 0) {
	%>

			<%
			if (hasReturnAlert) {
			%>

				<button type="button"
				        class="btn btn-ghost btn-sm"
				        disabled>
					알림 신청 완료
				</button>

				<form method="post"
				      action="<%=request.getContextPath()%>/share/returnAlertProc.jsp">

					<input type="hidden"
					       name="product_no"
					       value="<%=product.getProductNo()%>">

					<input type="hidden"
					       name="agency_no"
					       value="<%=agencyNo%>">

					<input type="hidden"
					       name="act"
					       value="cancel">

					<button type="submit"
					        class="btn btn-ghost btn-sm">
						알림 취소
					</button>

				</form>

			<%
			} else {
			%>

				<form method="post"
				      action="<%=request.getContextPath()%>/share/returnAlertProc.jsp">

					<input type="hidden"
					       name="product_no"
					       value="<%=product.getProductNo()%>">

					<input type="hidden"
					       name="agency_no"
					       value="<%=agencyNo%>">

					<button type="submit"
					        class="btn btn-ghost btn-sm">
						반납 알림 신청
					</button>

				</form>

			<%
			}
			%>

	<%
	}
	%>
	</div>

	</div>
			
		<%
			}
		}
		%>
	</div>

    </div>

	<div class="blk">
		<h2>
			<%= pageTxt.text("share.agencydetail.qna.title") %>
			<span style="font-weight:400;color:#9ba7a4;font-size:14px">
			<%=qnaList.size()%>
		</span>
	</h2>
	
	<%
	if (qnaList.size() == 0) {
	%>
		<div class="qa">
			<%= pageTxt.text("share.agencydetail.qna.empty") %>
		</div>
	<%
	} else {
		for (int i = 0; i < qnaList.size(); i++) {
			BoardBean qna = qnaList.get(i);
			Vector<AnswerBean> answerList = answerMgr.getAnswerList(qna.getBoardNo());
	%>
		<div class="qa">
		
			<div class="q">
				<i>Q</i>
				<span>
					<strong><%=agencyTextHtml(qna.getTitle())%></strong><br>
					<%=agencyTextHtmlWithBreaks(qna.getContent())%>
				</span>
			</div>
			
			<%
			if (answerList.size() == 0) {
			%>
			
				<div class="a2">
					<i>A</i>
					<span>아직 답변이 없습니다.</span>
				</div>
			
			<%
			} else {
			
				for (int j = 0; j < answerList.size(); j++) {
			
					AnswerBean answer = answerList.get(j);
			%>
			
					<div class="a2">
						<i>A</i>
						<span><%=agencyTextHtmlWithBreaks(answer.getContent())%></span>
					</div>
			
			<%
				}
			}
			%>
			
			<div class="tm">
				<%=agencyTextHtml(qna.getRegDate())%>
			</div>
		</div>
	
	<%
		}
	}
	%>
	
	<%
	if ("USER".equals(loginType) || "CAREGIVER".equals(loginType)) {
	%>
		<a class="btn btn-ghost btn-sm" style="margin-top:12px"
		   href="<%=request.getContextPath()%>/share/qna.jsp?agency_no=<%=agencyNo%>">
			질문하기
		</a>
	<%
	}
	%>
	</div>
	
	<!--  -->
	<div class="blk">
	<h2>
		<%= pageTxt.text("share.agencydetail.review.title") %>
		<span style="font-weight:400;color:#9ba7a4;font-size:14px">
			<%=reviewList.size()%>
		</span>
	</h2>

	<%
	if (reviewList.size() == 0) {
	%>
		<div class="qa">
			<%= pageTxt.text("share.agencydetail.review.empty") %>
		</div>
	<%
	} else {

		for (int i = 0; i < reviewList.size(); i++) {

			BoardBean review = reviewList.get(i);
	%>

		<div class="qa">

			<div style="margin-bottom:6px;">
				<strong><%=agencyTextHtml(review.getTitle())%></strong>
			</div>

			<div style="color:#c99a1f;font-weight:700;margin-bottom:6px;">
				<%
				for (int s = 1; s <= 5; s++) {
					if (s <= review.getSatisfaction()) {
				%>
					★
				<%
					} else {
				%>
					☆
				<%
					}
				}
				%>
			</div>

			<div style="font-size:14px;line-height:1.7;">
				<%=agencyTextHtmlWithBreaks(review.getContent())%>
			</div>

			<div class="tm">
				<%=agencyTextHtml(review.getRegDate())%>
			</div>

		</div>

	<%
		}
	}
	%>
</div>
	
	
  </div>
  
  

  <div class="side-col">
    <div class="act">
      <h3>찾아오시는 길</h3>
      <div class="map">지도 자리</div>
      <dl class="dl" style="grid-template-columns:62px 1fr;font-size:13px">
       <dt>주소</dt>
			<dd>
				<%=agencyTextHtml(agency.getAddr1())%>
				<%
				if (agency.getAddr2() != null && !agency.getAddr2().equals("")) {
				%>
					<%=agencyTextHtml(agency.getAddr2())%>
				<%
				}
				%>
			</dd>
			
			<dt>전화</dt>
			<dd><%=agencyTextHtml(agency.getPhone())%></dd>
			
			<dt>운영</dt>
			<dd><%=agencyTextHtml(agency.getOpenTime())%></dd>
      </dl>
    </div>
    <div class="act">
      <h3>바로 가기</h3>
      <%
		if ("USER".equals(loginType) || "CAREGIVER".equals(loginType)) {
		%>
			<a class="btn btn-ghost"
			   href="<%=request.getContextPath()%>/share/qna.jsp?agency_no=<%=agencyNo%>">
				질문 남기기
			</a>
		<%
		}
		%>
      <a class="btn btn-ghost" href="<%=request.getContextPath()%>/community/report.jsp?type=AGENCY&no=<%=agencyNo%>"
         style="color:var(--danger)">신고하기</a> 
    </div>
  </div>
</main>

<%@ include file="/inc/bottom.jsp" %>
