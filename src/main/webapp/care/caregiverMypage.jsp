<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.care.*" %>
<%
/* 화면 9-1 · 돌보미 마이페이지   담당 : 케어 ②
   기능 : CGV-05, JOB-06, STA-04 / 테이블 : caregiver, job_post, care_link, care_request
   ── 보호자용 마이페이지(화면 22)와 쓰는 테이블이 달라서 화면을 나눴다. */
request.setAttribute("menu",  "care");
request.setAttribute("title", "돌보미 마이페이지");
if (session.getAttribute("idKey") == null) { response.sendRedirect(request.getContextPath()+"/member/login.jsp"); return; }
String tab = request.getParameter("tab");
if (tab == null) tab = "link";
/* TODO (케어 ②)
   CaregiverMgr mgr = new CaregiverMgr();
   CaregiverBean me   = mgr.getCaregiver(idKey);
   Vector<CareLinkBean>  links = mgr.listLink(idKey, tab);
   Vector<JobPostBean>   posts = mgr.listPost(idKey); */
%>
<%@ include file="/inc/top.jsp" %>

<style>
main{width:1200px;margin:0 auto;padding:30px 0 80px;display:flex;gap:24px;align-items:flex-start}
.side{width:280px;flex:none;position:sticky;top:98px}
.body{flex:1;min-width:0}
.me{background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);padding:24px;text-align:center;
  margin-bottom:16px;box-shadow:0 5px 18px rgba(35,66,61,.035)}
.me .av{width:74px;height:74px;border-radius:22px;margin:0 auto 13px;background:#dcf2ed;color:#237f72;
  display:grid;place-items:center;font-size:25px;font-weight:800}
.me h3{margin:0 0 5px;font-size:17px}
.me .sub2{font-size:13px;color:var(--sub);margin-bottom:16px}
.me .sw{display:flex;align-items:center;justify-content:center;gap:9px;background:var(--bg);
  border-radius:var(--r-sm);padding:11px;font-size:13px}
.me .sw b{color:var(--mint-dark)}
.me .btn{width:100%;margin-top:12px}
.stat{background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);padding:20px 22px;box-shadow:0 5px 18px rgba(35,66,61,.035)}
.stat h3{margin:0 0 14px;font-size:15px}
.stat .s{display:flex;justify-content:space-between;font-size:14px;padding:8px 0;
  border-bottom:1px solid #f4f7f6}
.stat .s:last-child{border-bottom:0}
.stat .s span{color:var(--sub)}
.stat .s b{font-weight:800}
.stat .s b.star{color:#c99a1f}
.lk{background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);padding:20px 24px;margin-bottom:12px;
  display:flex;gap:18px;align-items:center;box-shadow:0 5px 18px rgba(35,66,61,.035)}
.lk .t{flex:1;min-width:0}
.lk .t b{font-size:15px;display:block;margin-bottom:5px}
.lk .t small{font-size:13px;color:var(--sub);line-height:1.7;display:block}
.lk .a{flex:none;display:flex;gap:8px}
</style>

<section class="page-head">
  <div class="page-head-inner"><h1>돌보미 마이페이지</h1><p>내 프로필과 매칭 현황을 한 곳에서 봅니다.</p></div>
</section>

<main>
  <div class="side">
    <div class="me">
      <div class="av">김</div>
      <h3>김영순</h3>
      <div class="sub2">돌보미 · 해운대구, 수영구, 남구</div>
      <div class="sw">지금 상태 &nbsp;<b>활동 중</b></div>
      <a class="btn btn-ghost btn-sm" href="<%=request.getContextPath()%>/care/statusProc.jsp?st=REST">쉬어가기로 바꾸기</a>
      <a class="btn btn-ghost btn-sm" href="<%=request.getContextPath()%>/member/caregiverJoin.jsp">프로필 고치기</a>
    </div>
    <div class="stat">
      <h3>내 기록</h3>
      <div class="s"><span>평균 평점</span><b class="star">★ 4.9</b></div>
      <div class="s"><span>받은 후기</span><b>12</b></div>
      <div class="s"><span>매칭 완료</span><b>18</b></div>
      <div class="s"><span>응답률</span><b>94%</b></div>
      <div class="s"><span>커뮤니티 답변 채택</span><b>7</b></div>
      <div class="s"><span>쌓인 상황 경험</span><b>3종</b></div>
    </div>
  </div>

  <div class="body">
    <div class="tabs" style="margin-bottom:16px">
      <a class="<%= "link".equals(tab)?"on":"" %>" href="?tab=link">진행 중 매칭</a>
      <a class="<%= "wait".equals(tab)?"on":"" %>" href="?tab=wait">문의·제안</a>
      <a class="<%= "done".equals(tab)?"on":"" %>" href="?tab=done">완료</a>
      <a class="<%= "post".equals(tab)?"on":"" %>" href="?tab=post">내 공고</a>
      <a class="<%= "review".equals(tab)?"on":"" %>" href="?tab=review">받은 후기</a>
    </div>

    <%-- TODO : tab 값에 따라 다른 목록을 돌린다 --%>
    <div class="lk">
      <span class="badge b-mint">진행 중</span>
      <span class="t"><b>이○○ 보호자 · 어르신 주간 돌봄</b>
        <small>월 · 수 · 금 &nbsp;09:00 ~ 14:00 &nbsp;|&nbsp; 2026-10-01 ~ 12-31 &nbsp;|&nbsp; 시간당 15,000원<br>
        해운대구 좌동 · 확정일 2026-09-21</small></span>
      <span class="a">
        <a class="btn btn-ghost btn-sm" href="<%=request.getContextPath()%>/care/chat.jsp?link_no=52">대화</a>
        <a class="btn btn-primary btn-sm" href="<%=request.getContextPath()%>/care/matchDetail.jsp?link_no=52">상세</a>
      </span>
    </div>
    <div class="lk">
      <span class="badge b-yellow">제안함</span>
      <span class="t"><b>박○○ 보호자 · 병원 동행</b>
        <small>화 · 목 &nbsp;13:00 ~ 17:00 &nbsp;|&nbsp; 2026-10-05 부터 단기<br>
        남구 대연동 · 어제 제안</small></span>
      <span class="a">
        <a class="btn btn-primary btn-sm" href="<%=request.getContextPath()%>/care/chat.jsp?link_no=58">대화</a>
      </span>
    </div>
    <div class="lk">
      <span class="badge b-gray">완료</span>
      <span class="t"><b>최○○ 보호자 · 어르신 주간 돌봄</b>
        <small>2026-06-01 ~ 2026-08-31 &nbsp;|&nbsp; 후기 ★ 5.0 받음<br>
        수영구 광안동</small></span>
      <span class="a">
        <a class="btn btn-ghost btn-sm" href="<%=request.getContextPath()%>/care/matchDetail.jsp?link_no=44">상세</a>
      </span>
    </div>

    <div class="pager"><a class="on" href="#">1</a><a href="#">2</a><a href="#">다음</a></div>
  </div>
</main>

<%@ include file="/inc/bottom.jsp" %>
