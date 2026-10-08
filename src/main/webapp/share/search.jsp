<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.HashMap" %>
<%@ page import="java.util.Vector" %>
<%@ page import="careshare.common.MemberBean" %>
<%@ page import="careshare.common.MemberMgr" %>
<%@ page import="careshare.share.AgencyBean" %>
<%@ page import="careshare.share.AgencyMgr" %>
<%@ page import="careshare.share.SearchMgr" %>
<%@ page import="careshare.common.PageText" %>
<%!
  static String searchTextHtml(String value) {
    if (value == null) return "";
    return value.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")
        .replace("\"", "&quot;").replace("'", "&#39;");
  }
%>
<%
/* ════════════════════════════════════════════════════════════════
   화면 10 · 물품 검색 결과      담당 : 쉐어 ①
   기능 : SCH-01, SCH-02, SCH-04
   테이블 : product, item, agency (전부 조회)
   ════════════════════════════════════════════════════════════════ */

String keyword = request.getParameter("keyword");
String category = request.getParameter("category");
String gu = request.getParameter("gu");
String[] agencyType = request.getParameterValues("agency_type");
String availableOnlyParam = request.getParameter("available_only");
String benefitOnlyParam = request.getParameter("benefit_only");
String sort = request.getParameter("sort");
String rentalResult = request.getParameter("rental"); /* 10월 2일 추가 */

// 검색 조건 파라미터가 없을 때 사용할 기본값을 설정한다.
if (keyword == null) keyword = "";
if (category == null) category = "";
if (!"대여 가능 수량순".equals(sort) && !"최저 대여료순".equals(sort)) {
	sort = "대여 가능 수량순";
}
// 지역이 전달되지 않으면 로그인 세션에 저장된 기본 활동 지역을 사용한다.
if (gu == null) gu = (String)session.getAttribute("guKey");
if (gu == null) gu = "";

// available_only가 없거나 Y이면 대여 가능한 실물만 조회하도록 기본값을 true로 둔다.
boolean availableOnly =
		availableOnlyParam == null || "Y".equals(availableOnlyParam);
boolean benefitOnly = "Y".equals(benefitOnlyParam);

// 로그인 회원의 장기요양등급 보유 여부는 기존 MemberMgr와 member.care_grade_yn을 사용한다.
boolean hasCareGrade = false;
if (session.getAttribute("idKey") != null) {
	MemberBean loginMember = new MemberMgr().getMember(
			(String)session.getAttribute("idKey"));
	hasCareGrade = loginMember != null
			&& "Y".equals(loginMember.getCareGradeYn());
}
boolean prioritizeBenefit = hasCareGrade;

// 페이지 번호를 숫자로 변환하고, 값이 없거나 잘못된 경우 첫 페이지로 처리한다.
int nowPage = 1;
String nowPageParam = request.getParameter("nowPage");
if (nowPageParam != null) {
	try {
		nowPage = Integer.parseInt(nowPageParam);
	} catch (NumberFormatException e) {
		nowPage = 1;
	}
}
if (nowPage < 1) nowPage = 1;

boolean publicChecked = agencyType == null;
boolean branchChecked = agencyType == null;
boolean rentalChecked = agencyType == null;

// 요청으로 전달된 기관 유형을 확인해 필터 체크박스의 선택 상태를 유지한다.
if (agencyType != null) {
	for (int i = 0; i < agencyType.length; i++) {
		if ("PUBLIC".equals(agencyType[i])) publicChecked = true;
		if ("BRANCH".equals(agencyType[i])) branchChecked = true;
		if ("RENTAL".equals(agencyType[i])) rentalChecked = true;
	}
}

int pageSize = 5;
// 검색 조건을 전달해 DB 조회를 수행할 SearchMgr 객체를 생성한다.
SearchMgr mgr = new SearchMgr();
AgencyMgr agencyMgr = new AgencyMgr();

// 전체 검색 결과 수를 먼저 조회해 화면에 표시할 개수와 페이지 수를 계산한다.
int totalCount = mgr.getSearchCount(
		keyword,
		category,
		gu,
		agencyType,
		availableOnly,
		benefitOnly);

int totalPage = (int)Math.ceil((double)totalCount / pageSize);
// 결과가 없거나 현재 페이지가 전체 페이지 수를 벗어나면 유효한 페이지로 보정한다.
if (totalPage == 0) nowPage = 1;
if (totalPage > 0 && nowPage > totalPage) nowPage = totalPage;

// 현재 페이지에 표시할 기관 목록만 조회한다.
Vector<AgencyBean> vlist = mgr.searchAgency(
		keyword,
		category,
		gu,
		agencyType,
		availableOnly,
		benefitOnly,
		prioritizeBenefit,
		sort,
		nowPage,
		pageSize);

// 공통 레이아웃이 메뉴와 페이지 제목을 표시할 수 있도록 요청 속성을 설정한다.
request.setAttribute("menu", "share");
request.setAttribute("title", "물품 검색 결과");
PageText pageTxt = new PageText("share/search", "ADMIN".equals(session.getAttribute("typeKey")));
%>
<%@ include file="/inc/top.jsp" %>

<style>
/* 이 화면 전용 — 공통 규칙은 careshare.css 에 있다 */
body.as-agency nav a.for-agency{display:inline-block}
main{width:1200px;margin:0 auto;padding:32px 0 80px;display:flex;gap:24px;align-items:flex-start}
.filter-col{width:268px;flex-shrink:0;position:sticky;top:98px}
.result-col{flex:1;min-width:0}
.filter-head{display:flex;align-items:center;margin-bottom:18px}
.filter-head h2{margin:0;font-size:15px}
.filter-head button{margin-left:auto;background:none;border:0;font-size:12px;color:#8a9694;cursor:pointer}
.filter-head button:hover{color:var(--text)}
.fgroup{padding:16px 0;border-top:1px solid #f0f4f3}
.fgroup:first-of-type{border-top:0;padding-top:0}
.fgroup h3{margin:0 0 11px;font-size:13px;font-weight:700;color:#3d4c48}
.fcheck{display:flex;align-items:center;gap:9px;padding:6px 0;font-size:13px;color:#4d5c59;cursor:pointer}
.fcheck input{width:16px;height:16px;accent-color:var(--mint);flex:none}
.fcheck .cnt{margin-left:auto;font-size:12px;color:#9ba7a4}
.result-head{display:flex;align-items:flex-end;justify-content:space-between;margin-bottom:16px}
.result-head h2{margin:0;font-size:18px}
.result-head h2 b{color:var(--mint-dark)}
.result-head .sort{width:auto;height:38px;font-size:13px;padding:0 30px 0 12px}
.agency{
    background:#fff;border:1px solid var(--line);border-radius:20px;padding:22px 24px;
    margin-bottom:14px;display:flex;gap:20px;align-items:center;transition:.15s;box-shadow:0 5px 18px rgba(35,66,61,.035)}
.agency:hover{border-color:#bfe4dc;box-shadow:var(--shadow)}
.agency .thumb{
    width:88px;height:88px;border-radius:16px;flex:none;
    background:linear-gradient(145deg,#edf7f5,#f7f5ef);display:grid;place-items:center;color:#7d9b95;
  }
.agency .body{flex:1;min-width:0}
.agency .line1{display:flex;align-items:center;gap:8px;margin-bottom:6px}
.agency .line1 h3{margin:0;font-size:17px}
.agency .addr{font-size:13px;color:#8a9694;margin-bottom:10px}
.agency .stat{display:flex;gap:16px;font-size:13px;color:#4d5c59}
.agency .stat b{color:var(--mint-dark)}
.agency .right{text-align:right;flex:none;width:150px}
.agency .fee{font-size:17px;font-weight:800}
.agency .fee small{display:block;font-size:11px;color:#9ba7a4;font-weight:400;margin-bottom:3px}
.agency .go{
    display:inline-block;margin-top:12px;border:1px solid #dce9e5;border-radius:11px;
    padding:9px 16px;font-size:13px;font-weight:700;color:#4d5c59;
  }
.agency:hover .go{border-color:var(--mint);color:var(--mint-dark)}
.tagmini{display:inline-block;font-size:11px;font-weight:700;padding:3px 9px;border-radius:20px}
.t-public{background:var(--mint-soft);color:var(--mint-dark)}
.t-branch{background:#fdf3e0;color:#a9741a}
.t-rental{background:#f0f4f3;color:#6f7d7a}
.t-benefit{background:#f4f0ff;color:#6354a8}
@media(max-width:1220px){
    .header-inner,main,.page-head-inner,.footer-inner{width:1100px}
    .page-head .search{margin-top:18px}
}
</style>

<section class="page-head">
  <div class="page-head-inner">
    <div class="crumb">용품 찾기 &nbsp;›&nbsp; <b>물품 검색 결과</b></div>
    <h1><%= pageTxt.text("share.search.head.title") %></h1>
    <p>
      <%=availableOnly ? pageTxt.text("share.search.head.desc.available") : pageTxt.text("share.search.head.desc.all")%>
      <%= pageTxt.text("share.search.head.region.note") %>
    </p>

    <!-- 검색어만 다시 입력해도 기존 분류·지역·기관 유형·대여 조건을 유지한다. -->
    <form class="search" method="get" action="<%=request.getContextPath()%>/share/search.jsp">
      <input type="hidden" name="category" value="<%=searchTextHtml(category)%>">
      <input type="hidden" name="gu" value="<%=searchTextHtml(gu)%>">
      <%
      if (agencyType != null) {
        for (int i = 0; i < agencyType.length; i++) {
      %>
          <input type="hidden" name="agency_type" value="<%=searchTextHtml(agencyType[i])%>">
      <%
        }
      }
      %>
      <input type="hidden" name="available_only" value="<%=availableOnly ? "Y" : "N"%>">
      <input type="hidden" name="benefit_only" value="<%=benefitOnly ? "Y" : "N"%>">
      <input type="hidden" name="sort" value="<%=searchTextHtml(sort)%>">
      <svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
        <circle cx="11" cy="11" r="7"/><path d="M20 20l-3.6-3.6"/>
      </svg>
      <input type="text" name="keyword" value="<%=searchTextHtml(keyword)%>" placeholder="품목명을 입력해주세요">
      <button type="submit">검색</button>
    </form>

 
  </div>
</section>

<main>

  <!-- ── 필터 ── -->
  <!-- 분류, 지역, 기관 유형, 대여 가능 여부를 선택해 검색 조건을 좁힌다. -->
  <form class="filter-col" method="get"
        action="<%=request.getContextPath()%>/share/search.jsp" id="filterForm">
    <input type="hidden" name="keyword" value="<%=searchTextHtml(keyword)%>">
    <div class="card">
      <div class="filter-head">
        <h2><%= pageTxt.text("share.search.filter.title") %></h2>
        <button type="button" id="resetBtn">초기화</button>
      </div>

      <div class="fgroup">
        <!-- 물품 분류 조건을 선택하면 해당 분류의 물품을 보유한 기관만 조회한다. -->
        <h3>분류</h3>
        <select name="category">
          <option value="">전체</option>
          <option value="이동 보조"
              <%="이동 보조".equals(category) ? "selected" : ""%>>
            이동 보조
          </option>
          <option value="보행 보조"
              <%="보행 보조".equals(category) ? "selected" : ""%>>
            보행 보조
          </option>
          <option value="침대 · 침구"
              <%="침대 · 침구".equals(category) ? "selected" : ""%>>
            침대 · 침구
          </option>
          <option value="목욕 관련"
              <%="목욕 관련".equals(category) ? "selected" : ""%>>
            목욕 관련
          </option>
          <option value="배변 관련"
              <%="배변 관련".equals(category) ? "selected" : ""%>>
            배변 관련
          </option>
          <option value="자세 유지"
              <%="자세 유지".equals(category) ? "selected" : ""%>>
            자세 유지
          </option>
          <option value="수유 · 이유"
              <%="수유 · 이유".equals(category) ? "selected" : ""%>>
            수유 · 이유
          </option>
          <option value="아기 이동"
              <%="아기 이동".equals(category) ? "selected" : ""%>>
            아기 이동
          </option>
          <option value="아기 위생"
              <%="아기 위생".equals(category) ? "selected" : ""%>>
            아기 위생
          </option>
          <option value="의사소통 · 학습 보조"
              <%="의사소통 · 학습 보조".equals(category) ? "selected" : ""%>>
            의사소통 · 학습 보조
          </option>
        </select>
      </div>

      <div class="fgroup">
        <!-- 활동 지역 조건을 선택하면 해당 구에 있는 기관만 조회한다. -->
        <h3>지역</h3>
        <select name="gu">
          <option value="">부산 전체</option>
          <option value="해운대구" <%="해운대구".equals(gu) ? "selected" : ""%>>해운대구</option>
          <option value="수영구" <%="수영구".equals(gu) ? "selected" : ""%>>수영구</option>
          <option value="남구" <%="남구".equals(gu) ? "selected" : ""%>>남구</option>
          <option value="동래구" <%="동래구".equals(gu) ? "selected" : ""%>>동래구</option>
          <option value="부산진구" <%="부산진구".equals(gu) ? "selected" : ""%>>부산진구</option>
          <option value="연제구" <%="연제구".equals(gu) ? "selected" : ""%>>연제구</option>
          <option value="금정구" <%="금정구".equals(gu) ? "selected" : ""%>>금정구</option>
          <option value="북구" <%="북구".equals(gu) ? "selected" : ""%>>북구</option>
          <option value="사상구" <%="사상구".equals(gu) ? "selected" : ""%>>사상구</option>
          <option value="사하구" <%="사하구".equals(gu) ? "selected" : ""%>>사하구</option>
          <option value="강서구" <%="강서구".equals(gu) ? "selected" : ""%>>강서구</option>
          <option value="영도구" <%="영도구".equals(gu) ? "selected" : ""%>>영도구</option>
          <option value="중구" <%="중구".equals(gu) ? "selected" : ""%>>중구</option>
          <option value="동구" <%="동구".equals(gu) ? "selected" : ""%>>동구</option>
          <option value="서구" <%="서구".equals(gu) ? "selected" : ""%>>서구</option>
          <option value="기장군" <%="기장군".equals(gu) ? "selected" : ""%>>기장군</option>
        </select>
      </div>

      <div class="fgroup">
        <!-- 기관 유형별 체크 상태는 위에서 계산한 값을 사용해 검색 후에도 유지한다. -->
        <h3>기관 유형</h3>
        <label class="fcheck">
          <input type="checkbox" name="agency_type" value="PUBLIC"
              <%=publicChecked ? "checked" : ""%>>
          공공기관
        </label>
        <label class="fcheck">
          <input type="checkbox" name="agency_type" value="BRANCH"
              <%=branchChecked ? "checked" : ""%>>
          공단 지정 사업소
        </label>
        <label class="fcheck">
          <input type="checkbox" name="agency_type" value="RENTAL"
              <%=rentalChecked ? "checked" : ""%>>
          일반 렌탈 업체
        </label>
      </div>

      <div class="fgroup">
        <!-- 체크하면 대여 가능한 실물이 있는 기관만, 해제하면 전체 기관을 조회한다. -->
        <h3>대여 조건</h3>
        <label class="fcheck">
          <input type="checkbox" name="available_only" value="Y"
              <%=availableOnly ? "checked" : ""%>>
          지금 대여 가능한 곳만
        </label>
        <input type="hidden" name="available_only" value="N">
        <label class="fcheck">
          <input type="checkbox" name="benefit_only" value="Y"
              <%=benefitOnly ? "checked" : ""%>>
          장기요양 급여 적용
        </label>
        <input type="hidden" name="benefit_only" value="N">
      </div>
    </div>
  </form>

  <!-- ── 결과 ── -->
  <!-- 검색 조건에 해당하는 기관 결과와 페이지 이동 영역 -->
  <div class="result-col">

    <div class="result-head">
      <!-- 현재 적용된 지역·검색어와 전체 검색 결과 개수를 표시한다. -->
      <h2><%=searchTextHtml("".equals(gu) ? "부산 전체" : gu)%><%=searchTextHtml("".equals(keyword) ? "" : " · " + keyword)%>
        <b><%=totalCount%>곳</b>
      </h2>
      <select class="sort" name="sort" form="filterForm" onchange="this.form.submit()">
        <option <%="대여 가능 수량순".equals(sort) ? "selected" : ""%>>대여 가능 수량순</option>
        <option <%="최저 대여료순".equals(sort) ? "selected" : ""%>>최저 대여료순</option>
      </select>
    </div>

    <!-- SCH-04 대여처 안내 영역 -->
    <div class="notice-line">
      <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
        <circle cx="12" cy="12" r="9"/><path d="M12 11v5"/><path d="M12 7.6v.4"/>
      </svg>
      <%
      // SCH-04가 적용되면 급여 적용 기관 우선 정렬을 먼저 안내한다.
      if (prioritizeBenefit) {
      %>
        <%= pageTxt.text("share.search.notice.grade") %>
      <%
      } else if (benefitOnly) {
      %>
        <%= pageTxt.text("share.search.notice.benefit") %>
      <%
      } else if (availableOnly) {
      %>
        <%= pageTxt.text("share.search.notice.available") %>
      <%
      } else {
      %>
        <%= pageTxt.text("share.search.notice.all") %>
      <%
      }
      %>
    </div>

    <%
    // 조회된 기관 목록을 하나씩 출력하고, 기관별 물품 집계 정보를 함께 표시한다.
    for (int i = 0; i < vlist.size(); i++) {
      AgencyBean agency = vlist.get(i);
      // 검색 결과를 만든 물품 조건과 같은 범위로 카드의 수량과 최저 월 대여료를 조회한다.
      int availableCount = mgr.getSearchAvailableCount(
          agency.getAgencyNo(), keyword, category, availableOnly, benefitOnly);
      int totalItemCount = mgr.getSearchTotalItemCount(
          agency.getAgencyNo(), keyword, category, benefitOnly);
      HashMap<String, Number> reviewSummary = agencyMgr.getReviewSummary(agency.getAgencyNo());
      double avgSatisfaction = reviewSummary.get("avgSatisfaction").doubleValue();
      int reviewCount = reviewSummary.get("reviewCount").intValue();
      int rentalCount = mgr.getRentalCount(agency.getAgencyNo());
      int minRentFee = mgr.getSearchMinRentFee(
          agency.getAgencyNo(), keyword, category, availableOnly, benefitOnly);
      boolean hasBenefitProduct = mgr.hasBenefitProduct(
          agency.getAgencyNo(), keyword, category, availableOnly);
    %>

    <!-- 기관 상세 페이지로 이동할 수 있도록 agency_no를 링크 파라미터로 전달한다. -->
    <a class="agency"
       href="<%=request.getContextPath()%>/share/agencyDetail.jsp?agency_no=<%=agency.getAgencyNo()%>">
      <div class="body">
        <div class="line1">
          <h3><%=searchTextHtml(agency.getAgencyName())%></h3>
          <%
          // DB에 저장된 agency_type 코드값을 사용자가 이해할 수 있는 한글 유형명으로 바꿔 표시한다.
          if ("PUBLIC".equals(agency.getAgencyType())) {
          %>
            <span class="tagmini t-public">공공기관</span>
          <%
          } else if ("BRANCH".equals(agency.getAgencyType())) {
          %>
            <span class="tagmini t-branch">공단 지정</span>
          <%
          } else if ("RENTAL".equals(agency.getAgencyType())) {
          %>
            <span class="tagmini t-rental">일반 업체</span>
          <%
          }
          %>
          <% if (hasBenefitProduct) { %>
            <span class="tagmini t-benefit">급여 적용</span>
          <% } %>
        </div>

        <div class="addr">
          <%=searchTextHtml(agency.getAddr1())%>
          <%=searchTextHtml(agency.getAddr2())%>
        </div>

        <div class="stat">
          <span>
            전체 <b><%=totalItemCount%>개</b> · 대여 가능 <b><%=availableCount%>개</b>
          </span>
          <span>평균 만족도 <b><%=String.format("%.1f", avgSatisfaction)%></b></span>
          <span>후기 <b><%=reviewCount%>건</b></span>
          <span>누적 대여 <b><%=rentalCount%>회</b></span>
        </div>
      </div>
      <div class="right">
        <div class="fee">
          월 <%=String.format("%,d", minRentFee)%>원
        </div>
        <span class="go">상세 보기 ›</span>
      </div>
    </a>
    <%
    }
    %>

    <%
    // 전체 페이지 수에 따라 현재 페이지, 이전·다음 페이지와 검색 조건을 유지한 링크를 만든다.
    if (totalPage > 1) {
      String pageParam =
          "&keyword=" + java.net.URLEncoder.encode(keyword, "UTF-8")
          + "&category=" + java.net.URLEncoder.encode(category, "UTF-8")
          + "&gu=" + java.net.URLEncoder.encode(gu, "UTF-8")
          + "&available_only=" + (availableOnly ? "Y" : "N")
          + "&benefit_only=" + (benefitOnly ? "Y" : "N")
          + "&sort=" + java.net.URLEncoder.encode(sort, "UTF-8");

      if (agencyType != null) {
        for (int i = 0; i < agencyType.length; i++) {
          pageParam += "&agency_type="
              + java.net.URLEncoder.encode(agencyType[i], "UTF-8");
        }
      }
    %>

    <div class="pager">
      <%
      /* 페이지 번호는 1~10, 11~20 처럼 10개씩 묶어서 보여 준다. 이전·다음은 묶음 단위로 옮기고,
         맨처음·맨끝은 첫·끝 페이지로 간다 (돌보미 찾기 caregiverList.jsp 와 같은 방식) */
      int from = ((nowPage - 1) / 10) * 10 + 1;
      int to = Math.min(totalPage, from + 9);
      String pg = request.getContextPath() + "/share/search.jsp?nowPage=";
      %>
      <% if (nowPage > 1) { %><a href="<%=searchTextHtml(pg + "1" + pageParam)%>">맨처음</a><% } %>
      <% if (from > 1) { %><a href="<%=searchTextHtml(pg + (from - 1) + pageParam)%>">이전</a><% } %>
      <% for (int i = from; i <= to; i++) { %><a class="<%= i == nowPage ? "on" : "" %>" href="<%=searchTextHtml(pg + i + pageParam)%>"><%=i%></a><% } %>
      <% if (to < totalPage) { %><a href="<%=searchTextHtml(pg + (to + 1) + pageParam)%>">다음</a><% } %>
      <% if (nowPage < totalPage) { %><a href="<%=searchTextHtml(pg + totalPage + pageParam)%>">맨끝</a><% } %>
    </div>

    <%
    }
    %>

    <%
    if (vlist.size() == 0) {
    %>
      <%-- 결과가 없을 때 무엇을 풀면 되는지 알려 준다 (SCH-01) --%>
      <div class="empty">
        <p><%= pageTxt.text("share.search.empty") %></p>
        <span><%= pageTxt.text("share.search.empty.desc") %></span>
      </div>
    <%
    }
    %>
  </div>
</main>

<script>
/* 필터를 바꾸면 바로 다시 검색 — JSP에서는 submit 으로 재조회 */
document.querySelectorAll('#filterForm select, #filterForm input').forEach(function(el){
  el.addEventListener('change', function(){ filterForm.submit(); });
});
document.getElementById('resetBtn').addEventListener('click', function(){
  window.location.href = '<%=request.getContextPath()%>/share/search.jsp';
});

<% if ("ok".equals(rentalResult)) { %>
// (10월 2일 수정)
alert('대여 신청이 완료되었습니다.');
history.replaceState(null, '', '<%=request.getContextPath()%>/share/search.jsp');
<% } %>
</script>

<%@ include file="/inc/bottom.jsp" %>
