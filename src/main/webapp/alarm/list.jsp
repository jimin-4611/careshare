<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.common.*" %>
<%
/* 화면 21 · 알림 목록   담당 : 쉐어 ②
   기능 : ALM-01 ~ ALM-04 / 테이블 : alarm, return_alert
   ── alarm 한 테이블에 케어·쉐어·커뮤니티 알림을 모두 담는다.
      alarm_type 으로 구분하고, link_url 로 해당 화면으로 보낸다. */
request.setAttribute("menu",  "");
request.setAttribute("title", "알림");
if (session.getAttribute("idKey") == null) { response.sendRedirect(request.getContextPath()+"/member/login.jsp"); return; }
String type = request.getParameter("type");
/* TODO (쉐어 ②)
   AlarmMgr mgr = new AlarmMgr();
   Vector<AlarmBean> list = mgr.listAlarm(idKey, type, page);
   int unread = mgr.countUnread(idKey); */
%>
<%@ include file="/inc/top.jsp" %>

<style>
main{width:840px;margin:0 auto;padding:30px 0 80px}
.hd{display:flex;align-items:center;margin-bottom:16px}
.hd .tabs{flex:1}
.al{background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);overflow:hidden;box-shadow:0 5px 18px rgba(35,66,61,.035)}
.a2{display:flex;gap:15px;align-items:flex-start;padding:18px 22px;border-bottom:1px solid #f0f4f3;
  text-decoration:none;color:inherit}
.a2:last-child{border-bottom:0}
.a2:hover{background:#fbfdfc}
.a2.new{background:var(--mint-soft)}
.a2.new:hover{background:#daf0eb}
.a2 .ic{width:38px;height:38px;border-radius:12px;flex:none;display:grid;place-items:center;
  font-size:12px;font-weight:800}
.a2 .ic.care{background:#dcf2ed;color:#237f72}
.a2 .ic.share{background:#fdf0d9;color:#96731c}
.a2 .ic.comm{background:#e6ecfa;color:#3f5691}
.a2 .ic.sys{background:#f0f4f3;color:#7b8a87}
.a2 .ic.danger{background:#fbe3da;color:#a8512e}
.a2 .t{flex:1;min-width:0}
.a2 .t b{font-size:14px;display:block;margin-bottom:4px}
.a2 .t p{margin:0;font-size:13px;color:var(--sub);line-height:1.65}
.a2 .tm{flex:none;font-size:12px;color:#9ba7a4;padding-top:2px}
.a2 .dot{width:7px;height:7px;border-radius:50%;background:var(--mint);flex:none;margin-top:8px}
.nonebox{padding:70px 20px;text-align:center;color:#9ba7a4;font-size:15px}
</style>

<section class="page-head">
  <div class="page-head-inner">
    <h1>알림</h1>
    <p>매칭, 대여, 커뮤니티에서 온 소식을 한 곳에서 봅니다.</p>
  </div>
</section>

<main>
  <div class="hd">
    <div class="tabs">
      <a class="<%= type==null?"on":"" %>" href="?">전체 <b>18</b></a>
      <a class="<%= "CARE".equals(type)?"on":"" %>"  href="?type=CARE">돌봄</a>
      <a class="<%= "SHARE".equals(type)?"on":"" %>" href="?type=SHARE">복지용구</a>
      <a class="<%= "COMM".equals(type)?"on":"" %>"  href="?type=COMM">커뮤니티</a>
      <a class="<%= "N".equals(request.getParameter("read"))?"on":"" %>" href="?read=N">안 읽음 <b>5</b></a>
    </div>
    <a class="btn btn-ghost btn-sm" href="<%=request.getContextPath()%>/alarm/alarmProc.jsp?act=readall">모두 읽음</a>
  </div>

  <div class="al">
    <%-- TODO : for (AlarmBean a : list) { a.getAlarmType() 으로 .ic 클래스와 문구를 고른다 } --%>
    <a class="a2 new" href="<%=request.getContextPath()%>/care/chat.jsp?link_no=52">
      <span class="ic care">돌봄</span>
      <span class="t"><b>김○○ 돌보미가 제안을 보냈습니다</b>
        <p>월·수·금 09:00~14:00 · 시간당 15,000원 · 요청서 #128</p></span>
      <span class="tm">10분 전</span><span class="dot"></span>
    </a>
    <a class="a2 new" href="<%=request.getContextPath()%>/share/rentalManage.jsp?st=WAIT">
      <span class="ic share">대여</span>
      <span class="t"><b>대여 신청이 승인되었습니다</b>
        <p>수동 휠체어 · 해운대복지용구센터 · 10월 1일부터 방문 수령</p></span>
      <span class="tm">1시간 전</span><span class="dot"></span>
    </a>
    <a class="a2 new" href="<%=request.getContextPath()%>/community/read.jsp?board_no=214">
      <span class="ic comm">커뮤</span>
      <span class="t"><b>내 답변이 채택되었습니다</b>
        <p>"치매 초기 아버지, 처음 한 달에 알아 두면 좋은 것들"</p></span>
      <span class="tm">3시간 전</span><span class="dot"></span>
    </a>
    <a class="a2 new" href="<%=request.getContextPath()%>/mypage/index.jsp?tab=rental">
      <span class="ic danger">반납</span>
      <span class="t"><b>반납일이 3일 남았습니다</b>
        <p>전동 침대 · 해운대복지용구센터 · 반납일 2026-09-26</p></span>
      <span class="tm">오늘 09:00</span><span class="dot"></span>
    </a>
    <a class="a2 new" href="<%=request.getContextPath()%>/care/recommend.jsp?request_no=128">
      <span class="ic care">돌봄</span>
      <span class="t"><b>조건에 맞는 돌보미가 3명 더 늘었습니다</b>
        <p>요청서 #128 · 어머니 주간 돌봄 · 해운대구</p></span>
      <span class="tm">어제</span><span class="dot"></span>
    </a>
    <a class="a2" href="<%=request.getContextPath()%>/care/matchDetail.jsp?link_no=52">
      <span class="ic care">돌봄</span>
      <span class="t"><b>매칭이 확정되었습니다</b>
        <p>김영순 돌보미 · 실명과 연락처가 공개되었습니다</p></span>
      <span class="tm">2일 전</span>
    </a>
    <a class="a2" href="<%=request.getContextPath()%>/community/read.jsp?board_no=214">
      <span class="ic comm">커뮤</span>
      <span class="t"><b>내 글에 답변이 달렸습니다</b>
        <p>최○○ 돌보미 · "셋째 항목에 덧붙입니다..."</p></span>
      <span class="tm">3일 전</span>
    </a>
    <a class="a2" href="<%=request.getContextPath()%>/mypage/index.jsp">
      <span class="ic sys">안내</span>
      <span class="t"><b>케어쉐어에 오신 것을 환영합니다</b>
        <p>요청서를 쓰시면 조건에 맞는 돌보미를 찾아 드립니다.</p></span>
      <span class="tm">09-15</span>
    </a>
  </div>

  <div class="pager"><a class="on" href="#">1</a><a href="#">2</a><a href="#">다음</a></div>

  <p style="font-size:13px;color:var(--sub);margin-top:18px;line-height:1.8">
    반납 알림은 반납일 3일 전, 당일, 그리고 연체된 날에 자동으로 옵니다.
    같은 건에 대해 하루에 두 번 오지 않습니다.
  </p>
</main>

<%@ include file="/inc/bottom.jsp" %>
