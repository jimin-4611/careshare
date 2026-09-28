<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.care.*" %>
<%
/* 화면 4 · 돌봄 찾기 홈   담당 : 케어 ① (팀장)
   기능 : REQ-01 진입, JOB-01 진입 / 테이블 : care_request, job_post, tag
   ── 케어 영역은 양방향이다. 보호자가 들어오면 요청서 쪽, 돌보미가 들어오면 공고 쪽을 크게 보여준다. */
request.setAttribute("menu",  "care");
request.setAttribute("title", "돌봄 찾기");

boolean isCgv  = "CAREGIVER".equals(session.getAttribute("typeKey"));

/* TODO (케어 ①)
   RequestMgr mgr = new RequestMgr();
   Vector<CareRequestBean> myReq = mgr.listByMember(idKey, "OPEN");   // 내 진행 중 요청서
   int openCount = mgr.countOpen();                                    // 지금 열려 있는 요청 수
*/
%>
<%@ include file="/inc/top.jsp" %>

<style>
main{width:1200px;margin:0 auto;padding:34px 0 80px}
.two{display:flex;gap:20px;margin-bottom:34px}
.path{flex:1;background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);padding:30px 32px;
  display:flex;flex-direction:column;box-shadow:0 5px 18px rgba(35,66,61,.035)}
.path.hi{border-color:var(--mint);background:linear-gradient(180deg,var(--mint-soft) 0%,#fff 62%)}
.path h2{margin:0 0 8px;font-size:21px;letter-spacing:-.04em}
.path > p{margin:0 0 20px;font-size:14px;color:var(--sub);line-height:1.75}
.path ol{margin:0 0 24px;padding:0;list-style:none;counter-reset:s}
.path ol li{counter-increment:s;position:relative;padding-left:32px;margin-bottom:11px;
  font-size:14px;color:#44544f;line-height:1.6}
.path ol li:before{content:counter(s);position:absolute;left:0;top:0;width:22px;height:22px;
  border-radius:50%;background:var(--mint-soft);color:var(--mint-dark);font-size:12px;
  font-weight:800;display:grid;place-items:center}
.path .go{margin-top:auto}
.path .go .btn{width:100%;height:50px;font-size:15px}
.sec{margin-bottom:34px}
.sec-h{display:flex;align-items:baseline;margin-bottom:14px}
.sec-h h3{margin:0;font-size:18px;letter-spacing:-.03em}
.sec-h a{margin-left:auto;font-size:13px;color:var(--mint-dark);text-decoration:none}
.mine{background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);overflow:hidden;box-shadow:0 5px 18px rgba(35,66,61,.035)}
.mine .r{display:flex;align-items:center;gap:16px;padding:17px 22px;border-bottom:1px solid #f0f4f3}
.mine .r:last-child{border-bottom:0}
.mine .r:hover{background:#fbfdfc}
.mine .t{flex:1;min-width:0}
.mine .t b{font-size:15px;display:block;margin-bottom:4px}
.mine .t small{font-size:13px;color:var(--sub)}
.mine .n{text-align:right;font-size:13px;color:var(--sub);flex:none}
.mine .n b{display:block;font-size:17px;color:var(--mint-dark);font-weight:800}
.tagbar{display:flex;flex-wrap:wrap;gap:8px}
.tagbar a{border:1px solid #dce9e5;background:#fff;border-radius:var(--r-pill);padding:9px 16px;
  font-size:13px;color:#5b6b68;text-decoration:none}
.tagbar a:hover{border-color:var(--mint);color:var(--mint-dark)}
.tagbar a small{color:#9ba7a4;margin-left:5px}
</style>

<section class="page-head">
  <div class="page-head-inner">
    <h1>돌봄 찾기</h1>
    <p>돌봄이 필요한 분과 돌봄을 하실 분이 서로 찾습니다. 부산광역시 안에서만 연결됩니다.</p>
  </div>
</section>

<main>
  <div class="two">
    <div class="path<%= isCgv ? "" : " hi" %>">
      <h2>돌봄이 필요합니다</h2>
      <p>어떤 도움이 필요한지 적어 두시면, 조건이 맞는 돌보미를 점수 순으로 찾아 드립니다.</p>
      <ol>
        <li>요청서에 대상, 필요한 도움, 요일과 시각, 지역을 적습니다</li>
        <li>맞는 돌보미가 점수와 이유와 함께 나옵니다</li>
        <li>최대 5명까지 문의해 보고, 한 명과 확정합니다</li>
      </ol>
      <div class="go">
        <a class="btn btn-primary" href="<%=request.getContextPath()%>/care/requestForm.jsp">요청서 작성하기</a>
      </div>
    </div>

    <div class="path<%= isCgv ? " hi" : "" %>">
      <h2>돌봄 일을 찾습니다</h2>
      <p>가능한 조건을 공고로 올려 두시면, 보호자가 먼저 찾아옵니다. 열려 있는 요청서를 직접 보실 수도 있습니다.</p>
      <ol>
        <li>돌보미 등록으로 가능한 조건을 적습니다</li>
        <li>구직 공고를 올리면 검색에 나옵니다</li>
        <li>열려 있는 요청서를 보고 먼저 제안할 수 있습니다</li>
      </ol>
      <div class="go">
        <a class="btn <%= isCgv ? "btn-primary" : "btn-ghost" %>"
           href="<%=request.getContextPath()%>/care/jobPost.jsp">구직 공고 올리기</a>
      </div>
    </div>
  </div>

  <div class="sec">
    <div class="sec-h">
      <h3>내 요청서</h3>
      <a href="<%=request.getContextPath()%>/mypage/index.jsp">전체 보기</a>
    </div>
    <div class="mine">
      <%-- TODO : for (CareRequestBean r : myReq) { ... } / 없으면 .empty 표시 --%>
      <div class="r">
        <span class="badge b-mint">모집 중</span>
        <span class="t"><b>어머니 주간 돌봄 · 해운대구</b>
          <small>월 · 수 · 금 &nbsp;09:00 ~ 14:00 &nbsp;|&nbsp; 2026-10-01 부터 &nbsp;|&nbsp; 시간당 15,000원</small></span>
        <span class="n"><b>12</b>명 추천</span>
        <a class="btn btn-ghost btn-sm" href="<%=request.getContextPath()%>/care/recommend.jsp?request_no=128">추천 보기</a>
      </div>
      <div class="r">
        <span class="badge b-yellow">문의 중</span>
        <span class="t"><b>아버지 병원 동행 · 남구</b>
          <small>화 · 목 &nbsp;13:00 ~ 17:00 &nbsp;|&nbsp; 2026-10-05 부터 &nbsp;|&nbsp; 협의</small></span>
        <span class="n"><b>3</b>명 문의</span>
        <a class="btn btn-ghost btn-sm" href="<%=request.getContextPath()%>/care/chat.jsp?link_no=41">대화 보기</a>
      </div>
    </div>
  </div>

  <div class="sec">
    <div class="sec-h"><h3>상황으로 찾아보기</h3></div>
    <div class="tagbar">
      <%-- TODO : for (TagBean t : sitTags) { ... } · 숫자는 그 태그의 열린 요청 수 --%>
      <a href="<%=request.getContextPath()%>/care/requestList.jsp?tag=1">치매 초기 <small>14</small></a>
      <a href="<%=request.getContextPath()%>/care/requestList.jsp?tag=2">거동 불편 <small>22</small></a>
      <a href="<%=request.getContextPath()%>/care/requestList.jsp?tag=3">퇴원 후 회복기 <small>9</small></a>
      <a href="<%=request.getContextPath()%>/care/requestList.jsp?tag=4">재활 중 <small>7</small></a>
      <a href="<%=request.getContextPath()%>/care/requestList.jsp?tag=5">와상 상태 <small>4</small></a>
      <a href="<%=request.getContextPath()%>/care/requestList.jsp?tag=6">혼자 계심 <small>18</small></a>
    </div>
  </div>
</main>

<%@ include file="/inc/bottom.jsp" %>
