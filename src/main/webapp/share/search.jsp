<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.share.*" %>
<%@ page import="java.util.Vector" %>
<%
/* ════════════════════════════════════════════════════════════════
   화면 10 · 물품 검색 결과      담당 : 쉐어 ①
   기능 : SCH-01, SCH-02, SCH-04
   테이블 : product, item, agency (전부 조회)
   ════════════════════════════════════════════════════════════════ */

String keyword  = request.getParameter("keyword");
String category = request.getParameter("category");
String gu       = request.getParameter("gu");
String[] agencyType = request.getParameterValues("agency_type");
boolean benefitOnly = request.getParameter("benefit_only") != null;
boolean availableOnly = request.getParameter("available_only") != null;
String sort = request.getParameter("sort");
if (keyword == null)  keyword = "";
if (category == null) category = "";
if (gu == null)       gu = (String)session.getAttribute("guKey");   // 활동 지역이 기본값
if (gu == null)       gu = "";
if (sort == null) sort = "";

SearchMgr mgr = new SearchMgr();

Vector<SearchBean> vlist = mgr.searchAgency(
        keyword,
        category,
        gu,
        agencyType,
        benefitOnly,
        availableOnly,
        sort
);

/* TODO (쉐어 ①)
   SearchMgr mgr = new SearchMgr();
   Vector<AgencyBean> list = mgr.searchAgency(keyword, category, gu,
                                              request.getParameterValues("agency_type"),
                                              "Y".equals(request.getParameter("available_only")),
                                              "Y".equals(request.getParameter("benefit_only")));
   // 어르신 복지용구 + 이용자가 등급 보유면 급여 적용 기관을 앞으로 정렬한다 (SCH-04)
   boolean hasGrade = "Y".equals(session.getAttribute("gradeKey"));
*/

request.setAttribute("menu",  "share");
request.setAttribute("title", "물품 검색 결과");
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
.page-head .search{margin-top:18px}   /* page-head 안에서의 위치만 잡는다 */
</style>

<section class="page-head">
  <div class="page-head-inner">
    <div class="crumb">용품 찾기 &nbsp;›&nbsp; <b>물품 검색 결과</b></div>
    <h1>물품 검색 결과</h1>
    <p>대여 가능한 실물을 보유한 기관만 표시됩니다. 활동 지역이 기본 조건으로 적용돼요.</p>

    <form class="search" method="get" action="<%=request.getContextPath()%>/share/search.jsp">
      <svg width="19" height="19" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
        <circle cx="11" cy="11" r="7"/><path d="M20 20l-3.6-3.6"/>
      </svg>
      <input type="text" name="keyword" value="<%=keyword%>" placeholder="품목명을 입력해주세요">
      <button type="submit">검색</button>
    </form>
    
    <a href="<%=request.getContextPath()%>/member/agencyJoin.jsp">기관 등록</a>
  </div>
</section>

<main>

  <!-- ── 필터 ── -->
  <form class="filter-col" method="get" action="<%=request.getContextPath()%>/share/search.jsp" id="filterForm">
    <input type="hidden" name="keyword" value="<%=keyword%>">
    <div class="card">
      <div class="filter-head">
        <h2>검색 조건</h2>
        <button type="button" id="resetBtn">초기화</button>
      </div>

      <div class="fgroup">
        <h3>분류</h3>
        <select name="category">
          <option value="">전체</option>
          <option value="어르신 복지용구"
          	<%="어르신 복지용구".equals(category) ? "selected" : ""  %>>
          	어르신 복지용구
          </option>
          <option value="장애인 보조기기"
          	<%="장애인 보조기기".equals(category) ? "selected" : ""  %>>
          	장애인 보조기기
          </option>
          <option value="영유아 용품"
          <%="영유아 용품".equals(category) ? "selected" : ""  %>>
          영유아 용품
          </option>
        </select>
      </div>

      <div class="fgroup">
        <h3>지역</h3>
        <select name="gu">
          <option value="">부산 전체</option>
          <option value="해운대구" <%= "해운대구".equals(gu) ? "selected" : "" %>> 해운대구</option> <!-- 이거 수정  -->
          <option value="수영구"<%="수영구".equals(gu) ? "selected" : "" %>>수영구</option>
          <option value="남구"<%="남구".equals(gu) ? "selected" : "" %>>남구</option>
          <option value="동래구"<%="동래구".equals(gu) ? "selected" : "" %>>동래구</option>
          <option value="부산진구"<%="부산진구".equals(gu) ? "selected" : "" %>>부산진구</option>
          <option value="연제구"<%="연제구".equals(gu) ? "selected" : "" %>>연제구</option>
          <option value="금정구"<%="금정구".equals(gu) ? "selected" : "" %>>금정구</option>
          <option value="북구"<%="북구".equals(gu) ? "selected" : "" %>>북구</option>
          <option value="사상구"<%="사상구".equals(gu) ? "selected" : "" %>>사상구</option>
          <option value="사하구"<%="사하구".equals(gu) ? "selected" : "" %>>사하구</option>
          <option value="강서구"<%="강서구".equals(gu) ? "selected" : "" %>>강서구</option>
          <option value="영도구"<%="영도구".equals(gu) ? "selected" : "" %>>영도구</option>
          <option value="중구"<%="중구".equals(gu) ? "selected" : "" %>>중구</option>
          <option value="동구"<%="동구".equals(gu) ? "selected" : "" %>>동구</option>
          <option value="서구"<%="서구".equals(gu) ? "selected" : "" %>>서구</option>
          <option value="기장군"<%="기장군".equals(gu) ? "selected" : "" %>>기장군</option>
        </select>
      </div>

      <div class="fgroup">
        <h3>기관 유형</h3>
        <label class="fcheck"><input type="checkbox" name="agency_type" value="PUBLIC" checked>공공기관<span class="cnt">3</span></label>
        <label class="fcheck"><input type="checkbox" name="agency_type" value="BRANCH" checked>공단 지정 사업소<span class="cnt">4</span></label>
        <label class="fcheck"><input type="checkbox" name="agency_type" value="RENTAL" checked>일반 렌탈 업체<span class="cnt">1</span></label>
      </div>

      <div class="fgroup">
        <h3>대여 조건</h3>
        <label class="fcheck"><input type="checkbox" name="available_only" value="Y" checked>지금 대여 가능한 곳만</label>
        <label class="fcheck"><input type="checkbox" name="benefit_only" value="Y">장기요양 급여 적용</label>
      </div>
    </div>
  </form>

  <!-- ── 결과 ── -->
  <div class="result-col">

    <div class="result-head">
      <h2>해운대구 · 휠체어 <b>8곳</b></h2>
      <select class="sort" name="sort" onchange="this.form && this.form.submit()">
        <option>대여 가능 수량순</option>
        <option>최저 대여료순</option>
        <option>후기 많은순</option>
      </select>
    </div>

    <!-- SCH-04 대여처 우선 안내 -->
    <div class="notice-line">
      <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
        <circle cx="12" cy="12" r="9"/><path d="M12 11v5"/><path d="M12 7.6v.4"/>
      </svg>
      장기요양등급 보유로 등록되어 있어 <b>급여 적용 기관</b>을 먼저 보여드리고 있어요.
    </div>

    <!-- 결과 1 -->
    <a class="agency" href="<%=request.getContextPath()%>/share/agencyDetail.jsp?no=1">
      <div class="thumb">
        <svg width="40" height="40" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round">
          <circle cx="8" cy="18" r="3.6"/><circle cx="18.6" cy="18" r="2.2"/>
          <path d="M8 18V6h2.7l3.2 8.4h4.7"/><path d="M5.8 6h4.2"/>
        </svg>
      </div>
      <div class="body">
        <div class="line1">
          <h3>해운대구 노인복지용구 지원센터</h3>
          <span class="tagmini t-branch">공단 지정</span>
          <span class="tagmini t-benefit">급여 적용</span>
        </div>
        <div class="addr">부산 해운대구 좌동순환로 · 평일 09:00~18:00</div>
        <div class="stat">
          <span>대여 가능 <b>5대</b> / 보유 7대</span>
          <span>후기 24</span>
          <span>평균 만족도 4.7</span>
        </div>
      </div>
      <div class="right">
        <div class="fee"><small>최저 대여료</small>월 22,000원</div>
        <span class="go">상세 보기 ›</span>
      </div>
    </a>

    <!-- 결과 2 -->
    <a class="agency" href="<%=request.getContextPath()%>/share/agencyDetail.jsp?no=2">
      <div class="thumb">
        <svg width="40" height="40" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round">
          <circle cx="8" cy="18" r="3.6"/><circle cx="18.6" cy="18" r="2.2"/>
          <path d="M8 18V6h2.7l3.2 8.4h4.7"/><path d="M5.8 6h4.2"/>
        </svg>
      </div>
      <div class="body">
        <div class="line1">
          <h3>해운대구보건소 복지용구 대여소</h3>
          <span class="tagmini t-public">공공기관</span>
          <span class="tagmini t-benefit">급여 적용</span>
        </div>
        <div class="addr">부산 해운대구 세실로 · 평일 09:00~17:00</div>
        <div class="stat">
          <span>대여 가능 <b>3대</b> / 보유 6대</span>
          <span>후기 18</span>
          <span>평균 만족도 4.5</span>
        </div>
      </div>
      <div class="right">
        <div class="fee"><small>최저 대여료</small>무료</div>
        <span class="go">상세 보기 ›</span>
      </div>
    </a>

    <!-- 결과 3 -->
    <a class="agency" href="<%=request.getContextPath()%>/share/agencyDetail.jsp?no=3">
      <div class="thumb">
        <svg width="40" height="40" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round">
          <circle cx="8" cy="18" r="3.6"/><circle cx="18.6" cy="18" r="2.2"/>
          <path d="M8 18V6h2.7l3.2 8.4h4.7"/><path d="M5.8 6h4.2"/>
        </svg>
      </div>
      <div class="body">
        <div class="line1">
          <h3>우동 실버케어 복지용구</h3>
          <span class="tagmini t-branch">공단 지정</span>
        </div>
        <div class="addr">부산 해운대구 우동1로 · 평일 10:00~19:00, 토 10:00~14:00</div>
        <div class="stat">
          <span>대여 가능 <b>2대</b> / 보유 4대</span>
          <span>후기 11</span>
          <span>평균 만족도 4.2</span>
        </div>
      </div>
      <div class="right">
        <div class="fee"><small>최저 대여료</small>월 28,000원</div>
        <span class="go">상세 보기 ›</span>
      </div>
    </a>

    <!-- 결과 4 -->
    <a class="agency" href="<%=request.getContextPath()%>/share/agencyDetail.jsp?no=4">
      <div class="thumb">
        <svg width="40" height="40" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.4" stroke-linecap="round" stroke-linejoin="round">
          <circle cx="8" cy="18" r="3.6"/><circle cx="18.6" cy="18" r="2.2"/>
          <path d="M8 18V6h2.7l3.2 8.4h4.7"/><path d="M5.8 6h4.2"/>
        </svg>
      </div>
      <div class="body">
        <div class="line1">
          <h3>메디케어 렌탈 해운대점</h3>
          <span class="tagmini t-rental">일반 업체</span>
        </div>
        <div class="addr">부산 해운대구 반송로 · 연중무휴 09:00~20:00</div>
        <div class="stat">
          <span>대여 가능 <b>4대</b> / 보유 9대</span>
          <span>후기 7</span>
          <span>평균 만족도 4.0</span>
        </div>
      </div>
      <div class="right">
        <div class="fee"><small>최저 대여료</small>월 35,000원</div>
        <span class="go">상세 보기 ›</span>
      </div>
    </a>

    <div class="pager">
      <a href="#">이전</a>
      <a class="on" href="#">1</a>
      <a href="#">2</a>
      <a href="#">다음</a>
    </div>

    <!-- 결과가 없을 때 (SCH-01 조건 완화 안내) — JSP에서 분기
    <div class="empty">
      <p>조건에 맞는 기관이 없어요.</p>
      <span>지역을 부산 전체로 넓히거나 대여 조건을 풀어보세요.</span>
    </div>
    -->
  </div>
</main>

<script>
/* 필터를 바꾸면 바로 다시 검색 — JSP에서는 submit 으로 재조회 */
document.querySelectorAll('#filterForm select, #filterForm input').forEach(function(el){
  el.addEventListener('change', function(){ /* filterForm.submit(); */ });
});
document.getElementById('resetBtn').addEventListener('click', function(){
  document.getElementById('filterForm').reset();
});
</script>

<%@ include file="/inc/bottom.jsp" %>
