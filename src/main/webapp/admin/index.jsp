<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.common.*" %>
<%
/* 화면 24 · 관리자   담당 : 쉐어 ①
   기능 : ADM-01 ~ ADM-08, TRS-01 ~ TRS-04 / 테이블 : member, agency, report, tag, board
   ── 관리자만 들어올 수 있다. 세션 검사를 화면 맨 위에서 한다.
   ── 관리자가 하는 일 : 기관 승인 · 신고 처리 · 상황 태그 관리 · 회원 관리 */
request.setAttribute("menu",  "admin");
request.setAttribute("title", "관리자");
if (!"ADMIN".equals(session.getAttribute("typeKey"))) {
	response.sendRedirect(request.getContextPath() + "/index.jsp");
	return;
}
String tab = request.getParameter("tab");
if (tab == null) tab = "agency";
/* TODO (쉐어 ①)
   AdminMgr mgr = new AdminMgr();
   Vector<AgencyBean> waitAgency = mgr.listAgency("PENDING");
   Vector<ReportBean> reports    = mgr.listReport("WAIT");
   Vector<TagBean>    tags       = mgr.listTag(null);
   Vector<MemberBean> members    = mgr.listMember(keyword, page); */
%>
<%@ include file="/inc/top.jsp" %>

<style>
main{width:1200px;margin:0 auto;padding:30px 0 80px}
.kpi{display:grid;grid-template-columns:repeat(5,1fr);gap:13px;margin-bottom:24px}
.k{background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);padding:19px 20px}
.k .lb{font-size:12px;color:var(--sub);margin-bottom:8px}
.k .nm{font-size:28px;font-weight:800;letter-spacing:-.05em;line-height:1;color:#263b37}
.k .nm small{font-size:13px;font-weight:400;color:#9ba7a4;margin-left:3px}
.k.todo{border-color:#bfe4dc;background:var(--mint-soft)}
.k.todo .nm{color:var(--mint-dark)}
.k.alert{border-color:#f0cdbd;background:#fdf7f4}
.k.alert .nm{color:#b5613a}
.tb{background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);overflow:hidden}
table.list .nm3{font-weight:700}
table.list .sm{font-size:12px;color:#9ba7a4;display:block;margin-top:3px}
table.list .act2{display:flex;gap:6px;white-space:nowrap}
.tagbox{background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);padding:24px 26px}
.tagbox h2{margin:0 0 4px;font-size:16px}
.tagbox .sh{margin:0 0 18px;font-size:13px;color:var(--sub)}
.tagrow{display:flex;gap:10px;align-items:center;padding:12px 0;border-bottom:1px solid #f4f7f6}
.tagrow:last-of-type{border-bottom:0}
.tagrow .tn{flex:1;font-size:14px;font-weight:600}
.tagrow .tc{font-size:13px;color:var(--sub);width:150px}
.addtag{display:flex;gap:9px;margin-top:18px;padding-top:18px;border-top:1px solid var(--line)}
.addtag input{flex:1}
.addtag select{width:140px}
.addtag .btn{flex:none;height:46px}
</style>

<section class="page-head">
  <div class="page-head-inner">
    <h1>관리자</h1>
    <p>기관 승인, 신고 처리, 상황 태그를 관리합니다.</p>
  </div>
</section>

<main>
  <div class="kpi">
    <div class="k todo"><div class="lb">승인 기다리는 기관</div><div class="nm">3<small>곳</small></div></div>
    <div class="k alert"><div class="lb">처리 안 한 신고</div><div class="nm">5<small>건</small></div></div>
    <div class="k"><div class="lb">전체 회원</div><div class="nm">1,248<small>명</small></div></div>
    <div class="k"><div class="lb">진행 중 매칭</div><div class="nm">86<small>건</small></div></div>
    <div class="k"><div class="lb">대여 중 물품</div><div class="nm">134<small>대</small></div></div>
  </div>

  <div class="tabs" style="margin-bottom:16px">
    <a class="<%= "agency".equals(tab)?"on":"" %>" href="?tab=agency">기관 승인 <b>3</b></a>
    <a class="<%= "report".equals(tab)?"on":"" %>" href="?tab=report">신고 처리 <b>5</b></a>
    <a class="<%= "tag".equals(tab)?"on":"" %>"    href="?tab=tag">상황 태그</a>
    <a class="<%= "member".equals(tab)?"on":"" %>" href="?tab=member">회원 관리</a>
  </div>

  <% if ("report".equals(tab)) { %>
  <div class="tb">
    <table class="list">
      <thead><tr>
        <th style="width:56px">번호</th><th style="width:96px">종류</th><th>내용</th>
        <th style="width:110px">신고한 사람</th><th style="width:100px">날짜</th><th style="width:200px">처리</th>
      </tr></thead>
      <tbody>
      <%-- TODO : for (ReportBean r : reports) { ... } --%>
      <tr>
        <td>41</td><td><span class="badge b-gray">게시글</span></td>
        <td><span class="nm3">광고성 글입니다</span>
          <span class="sm">"○○보험 상담 받으세요" · 게시글 #231</span></td>
        <td>한○○</td><td>09-23</td>
        <td><div class="act2">
          <a class="btn btn-ghost btn-sm" href="<%=request.getContextPath()%>/community/read.jsp?board_no=231">글 보기</a>
          <a class="btn btn-primary btn-sm" href="<%=request.getContextPath()%>/admin/reportProc.jsp?report_no=41&act=hide">숨기기</a>
          <a class="btn btn-ghost btn-sm" href="<%=request.getContextPath()%>/admin/reportProc.jsp?report_no=41&act=pass">문제없음</a>
        </div></td>
      </tr>
      <tr>
        <td>40</td><td><span class="badge b-gray">매칭</span></td>
        <td><span class="nm3">약속한 시간에 오지 않았습니다</span>
          <span class="sm">매칭 #52 · 3회 반복</span></td>
        <td>이○○</td><td>09-22</td>
        <td><div class="act2">
          <a class="btn btn-ghost btn-sm" href="#">내용 보기</a>
          <a class="btn btn-primary btn-sm" href="#">경고</a>
          <a class="btn btn-ghost btn-sm" href="#">문제없음</a>
        </div></td>
      </tr>
      <tr>
        <td>39</td><td><span class="badge b-gray">기관</span></td>
        <td><span class="nm3">보증금을 돌려주지 않습니다</span>
          <span class="sm">○○복지용구 · 대여 #91</span></td>
        <td>박○○</td><td>09-21</td>
        <td><div class="act2">
          <a class="btn btn-ghost btn-sm" href="#">내용 보기</a>
          <a class="btn btn-primary btn-sm" href="#">기관 정지</a>
          <a class="btn btn-ghost btn-sm" href="#">문제없음</a>
        </div></td>
      </tr>
      </tbody>
    </table>
  </div>

  <% } else if ("tag".equals(tab)) { %>
  <div class="tagbox">
    <h2>상황 태그</h2>
    <p class="sh">여기 등록한 태그만 요청서, 돌보미 경험, 게시글에서 쓸 수 있습니다.
       회원이 새 태그를 만들 수는 없습니다.</p>
    <%-- TODO : for (TagBean t : tags) { ... } --%>
    <div class="tagrow">
      <span class="tn">치매 초기</span>
      <span class="tc">요청 14 · 글 38</span>
      <a class="btn btn-ghost btn-sm" href="#">이름 바꾸기</a>
      <a class="btn btn-ghost btn-sm" href="#" style="color:var(--danger)">숨기기</a>
    </div>
    <div class="tagrow">
      <span class="tn">거동 불편</span>
      <span class="tc">요청 22 · 글 54</span>
      <a class="btn btn-ghost btn-sm" href="#">이름 바꾸기</a>
      <a class="btn btn-ghost btn-sm" href="#" style="color:var(--danger)">숨기기</a>
    </div>
    <div class="tagrow">
      <span class="tn">퇴원 후 회복기</span>
      <span class="tc">요청 9 · 글 27</span>
      <a class="btn btn-ghost btn-sm" href="#">이름 바꾸기</a>
      <a class="btn btn-ghost btn-sm" href="#" style="color:var(--danger)">숨기기</a>
    </div>
    <div class="tagrow">
      <span class="tn">재활 중</span>
      <span class="tc">요청 7 · 글 19</span>
      <a class="btn btn-ghost btn-sm" href="#">이름 바꾸기</a>
      <a class="btn btn-ghost btn-sm" href="#" style="color:var(--danger)">숨기기</a>
    </div>
    <div class="tagrow">
      <span class="tn">와상 상태</span>
      <span class="tc">요청 4 · 글 15</span>
      <a class="btn btn-ghost btn-sm" href="#">이름 바꾸기</a>
      <a class="btn btn-ghost btn-sm" href="#" style="color:var(--danger)">숨기기</a>
    </div>
    <div class="tagrow">
      <span class="tn">혼자 계심</span>
      <span class="tc">요청 18 · 글 41</span>
      <a class="btn btn-ghost btn-sm" href="#">이름 바꾸기</a>
      <a class="btn btn-ghost btn-sm" href="#" style="color:var(--danger)">숨기기</a>
    </div>

    <form class="addtag" method="post" action="<%=request.getContextPath()%>/admin/tagProc.jsp">
      <input type="hidden" name="act" value="insert">
      <select name="tag_type">
        <option value="SITUATION">상황</option>
        <option value="TASK">업무</option>
      </select>
      <input type="text" name="tag_name" placeholder="새 태그 이름">
      <button type="submit" class="btn btn-primary">태그 추가</button>
    </form>
  </div>

  <% } else if ("member".equals(tab)) { %>
  <div class="tb">
    <table class="list">
      <thead><tr>
        <th style="width:110px">아이디</th><th style="width:100px">이름</th><th style="width:90px">유형</th>
        <th>지역</th><th style="width:100px">가입일</th><th style="width:90px">상태</th><th style="width:180px">처리</th>
      </tr></thead>
      <tbody>
      <tr>
        <td class="nm3">aaa</td><td>이철수</td><td>보호자</td><td>해운대구</td><td>2026-09-15</td>
        <td><span class="badge b-mint">정상</span></td>
        <td><div class="act2">
          <a class="btn btn-ghost btn-sm" href="#">상세</a>
          <a class="btn btn-ghost btn-sm" href="#" style="color:var(--danger)">정지</a>
        </div></td>
      </tr>
      <tr>
        <td class="nm3">bbb</td><td>김영순</td><td>돌보미</td><td>해운대구</td><td>2026-08-02</td>
        <td><span class="badge b-mint">정상</span></td>
        <td><div class="act2">
          <a class="btn btn-ghost btn-sm" href="#">상세</a>
          <a class="btn btn-ghost btn-sm" href="#" style="color:var(--danger)">정지</a>
        </div></td>
      </tr>
      <tr>
        <td class="nm3">ddd</td><td>정민호</td><td>돌보미</td><td>남구</td><td>2026-07-19</td>
        <td><span class="badge b-danger">정지</span></td>
        <td><div class="act2">
          <a class="btn btn-ghost btn-sm" href="#">상세</a>
          <a class="btn btn-primary btn-sm" href="#">해제</a>
        </div></td>
      </tr>
      </tbody>
    </table>
  </div>
  <div class="pager"><a class="on" href="#">1</a><a href="#">2</a><a href="#">3</a><a href="#">다음</a></div>

  <% } else { %>
  <%-- 기본 : 기관 승인 --%>
  <div class="tb">
    <table class="list">
      <thead><tr>
        <th style="width:56px">번호</th><th>기관명</th><th style="width:130px">사업자번호</th>
        <th style="width:110px">대표자</th><th>주소</th><th style="width:100px">신청일</th>
        <th style="width:230px">처리</th>
      </tr></thead>
      <tbody>
      <%-- TODO : for (AgencyBean a : waitAgency) { ... } --%>
      <tr>
        <td>12</td>
        <td><span class="nm3">수영복지용구센터</span><span class="sm">051-000-1111</span></td>
        <td>123-45-67890</td><td>김대표</td>
        <td>수영구 광안해변로 100<span class="sm">월~금 09:00 ~ 18:00</span></td>
        <td>09-22</td>
        <td><div class="act2">
          <a class="btn btn-ghost btn-sm" href="<%=request.getContextPath()%>/admin/agencyView.jsp?agency_no=12">서류 보기</a>
          <a class="btn btn-primary btn-sm" href="<%=request.getContextPath()%>/admin/agencyProc.jsp?agency_no=12&act=approve">승인</a>
          <a class="btn btn-ghost btn-sm" href="<%=request.getContextPath()%>/admin/agencyProc.jsp?agency_no=12&act=reject">반려</a>
        </div></td>
      </tr>
      <tr>
        <td>11</td>
        <td><span class="nm3">동래돌봄용품</span><span class="sm">051-000-2222</span></td>
        <td>234-56-78901</td><td>박대표</td>
        <td>동래구 충렬대로 250<span class="sm">월~토 10:00 ~ 19:00</span></td>
        <td>09-21</td>
        <td><div class="act2">
          <a class="btn btn-ghost btn-sm" href="#">서류 보기</a>
          <a class="btn btn-primary btn-sm" href="#">승인</a>
          <a class="btn btn-ghost btn-sm" href="#">반려</a>
        </div></td>
      </tr>
      <tr>
        <td>10</td>
        <td><span class="nm3">사상실버케어</span><span class="sm">051-000-3333</span></td>
        <td>345-67-89012</td><td>최대표</td>
        <td>사상구 사상로 77<span class="sm">월~금 09:00 ~ 17:00</span></td>
        <td>09-20</td>
        <td><div class="act2">
          <a class="btn btn-ghost btn-sm" href="#">서류 보기</a>
          <a class="btn btn-primary btn-sm" href="#">승인</a>
          <a class="btn btn-ghost btn-sm" href="#">반려</a>
        </div></td>
      </tr>
      </tbody>
    </table>
  </div>
  <p style="font-size:13px;color:var(--sub);margin-top:16px;line-height:1.8">
    승인하시면 기관에 알림이 가고, 바로 물품을 올릴 수 있게 됩니다.
    반려하실 때는 이유를 적어 주셔야 기관이 다시 신청할 수 있습니다.
  </p>
  <% } %>
</main>

<%@ include file="/inc/bottom.jsp" %>
