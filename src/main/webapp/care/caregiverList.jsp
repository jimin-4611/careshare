<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.care.*" %>
<%
/* 화면 6-1 · 돌보미 검색   담당 : 케어 ②
   기능 : CGV-02, JOB-04 / 테이블 : caregiver, caregiver_option, job_post
   ── 요청서 없이 그냥 둘러보는 화면. 점수는 나오지 않는다(요청서가 있어야 계산된다). */
request.setAttribute("menu",  "care");
request.setAttribute("title", "돌보미 찾기");

String region = request.getParameter("region");
String target = request.getParameter("target");
String day    = request.getParameter("day");
/* TODO (케어 ②)
   CaregiverMgr mgr = new CaregiverMgr();
   Vector<CaregiverBean> list = mgr.search(region, target, day, page);
   int total = mgr.countSearch(region, target, day); */
%>
<%@ include file="/inc/top.jsp" %>

<style>
main{width:1200px;margin:0 auto;padding:30px 0 80px;display:flex;gap:22px;align-items:flex-start}
.filter{width:262px;flex:none;background:#fff;border:1px solid var(--line);
  border-radius:var(--r-lg);padding:22px;position:sticky;top:98px;box-shadow:0 5px 18px rgba(35,66,61,.035)}
.filter h3{margin:0 0 16px;font-size:15px}
.fg{margin-bottom:20px}
.fg h4{margin:0 0 9px;font-size:13px;color:var(--sub);font-weight:700}
.fg label{display:flex;align-items:center;gap:8px;font-size:14px;color:#44544f;
  padding:5px 0;cursor:pointer}
.filter .btn{width:100%}
.cards{flex:1;min-width:0}
.ch{display:flex;align-items:center;margin-bottom:14px}
.ch .cnt{font-size:14px;color:var(--sub)}
.ch .cnt b{color:var(--text);font-weight:800}
.ch .tabs{margin-left:auto}
.grid3{display:grid;grid-template-columns:repeat(3,1fr);gap:14px}
.ccard{background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);padding:20px;
  text-align:center;text-decoration:none;color:inherit;display:block;box-shadow:0 5px 18px rgba(35,66,61,.035)}
.ccard:hover{border-color:#c7e2dc}
.ccard .av{width:66px;height:66px;border-radius:20px;margin:0 auto 12px;background:#dcf2ed;
  color:#237f72;display:grid;place-items:center;font-size:22px;font-weight:800}
.ccard h4{margin:0 0 5px;font-size:16px}
.ccard .m{font-size:13px;color:var(--sub);margin-bottom:11px;line-height:1.6}
.ccard .m b{color:#c99a1f}
.ccard .tg{display:flex;flex-wrap:wrap;gap:5px;justify-content:center;margin-bottom:13px;min-height:26px}
.ccard .tg span{background:#f0f4f3;color:#6d7c79;border-radius:var(--r-pill);padding:4px 10px;font-size:12px}
.ccard .pay{font-size:15px;font-weight:800;color:var(--mint-dark)}
.ccard .pay small{font-size:12px;color:#9ba7a4;font-weight:400}
</style>

<section class="page-head">
  <div class="page-head-inner">
    <div class="crumb">돌봄 찾기 &nbsp;›&nbsp; <b>돌보미 찾기</b></div>
    <h1>돌보미 찾기</h1>
    <p>요청서를 쓰시면 조건에 맞는 분을 점수 순으로 찾아 드립니다. 여기서는 그냥 둘러보실 수 있습니다.</p>
  </div>
</section>

<main>
  <form class="filter" method="get">
    <h3>조건으로 좁히기</h3>
    <div class="fg">
      <h4>지역</h4>
      <select name="region">
        <option value="">부산 전체</option>
        <option>해운대구</option><option>수영구</option><option>남구</option>
        <option>동래구</option><option>연제구</option><option>부산진구</option>
        <option>금정구</option><option>북구</option><option>사상구</option>
        <option>사하구</option><option>강서구</option><option>서구</option>
        <option>중구</option><option>동구</option><option>영도구</option><option>기장군</option>
      </select>
    </div>
    <div class="fg">
      <h4>돌볼 대상</h4>
      <label><input type="checkbox" name="target" value="SENIOR"> 어르신</label>
      <label><input type="checkbox" name="target" value="DISABLED"> 장애가 있는 가족</label>
      <label><input type="checkbox" name="target" value="INFANT"> 아이</label>
    </div>
    <div class="fg">
      <h4>가능한 일</h4>
      <label><input type="checkbox" name="task" value="MEAL"> 식사 보조</label>
      <label><input type="checkbox" name="task" value="HOSPITAL"> 병원 동행</label>
      <label><input type="checkbox" name="task" value="MED"> 투약 확인</label>
      <label><input type="checkbox" name="task" value="MOVE"> 이동·외출 보조</label>
      <label><input type="checkbox" name="task" value="NIGHT"> 야간 돌봄</label>
    </div>
    <div class="fg">
      <h4>요일</h4>
      <label><input type="checkbox" name="day" value="0"> 월</label>
      <label><input type="checkbox" name="day" value="1"> 화</label>
      <label><input type="checkbox" name="day" value="2"> 수</label>
      <label><input type="checkbox" name="day" value="3"> 목</label>
      <label><input type="checkbox" name="day" value="4"> 금</label>
      <label><input type="checkbox" name="day" value="5"> 토</label>
      <label><input type="checkbox" name="day" value="6"> 일</label>
    </div>
    <button type="submit" class="btn btn-primary">이 조건으로 찾기</button>
  </form>

  <div class="cards">
    <div class="ch">
      <span class="cnt">모두 <b>48</b>명</span>
      <div class="tabs">
        <a class="on" href="#">평점 순</a><a href="#">경력 순</a><a href="#">금액 낮은 순</a>
      </div>
    </div>

    <div class="grid3">
      <%-- TODO : for (CaregiverBean c : list) { ... } --%>
      <a class="ccard" href="<%=request.getContextPath()%>/care/caregiverProfile.jsp?id=bbb">
        <div class="av">김</div>
        <h4>김○○ <span class="badge b-mint">우수</span></h4>
        <div class="m">여성 · 50대 · 해운대구<br><b>★ 4.9</b> · 후기 12 · 경력 5년</div>
        <div class="tg"><span>식사 보조</span><span>병원 동행</span><span>말벗</span></div>
        <div class="pay">15,000원 <small>/ 시간</small></div>
      </a>
      <a class="ccard" href="<%=request.getContextPath()%>/care/caregiverProfile.jsp?id=ccc">
        <div class="av">박</div>
        <h4>박○○</h4>
        <div class="m">여성 · 40대 · 수영구<br><b>★ 4.7</b> · 후기 8 · 경력 3년</div>
        <div class="tg"><span>식사 보조</span><span>집안 정리</span></div>
        <div class="pay">14,000원 <small>/ 시간</small></div>
      </a>
      <a class="ccard" href="<%=request.getContextPath()%>/care/caregiverProfile.jsp?id=ddd">
        <div class="av">최</div>
        <h4>최○○</h4>
        <div class="m">남성 · 60대 · 남구<br><b>★ 4.8</b> · 후기 15 · 경력 7년</div>
        <div class="tg"><span>이동 보조</span><span>야간 돌봄</span><span>목욕</span></div>
        <div class="pay">16,000원 <small>/ 시간</small></div>
      </a>
    </div>

    <div class="pager"><a class="on" href="#">1</a><a href="#">2</a><a href="#">3</a><a href="#">다음</a></div>
  </div>
</main>

<%@ include file="/inc/bottom.jsp" %>
