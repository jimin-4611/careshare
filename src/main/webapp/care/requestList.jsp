<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.care.*" %>
<%
/* 화면 9-2 · 열린 요청서 찾기   담당 : 케어 ②
   기능 : CGV-04, CGV-08, MAT-07 / 테이블 : care_request, request_option, tag
   ── 돌보미가 보는 화면. 보호자의 실명과 상세 주소는 나오지 않는다(구 단위까지만). */
request.setAttribute("menu",  "care");
request.setAttribute("title", "열린 요청서");
String tag = request.getParameter("tag");
/* TODO (케어 ②)
   RequestMgr mgr = new RequestMgr();
   Vector<CareRequestBean> list = mgr.listOpen(region, target, day, tag, page); */
%>
<%@ include file="/inc/top.jsp" %>

<style>
main{width:1200px;margin:0 auto;padding:30px 0 80px}
.fbar{background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);padding:18px 22px;
  margin-bottom:18px;display:flex;gap:12px;align-items:flex-end;flex-wrap:wrap;box-shadow:0 5px 18px rgba(35,66,61,.035)}
.fbar .field{margin:0;flex:1;min-width:150px}
.fbar .field label{font-size:12px;color:var(--sub);margin-bottom:6px;display:block}
.fbar .btn{flex:none;height:46px}
.tagbar{display:flex;flex-wrap:wrap;gap:8px;margin-bottom:18px}
.tagbar a{border:1px solid #dce9e5;background:#fff;border-radius:var(--r-pill);padding:8px 15px;
  font-size:13px;color:#5b6b68;text-decoration:none}
.tagbar a.on{background:var(--mint-soft);border-color:var(--mint);color:var(--mint-dark);font-weight:700}
.ch{display:flex;align-items:center;margin-bottom:14px}
.ch .cnt{font-size:14px;color:var(--sub)}
.ch .cnt b{color:var(--text);font-weight:800}
.ch .tabs{margin-left:auto}
.rq{background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);padding:20px 24px;margin-bottom:12px;
  display:flex;gap:20px;align-items:flex-start;box-shadow:0 5px 18px rgba(35,66,61,.035)}
.rq:hover{border-color:#c7e2dc}
.rq .main{flex:1;min-width:0}
.rq h4{margin:0 0 7px;font-size:16px;display:flex;align-items:center;gap:8px}
.rq .m{font-size:13px;color:var(--sub);margin-bottom:11px;line-height:1.7}
.rq .m b{color:#44544f}
.rq .tg{display:flex;flex-wrap:wrap;gap:6px}
.rq .tg span{background:#f0f4f3;color:#6d7c79;border-radius:var(--r-pill);padding:5px 11px;font-size:12px}
.rq .tg span.sit{background:var(--mint-soft);color:var(--mint-dark);font-weight:700}
.rq .side{width:132px;flex:none;text-align:right;border-left:1px solid #eef3f1;padding-left:20px}
.rq .side .pay{font-size:18px;font-weight:800;color:var(--mint-dark);letter-spacing:-.03em}
.rq .side .pay small{font-size:12px;color:#9ba7a4;font-weight:400;display:block;margin-top:2px}
.rq .side .btn{width:100%;margin-top:14px}
.rq .side .ago{font-size:12px;color:#9ba7a4;margin-top:9px}
</style>

<section class="page-head">
  <div class="page-head-inner">
    <div class="crumb">돌봄 찾기 &nbsp;›&nbsp; <b>열린 요청서</b></div>
    <h1>지금 돌보미를 찾는 요청</h1>
    <p>마음에 드는 요청에 먼저 제안하실 수 있습니다. 보호자의 실명과 상세 주소는 매칭 확정 뒤에 공개됩니다.</p>
  </div>
</section>

<main>
  <form class="fbar" method="get">
    <div class="field">
      <label>지역</label>
      <select name="region">
        <option value="">부산 전체</option>
        <option>해운대구</option><option>수영구</option><option>남구</option><option>동래구</option>
        <option>연제구</option><option>부산진구</option><option>금정구</option><option>북구</option>
        <option>사상구</option><option>사하구</option><option>강서구</option><option>서구</option>
        <option>중구</option><option>동구</option><option>영도구</option><option>기장군</option>
      </select>
    </div>
    <div class="field">
      <label>대상</label>
      <select name="target">
        <option value="">모두</option><option value="SENIOR">어르신</option>
        <option value="DISABLED">장애가 있는 가족</option><option value="INFANT">아이</option>
      </select>
    </div>
    <div class="field">
      <label>형태</label>
      <select name="req_type">
        <option value="">모두</option><option value="REGULAR">정기</option>
        <option value="TEMP">단기</option><option value="ONCE">하루</option>
      </select>
    </div>
    <div class="field">
      <label>내 조건과 맞는 것만</label>
      <select name="fit"><option value="">모두 보기</option><option value="Y">내 요일·시각과 겹치는 것만</option></select>
    </div>
    <button type="submit" class="btn btn-primary">찾기</button>
  </form>

  <div class="tagbar">
    <a class="<%= tag==null ? "on" : "" %>" href="?">전체</a>
    <a class="<%= "1".equals(tag) ? "on" : "" %>" href="?tag=1">치매 초기</a>
    <a class="<%= "2".equals(tag) ? "on" : "" %>" href="?tag=2">거동 불편</a>
    <a class="<%= "3".equals(tag) ? "on" : "" %>" href="?tag=3">퇴원 후 회복기</a>
    <a class="<%= "4".equals(tag) ? "on" : "" %>" href="?tag=4">재활 중</a>
    <a class="<%= "5".equals(tag) ? "on" : "" %>" href="?tag=5">와상 상태</a>
    <a class="<%= "6".equals(tag) ? "on" : "" %>" href="?tag=6">혼자 계심</a>
  </div>

  <div class="ch">
    <span class="cnt">열린 요청 <b>34</b>건</span>
    <div class="tabs"><a class="on" href="#">최신 순</a><a href="#">금액 높은 순</a><a href="#">가까운 순</a></div>
  </div>

  <%-- TODO : for (CareRequestBean r : list) { ... } --%>
  <div class="rq">
    <div class="main">
      <h4>어머니 주간 돌봄 구합니다 <span class="badge b-mint">모집 중</span></h4>
      <div class="m">
        어르신 (78세) · <b>해운대구 좌동</b><br>
        월 · 수 · 금 &nbsp; <b>09:00 ~ 14:00</b> &nbsp;|&nbsp; 2026-10-01 부터 정기 &nbsp;|&nbsp; 하루 5시간
      </div>
      <div class="tg">
        <span class="sit">치매 초기</span><span class="sit">거동 불편</span>
        <span>식사 보조</span><span>병원 동행</span><span>투약 확인</span><span>말벗</span>
      </div>
    </div>
    <div class="side">
      <div class="pay">15,000원<small>시간당 · 협의 가능</small></div>
      <a class="btn btn-primary btn-sm" href="<%=request.getContextPath()%>/care/offer.jsp?request_no=128">제안하기</a>
      <div class="ago">2시간 전</div>
    </div>
  </div>

  <div class="rq">
    <div class="main">
      <h4>아버지 병원 동행 <span class="badge b-yellow">문의 3</span></h4>
      <div class="m">
        어르신 (81세) · <b>남구 대연동</b><br>
        화 · 목 &nbsp; <b>13:00 ~ 17:00</b> &nbsp;|&nbsp; 2026-10-05 부터 단기 &nbsp;|&nbsp; 하루 4시간
      </div>
      <div class="tg">
        <span class="sit">퇴원 후 회복기</span>
        <span>병원 동행</span><span>이동·외출 보조</span>
      </div>
    </div>
    <div class="side">
      <div class="pay">협의<small>금액을 적지 않음</small></div>
      <a class="btn btn-primary btn-sm" href="<%=request.getContextPath()%>/care/offer.jsp?request_no=131">제안하기</a>
      <div class="ago">어제</div>
    </div>
  </div>

  <div class="rq">
    <div class="main">
      <h4>야간 돌봄 구합니다 <span class="badge b-mint">모집 중</span></h4>
      <div class="m">
        어르신 (85세) · <b>동래구 명륜동</b><br>
        월 · 화 · 수 · 목 · 금 &nbsp; <b>22:00 ~ 06:00</b> &nbsp;|&nbsp; 2026-10-01 부터 정기 &nbsp;|&nbsp; 하루 8시간 (야간)
      </div>
      <div class="tg">
        <span class="sit">와상 상태</span><span>야간 돌봄</span><span>투약 확인</span><span>목욕·위생</span>
      </div>
    </div>
    <div class="side">
      <div class="pay">18,000원<small>시간당</small></div>
      <a class="btn btn-primary btn-sm" href="<%=request.getContextPath()%>/care/offer.jsp?request_no=134">제안하기</a>
      <div class="ago">3일 전</div>
    </div>
  </div>

  <div class="pager"><a class="on" href="#">1</a><a href="#">2</a><a href="#">3</a><a href="#">다음</a></div>
</main>

<%@ include file="/inc/bottom.jsp" %>
