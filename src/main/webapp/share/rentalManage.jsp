<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.share.*" %>
<%
/* 화면 16 · 신청·반납 처리   담당 : 쉐어 ②
   기능 : RNT-04 ~ RNT-07, RTN-02, RTN-03 / 테이블 : rental, item, return_alert
   ── 승인할 때 item 1대를 고른다. 이때 item.status 가 ABLE → RENT 로 바뀐다.
   ── 반납 처리하면 RENT → CHECK(점검) 또는 ABLE 로 돌아간다. */
request.setAttribute("menu",  "share");
request.setAttribute("title", "신청·반납 처리");
if (!"AGENCY".equals(session.getAttribute("typeKey"))) { response.sendRedirect(request.getContextPath()+"/index.jsp"); return; }
String st = request.getParameter("st");
if (st == null) st = "WAIT";
/* TODO (쉐어 ②)
   RentalMgr mgr = new RentalMgr();
   Vector<RentalBean> list = mgr.listByAgency(agencyNo, st, page);
   // 승인 : mgr.approve(rentalNo, itemNo) 안에서 rental.status='RENT', item.status='RENT' 를 함께 바꾼다
   // 반납 : mgr.doReturn(rentalNo, itemStatus) */
%>
<%@ include file="/inc/top.jsp" %>

<style>
main{width:1200px;margin:0 auto;padding:30px 0 80px}
.tb{background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);overflow:hidden;box-shadow:0 5px 18px rgba(35,66,61,.035)}
table.list .nm3{font-weight:700}
table.list .sm{font-size:12px;color:#9ba7a4;display:block;margin-top:3px}
table.list .act2{display:flex;gap:6px;white-space:nowrap}
.sel{height:34px;border:1px solid #dce9e5;border-radius:8px;padding:0 9px;font-size:13px;
  background:#fff;color:var(--text);outline:0}
.late{color:var(--danger);font-weight:700}
.head2{display:flex;align-items:center;margin-bottom:16px}
.head2 .tabs{flex:1}
.head2 .srch{display:flex;gap:8px}
.head2 .srch input{height:40px;width:200px;border:1px solid #dce9e5;border-radius:var(--r-sm);
  padding:0 13px;font-size:14px;outline:0}
</style>

<section class="page-head">
  <div class="page-head-inner">
    <div class="crumb">복지용구 &nbsp;›&nbsp; <b>신청·반납 처리</b></div>
    <h1>신청과 반납 처리</h1>
    <p>승인하실 때 빌려드릴 실물 1대를 고르십니다. 고르신 물품은 바로 대여 중으로 바뀝니다.</p>
  </div>
</section>

<main>
  <div class="head2">
    <div class="tabs">
      <a class="<%= "WAIT".equals(st)?"on":"" %>"    href="?st=WAIT">승인 대기 <b>4</b></a>
      <a class="<%= "RENT".equals(st)?"on":"" %>"    href="?st=RENT">대여 중 <b>11</b></a>
      <a class="<%= "RETURN".equals(st)?"on":"" %>"  href="?st=RETURN">반납 예정 <b>3</b></a>
      <a class="<%= "OVERDUE".equals(st)?"on":"" %>" href="?st=OVERDUE">연체 <b>1</b></a>
      <a class="<%= "DONE".equals(st)?"on":"" %>"    href="?st=DONE">완료</a>
    </div>
    <form class="srch" method="get">
      <input type="hidden" name="st" value="<%=st%>">
      <input type="text" name="keyword" placeholder="신청자 이름 또는 물품">
      <button type="submit" class="btn btn-ghost">찾기</button>
    </form>
  </div>

  <div class="tb">
    <table class="list">
      <thead>
        <tr>
          <th style="width:52px">번호</th>
          <th>물품</th>
          <th>신청자</th>
          <th style="width:150px">기간</th>
          <th style="width:88px">수령</th>
          <th style="width:100px">상태</th>
          <th style="width:230px">처리</th>
        </tr>
      </thead>
      <tbody>
      <%-- TODO : for (RentalBean r : list) { ... } · st 값에 따라 처리 칸의 내용이 달라진다 --%>

      <!-- 승인 대기 : 실물을 고르고 승인 -->
      <tr>
        <td>108</td>
        <td><span class="nm3">수동 휠체어</span><span class="sm">이동 보조</span></td>
        <td>이철수<span class="sm">010-1234-5678</span></td>
        <td>2026-10-01 ~ 11-01<span class="sm">1개월</span></td>
        <td>방문</td>
        <td><span class="badge b-yellow">승인 대기</span></td>
        <td>
          <form class="act2" method="post" action="<%=request.getContextPath()%>/share/rentalProc.jsp">
            <input type="hidden" name="rental_no" value="108">
            <input type="hidden" name="act" value="approve">
            <select class="sel" name="item_no">
              <option value="">실물 고르기</option>
              <option value="31">WC-001 (양호)</option>
              <option value="33">WC-003 (양호)</option>
              <option value="35">WC-005 (사용감 있음)</option>
            </select>
            <button type="submit" class="btn btn-primary btn-sm">승인</button>
            <a class="btn btn-ghost btn-sm" href="rentalProc.jsp?rental_no=108&act=reject">거절</a>
          </form>
        </td>
      </tr>
      <tr>
        <td>107</td>
        <td><span class="nm3">전동 침대</span><span class="sm">설치 필요 · 문의 있음</span></td>
        <td>박영희<span class="sm">010-2345-6789</span></td>
        <td>2026-10-01 ~ 2027-01-01<span class="sm">3개월</span></td>
        <td>배송</td>
        <td><span class="badge b-yellow">승인 대기</span></td>
        <td>
          <div class="act2">
            <select class="sel"><option value="">실물 고르기</option><option>BED-002 (양호)</option></select>
            <button class="btn btn-primary btn-sm">승인</button>
            <a class="btn btn-ghost btn-sm" href="#">거절</a>
          </div>
        </td>
      </tr>

      <!-- 대여 중 : 반납 처리 -->
      <tr>
        <td>102</td>
        <td><span class="nm3">보행 보조기</span><span class="sm">WK-004</span></td>
        <td>최민수<span class="sm">010-3456-7890</span></td>
        <td>2026-09-20 ~ 10-20<span class="sm">1개월</span></td>
        <td>방문</td>
        <td><span class="badge b-mint">대여 중</span></td>
        <td>
          <div class="act2">
            <select class="sel"><option value="ABLE">바로 대여 가능</option><option value="CHECK">점검 필요</option><option value="FIX">수리 필요</option></select>
            <button class="btn btn-primary btn-sm">반납 처리</button>
          </div>
        </td>
      </tr>

      <!-- 연체 -->
      <tr>
        <td>96</td>
        <td><span class="nm3">전동 침대</span><span class="sm">BED-001</span></td>
        <td>김정호<span class="sm">010-4567-8901</span></td>
        <td>2026-08-20 ~ <span class="late">09-20</span><span class="sm late">3일 지남</span></td>
        <td>배송</td>
        <td><span class="badge b-danger">연체</span></td>
        <td>
          <div class="act2">
            <a class="btn btn-ghost btn-sm" href="<%=request.getContextPath()%>/share/alertProc.jsp?rental_no=96">독촉 알림</a>
            <select class="sel"><option value="ABLE">바로 대여 가능</option><option value="CHECK">점검 필요</option></select>
            <button class="btn btn-primary btn-sm">반납 처리</button>
          </div>
        </td>
      </tr>
      </tbody>
    </table>
  </div>

  <div class="pager"><a class="on" href="#">1</a><a href="#">2</a><a href="#">다음</a></div>

  <p style="font-size:13px;color:var(--sub);margin-top:18px;line-height:1.8">
    반납일 3일 전과 당일, 그리고 연체된 날에 이용자에게 자동으로 알림이 갑니다(return_alert).
    자동 알림은 하루에 한 번, 같은 건에 대해 중복해서 보내지 않습니다.
  </p>
</main>

<%@ include file="/inc/bottom.jsp" %>
