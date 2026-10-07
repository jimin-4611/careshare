<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.common.*" %>
<%@ page import="careshare.care.*" %>
<%@ page import="careshare.community.*" %>
<%@ page import="careshare.share.*" %>
<%!
  static String siteTextHtml(String value) {
    if (value == null) return "";
    return value.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")
        .replace("\"", "&quot;").replace("'", "&#39;");
  }
  /* 실제 파일과 관리자 세션 렌더링을 확인한 화면만 iframe으로 연다. */
  static String siteTextPreviewPath(String pageKey) {
    if ("index".equals(pageKey)) return "/index.jsp";
    if ("search".equals(pageKey)) return "/totalSearch.jsp";
    if ("care/home".equals(pageKey)) return "/care/home.jsp";
    if ("care/caregiverlist".equals(pageKey)) return "/care/caregiverList.jsp";
    if ("care/requestlist".equals(pageKey)) return "/care/requestList.jsp";
    if ("community/home".equals(pageKey)) return "/community/home.jsp";
    if ("community/list".equals(pageKey)) return "/community/list.jsp";
    if ("share/search".equals(pageKey)) return "/share/search.jsp";
    return null;
  }
%>
<%
/* 화면 24 · 관리자   담당 : 쉐어 ①
   기능 : ADM-01 ~ ADM-08, TRS-01 ~ TRS-04 / 테이블 : member, agency, report, tag, board
   ── 관리자만 들어올 수 있다. 세션 검사를 화면 맨 위에서 한다.
   ── 관리자가 하는 일 : 기관/돌보미 승인 · 신고 처리 · 태그/회원 관리 · 상태 일괄 갱신 */
   
   /* . */
request.setAttribute("menu",  "admin");
request.setAttribute("title", "관리자");
if (!"ADMIN".equals(session.getAttribute("typeKey"))) {
	response.sendRedirect(request.getContextPath() + "/index.jsp");
	return;
}
String tab = request.getParameter("tab");
if (tab == null) tab = "agency";
String reportTab = request.getParameter("reportTab");
if (!"done".equals(reportTab) && !"hidden".equals(reportTab)) reportTab = "wait";

Integer adm03NewCount = null;
Integer adm03UpdateCount = null;
Integer adm03SkipCount = null;
Integer adm03MissingCount = null;
Vector<String> adm03SkipRows = null;
String adm03FileError = null;
boolean adm03HasResult = false;
if ("agencyData".equals(tab)) {
  adm03NewCount = (Integer)session.getAttribute("adm03_newCount");
  adm03UpdateCount = (Integer)session.getAttribute("adm03_updateCount");
  adm03SkipCount = (Integer)session.getAttribute("adm03_skipCount");
  adm03MissingCount = (Integer)session.getAttribute("adm03_missingCount");
  adm03SkipRows = (Vector<String>)session.getAttribute("adm03_skipRows");
  adm03FileError = (String)session.getAttribute("adm03_fileError");
  adm03HasResult = adm03FileError != null || adm03NewCount != null || adm03UpdateCount != null
      || adm03SkipCount != null || adm03MissingCount != null || adm03SkipRows != null;

  session.removeAttribute("adm03_newCount");
  session.removeAttribute("adm03_updateCount");
  session.removeAttribute("adm03_skipCount");
  session.removeAttribute("adm03_missingCount");
  session.removeAttribute("adm03_skipRows");
  session.removeAttribute("adm03_fileError");
}

Integer adm08OverdueCount = null;
Integer adm08RequestCount = null;
Integer adm08JobCount = null;
Integer adm08AlarmCount = null;
String adm08Error = null;
boolean adm08HasResult = false;
if ("status".equals(tab)) {
  adm08OverdueCount = (Integer)session.getAttribute("adm08_overdueCount");
  adm08RequestCount = (Integer)session.getAttribute("adm08_requestCount");
  adm08JobCount = (Integer)session.getAttribute("adm08_jobCount");
  adm08AlarmCount = (Integer)session.getAttribute("adm08_alarmCount");
  adm08Error = (String)session.getAttribute("adm08_error");
  adm08HasResult = adm08Error != null || adm08OverdueCount != null
      || adm08RequestCount != null || adm08JobCount != null || adm08AlarmCount != null;

  session.removeAttribute("adm08_overdueCount");
  session.removeAttribute("adm08_requestCount");
  session.removeAttribute("adm08_jobCount");
  session.removeAttribute("adm08_alarmCount");
  session.removeAttribute("adm08_error");
}

/* TODO (쉐어 ①)
   AdminMgr mgr = new AdminMgr();
   Vector<AgencyBean> waitAgency = mgr.listAgency("PENDING");
   Vector<ReportBean> reports    = mgr.listReport("WAIT");
   Vector<TagBean>    tags       = mgr.listTag(null);
   Vector<MemberBean> members    = mgr.listMember(keyword, page); */
%>

<%
// 관리자 페이지 기능에 필요한 Mgr 생성 (10월2일21시수정)
AdminMgr mgr = new AdminMgr();
int maxSuspendReasonLength = 200 - "이용이 정지되었습니다. 사유: ".length();

// 기관 승인 탭 페이징 (기관 탭에서만 사용)
int nowPage = 1;
String nowPageParam = request.getParameter("nowPage");
if (nowPageParam != null) {
  try { nowPage = Integer.parseInt(nowPageParam); } catch (NumberFormatException e2) { nowPage = 1; }
}
if (nowPage < 1) nowPage = 1;
int pageSize = 20;
int totalCount = mgr.countAgency("PENDING");
int totalPage = (int)Math.ceil((double)totalCount / pageSize);
if (totalPage == 0) nowPage = 1;
if (totalPage > 0 && nowPage > totalPage) nowPage = totalPage;
int start = (nowPage - 1) * pageSize;

// 돌보미 승인 탭 페이징
int caregiverNowPage = 1;
String caregiverNowPageParam = request.getParameter("nowPage");
if (caregiverNowPageParam != null) {
  try { caregiverNowPage = Integer.parseInt(caregiverNowPageParam); } catch (NumberFormatException e3) { caregiverNowPage = 1; }
}
if (caregiverNowPage < 1) caregiverNowPage = 1;
int caregiverPageSize = 20;
int caregiverTotalCount = mgr.countCaregiver("PENDING");
int caregiverTotalPage = (int)Math.ceil((double)caregiverTotalCount / caregiverPageSize);
if (caregiverTotalPage == 0) caregiverNowPage = 1;
if (caregiverTotalPage > 0 && caregiverNowPage > caregiverTotalPage) caregiverNowPage = caregiverTotalPage;
int caregiverStart = (caregiverNowPage - 1) * caregiverPageSize;

// 상황 태그 탭 페이징
int tagNowPage = 1;
String tagNowPageParam = request.getParameter("nowPage");
if (tagNowPageParam != null) {
  try { tagNowPage = Integer.parseInt(tagNowPageParam); } catch (NumberFormatException e4) { tagNowPage = 1; }
}
if (tagNowPage < 1) tagNowPage = 1;
int tagPageSize = 20;
TagMgr tagMgr = new TagMgr();
int tagTotalCount = tagMgr.countAllTag();
int tagTotalPage = (int)Math.ceil((double)tagTotalCount / tagPageSize);
if (tagTotalPage == 0) tagNowPage = 1;
if (tagTotalPage > 0 && tagNowPage > tagTotalPage) tagNowPage = tagTotalPage;
int tagStart = (tagNowPage - 1) * tagPageSize;

// 회원 관리 탭 페이징
int memberNowPage = 1;
String memberNowPageParam = request.getParameter("nowPage");
if (memberNowPageParam != null) {
  try { memberNowPage = Integer.parseInt(memberNowPageParam); } catch (NumberFormatException e5) { memberNowPage = 1; }
}
if (memberNowPage < 1) memberNowPage = 1;
int memberPageSize = 20;
int memberTotalCount = mgr.countMember();
int memberTotalPage = (int)Math.ceil((double)memberTotalCount / memberPageSize);
if (memberTotalPage == 0) memberNowPage = 1;
if (memberTotalPage > 0 && memberNowPage > memberTotalPage) memberNowPage = memberTotalPage;
int memberStart = (memberNowPage - 1) * memberPageSize;

// 신고 처리 하위 탭 페이징 (처리 완료 / 숨김 게시글)
int reportPageSize = 20;
int reportDoneNowPage = 1;
int reportDoneTotalCount = 0;
int reportDoneTotalPage = 0;
int reportDoneStart = 0;
Vector<ReportBean> processedReport = new Vector<ReportBean>();
int hiddenBoardNowPage = 1;
int hiddenBoardTotalCount = 0;
int hiddenBoardTotalPage = 0;
int hiddenBoardStart = 0;
Vector<BoardBean> hiddenBoardList = new Vector<BoardBean>();

if ("report".equals(tab) && "done".equals(reportTab)) {
  String reportDonePageParam = request.getParameter("reportDonePage");
  if (reportDonePageParam != null) {
    try { reportDoneNowPage = Integer.parseInt(reportDonePageParam); } catch (NumberFormatException e6) { reportDoneNowPage = 1; }
  }
  if (reportDoneNowPage < 1) reportDoneNowPage = 1;
  reportDoneTotalCount = mgr.countProcessedReport();
  reportDoneTotalPage = (int)Math.ceil((double)reportDoneTotalCount / reportPageSize);
  if (reportDoneTotalPage == 0) reportDoneNowPage = 1;
  if (reportDoneTotalPage > 0 && reportDoneNowPage > reportDoneTotalPage) reportDoneNowPage = reportDoneTotalPage;
  reportDoneStart = (reportDoneNowPage - 1) * reportPageSize;
  processedReport = mgr.listProcessedReport(reportDoneStart, reportPageSize);
}

if ("report".equals(tab) && "hidden".equals(reportTab)) {
  String hiddenBoardPageParam = request.getParameter("hiddenBoardPage");
  if (hiddenBoardPageParam != null) {
    try { hiddenBoardNowPage = Integer.parseInt(hiddenBoardPageParam); } catch (NumberFormatException e7) { hiddenBoardNowPage = 1; }
  }
  if (hiddenBoardNowPage < 1) hiddenBoardNowPage = 1;
  hiddenBoardTotalCount = mgr.countHiddenBoard();
  hiddenBoardTotalPage = (int)Math.ceil((double)hiddenBoardTotalCount / reportPageSize);
  if (hiddenBoardTotalPage == 0) hiddenBoardNowPage = 1;
  if (hiddenBoardTotalPage > 0 && hiddenBoardNowPage > hiddenBoardTotalPage) hiddenBoardNowPage = hiddenBoardTotalPage;
  hiddenBoardStart = (hiddenBoardNowPage - 1) * reportPageSize;
  hiddenBoardList = mgr.listHiddenBoard(hiddenBoardStart, reportPageSize);
}

// 승인 대기 기관 목록 조회 (10월2일21시수정)
Vector<AgencyBean> waitAgency = mgr.listAgency("PENDING", start, pageSize);
AgencyMgr agencyFileMgr = new AgencyMgr();
// 승인 대기 돌보미 목록 조회 (10월2일21시수정)
Vector<CaregiverBean> waitCaregiver = mgr.listCaregiver("PENDING", caregiverStart, caregiverPageSize);
// 회원 관리 목록 조회 (10월2일21시수정)
Vector<MemberBean> members = mgr.listMember(memberStart, memberPageSize);
Map<String, Integer> memberWarnCount = new HashMap<String, Integer>();
if ("member".equals(tab)) {
  memberWarnCount = mgr.listMemberWarnCount();
}
// 처리 대기 신고 목록 조회 (10월2일21시수정)
Vector<ReportBean> waitReport = mgr.listReport();
// 태그 관리 목록 조회 (10월2일21시수정)
Vector<TagBean> tags = tagMgr.listAllTag(tagStart, tagPageSize);
CaregiverMgr caregiverMgr = new CaregiverMgr();
// 관리자 상단 KPI 현황 집계 (10월2일21시수정)
int activeMatch = mgr.countActiveMatch();
int activeRental = mgr.countActiveRental();
Vector<String> pageKeys = new Vector<String>();
Vector<SiteTextBean> pageTexts = new Vector<SiteTextBean>();
String selectedPageKey = request.getParameter("page");
String previewPath = null;
boolean invalidPageKey = false;
if ("siteText".equals(tab)) {
  SiteTextMgr siteTextMgr = new SiteTextMgr();
  pageKeys = siteTextMgr.listPageKeys();
  if (selectedPageKey != null && pageKeys.contains(selectedPageKey)) {
    pageTexts = siteTextMgr.listPageTexts(selectedPageKey);
    previewPath = siteTextPreviewPath(selectedPageKey);
  } else {
    invalidPageKey = selectedPageKey != null;
    selectedPageKey = null;
  }
}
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
  <%-- 관리자 상단 KPI 카드 출력 (10월2일21시수정) --%>
  <div class="kpi">
    <div class="k todo"><div class="lb">승인 기다리는 기관</div><div class="nm"><%=totalCount%><small>곳</small></div></div>
    <div class="k alert"><div class="lb">처리 안 한 신고</div><div class="nm"><%=waitReport.size()%><small>건</small></div></div>
    <div class="k"><div class="lb">전체 회원</div><div class="nm"><%=members.size()%><small>명</small></div></div>
    <div class="k"><div class="lb">진행 중 매칭</div><div class="nm"><%=activeMatch%><small>건</small></div></div>
    <div class="k"><div class="lb">대여 중 물품</div><div class="nm"><%=activeRental%><small>대</small></div></div>
  </div>

  <%-- 관리자 탭 메뉴 출력 (10월2일21시수정) --%>
  <div class="tabs" style="margin-bottom:16px">
    <a class="<%= "agency".equals(tab)?"on":"" %>" href="?tab=agency">기관 승인 <b><%=totalCount%></b></a>
    <a class="<%= "agencyData".equals(tab)?"on":"" %>" href="?tab=agencyData">기관 데이터</a>
    <a class="<%= "caregiver".equals(tab)?"on":"" %>" href="?tab=caregiver">돌보미 승인 <b><%=caregiverTotalCount%></b></a>
    <a class="<%= "report".equals(tab)?"on":"" %>" href="?tab=report">신고 처리 <b><%=waitReport.size()%></b></a>
    <a class="<%= "tag".equals(tab)?"on":"" %>"    href="?tab=tag">상황 태그</a>
    <a class="<%= "member".equals(tab)?"on":"" %>" href="?tab=member">회원 관리</a>
    <a class="<%= "status".equals(tab)?"on":"" %>" href="?tab=status">상태 갱신</a>
    <a class="<%= "siteText".equals(tab)?"on":"" %>" href="?tab=siteText">문구 수정</a>
  </div>

  <%-- ADM-03 기관 데이터 영역 --%>
  <% if ("agencyData".equals(tab)) { %>
  <div class="form-sec">
    <h2>기관 데이터 업로드</h2>
    <p class="sh">UTF-8 CSV 파일만 올릴 수 있습니다. 첫 줄은 제목 줄이며, 케어쉐어 기관 데이터 양식을 사용해 주세요.</p>
    <div class="notice-mini">
      기존 가입 기관의 정보는 함부로 덮어쓰지 않으며, CSV에 없는 기존 기관도 삭제하지 않습니다.
    </div>

    <div class="field">
      <label>CSV 열 순서</label>
      <table class="list">
        <thead><tr>
          <th>기관명</th><th>기관유형</th><th>공단기관코드</th><th>사업자등록번호</th><th>우편번호</th>
          <th>주소</th><th>상세주소</th><th>구</th><th>연락처</th>
        </tr></thead>
        <tbody><tr>
          <td colspan="9">기관유형: PUBLIC / BRANCH / RENTAL</td>
        </tr></tbody>
      </table>
    </div>

    <form method="post" enctype="multipart/form-data" action="<%=request.getContextPath()%>/admin/agencyDataProc.jsp">
      <div class="file-box">
        <input type="file" name="agencyCsv" accept=".csv" required>
        <p>서버에서 파일 형식과 CSV 내용을 다시 확인합니다.</p>
      </div>
      <div class="submit-bar">
        <button type="submit" class="btn btn-primary">기관 데이터 업로드</button>
      </div>
    </form>
  </div>

  <% if (adm03HasResult && adm03FileError != null) { %>
  <div class="no-box"><%=adm03FileError%></div>
  <% } else if (adm03HasResult) { %>
  <div class="sum">
    <div><span>신규</span><b><%=adm03NewCount == null ? 0 : adm03NewCount.intValue()%>건</b></div>
    <div><span>갱신</span><b><%=adm03UpdateCount == null ? 0 : adm03UpdateCount.intValue()%>건</b></div>
    <div><span>건너뜀</span><b><%=adm03SkipCount == null ? 0 : adm03SkipCount.intValue()%>건</b></div>
    <div><span>이번 파일에 없는 기관</span><b><%=adm03MissingCount == null ? 0 : adm03MissingCount.intValue()%>곳</b></div>
  </div>
  <%   if (adm03SkipRows != null && adm03SkipRows.size() > 0) { %>
  <div class="card">
    <div class="card-head"><h2>건너뛴 행</h2></div>
    <table class="list">
      <thead><tr><th>행 번호 및 사유</th></tr></thead>
      <tbody>
      <%     for (int i = 0; i < adm03SkipRows.size(); i++) { %>
        <tr><td><%=adm03SkipRows.get(i)%></td></tr>
      <%     } %>
      </tbody>
    </table>
  </div>
  <%   } %>
  <% } %>

  <%-- 돌보미 승인·반려 영역 (10월2일21시수정) --%>
  <% } else if ("caregiver".equals(tab)) { %>
  <div class="tb">
    <table class="list">
      <thead><tr>
        <th style="width:110px">아이디</th><th style="width:70px">성별</th><th style="width:90px">연령대</th>
        <th style="width:80px">경력</th><th>활동 가능 시간</th><th style="width:110px">자격증</th>
        <th style="width:150px">신청일</th><th style="width:300px">관리</th>
      </tr></thead>
      <tbody>
      <% if (waitCaregiver.size() == 0) { %>
      <tr>
        <td colspan="8" class="empty">승인 대기 중인 돌보미가 없습니다.</td>
      </tr>
      <% } else {
           for (int i = 0; i < waitCaregiver.size(); i++) {
             CaregiverBean bean = waitCaregiver.get(i);
             String certName = caregiverMgr.getSavedName(bean.getMemberId(), "CERT");
             String certUrl = null;
             if (certName != null) {
               try { certUrl = java.net.URLEncoder.encode(certName, "UTF-8"); } catch (Exception e2) {}
             }
      %>
      <tr>
        <td class="nm3"><%=bean.getMemberId()%></td>
        <td><%= "M".equals(bean.getGender()) ? "남" : "F".equals(bean.getGender()) ? "여" : "-" %></td>
        <td><%=bean.getAgeRange()%></td>
        <td><%=bean.getCareerYear()%>년</td>
        <td><%=bean.getStartTime()%> ~ <%=bean.getEndTime()%></td>
        <td>
        <% if (certUrl == null) { %>
          <span class="badge b-gray">자격증 없음</span>
        <% } else { %>
          <a class="btn btn-ghost btn-sm" target="_blank" rel="noopener"
             href="<%=request.getContextPath()%>/file?kind=CERT&name=<%=certUrl%>">자격증 보기</a>
        <% } %>
        </td>
        <td><%=bean.getRegDate()%></td>
        <td>
          <form method="post" action="<%=request.getContextPath()%>/admin/caregiverProc.jsp" class="act2">
            <input type="hidden" name="member_id" value="<%=bean.getMemberId()%>">
            <span class="btn btn-sm"><span class="badge b-yellow">승인 대기</span></span>
            <button type="submit" name="act" value="approve" class="btn btn-primary btn-sm">승인</button>
            <button type="button" class="btn btn-ghost btn-sm" data-caregiver-reject-open data-member-id="<%=bean.getMemberId()%>">반려</button>
          </form>
        </td>
      </tr>
      <%   }
         }
      %>
      </tbody>
    </table>
  </div>

  <% if (caregiverTotalPage > 1) { %>
  <div class="pager">
  <%   int caregiverFrom = Math.max(1, caregiverNowPage - 4);
       int caregiverTo = Math.min(caregiverTotalPage, caregiverFrom + 9);
       if (caregiverNowPage > 1) { %>
    <a href="<%=request.getContextPath()%>/admin/index.jsp?tab=caregiver&nowPage=<%=caregiverNowPage - 1%>">이전</a>
  <%   }
       for (int i = caregiverFrom; i <= caregiverTo; i++) { %>
    <a class="<%=i == caregiverNowPage ? "on" : ""%>" href="<%=request.getContextPath()%>/admin/index.jsp?tab=caregiver&nowPage=<%=i%>"><%=i%></a>
  <%   }
       if (caregiverNowPage < caregiverTotalPage) { %>
    <a href="<%=request.getContextPath()%>/admin/index.jsp?tab=caregiver&nowPage=<%=caregiverNowPage + 1%>">다음</a>
  <%   } %>
  </div>
  <% } %>
  <dialog id="caregiverRejectDialog">
    <form method="post" action="<%=request.getContextPath()%>/admin/caregiverProc.jsp">
      <p>반려 사유를 입력하세요.</p>
      <input type="hidden" name="member_id" id="caregiverRejectMemberId">
      <textarea name="reject_reason" id="caregiverRejectReason" maxlength="200" rows="4"></textarea>
      <div>
        <button type="button" class="btn btn-ghost btn-sm" id="caregiverRejectCancel">취소</button>
        <button type="submit" name="act" value="reject" class="btn btn-primary btn-sm" id="caregiverRejectConfirm" disabled>반려 확정</button>
      </div>
    </form>
  </dialog>

  <%-- 신고 처리 영역 (10월2일21시수정) --%>
  <% } else if ("report".equals(tab)) { %>
  <div class="tabs" style="margin-bottom:16px">
    <a class="<%= "wait".equals(reportTab)?"on":"" %>" href="?tab=report&reportTab=wait">미처리 신고</a>
    <a class="<%= "done".equals(reportTab)?"on":"" %>" href="?tab=report&reportTab=done">처리 완료</a>
    <a class="<%= "hidden".equals(reportTab)?"on":"" %>" href="?tab=report&reportTab=hidden">숨김 게시글</a>
  </div>

  <% if ("done".equals(reportTab)) { %>
  <div class="tb">
    <table class="list">
      <thead><tr>
        <th style="width:56px">번호</th><th style="width:96px">종류</th><th>내용</th>
        <th style="width:110px">신고한 사람</th><th style="width:100px">신고일</th>
        <th style="width:100px">처리 결과</th><th style="width:100px">처리일</th>
      </tr></thead>
      <tbody>
      <% if (processedReport.size() == 0) { %>
      <tr><td colspan="7" class="empty">처리 완료된 신고가 없습니다.</td></tr>
      <% } else {
           for (int i = 0; i < processedReport.size(); i++) {
             ReportBean report = processedReport.get(i);
             String kind = report.getTargetKind();
             String kindName = "게시글";
             if ("AGENCY".equals(kind)) kindName = "기관";
             else if ("LINK".equals(kind)) kindName = "매칭 상대";
             String resultName = "HIDE".equals(report.getProcessResult()) ? "숨김"
                               : ("WARN".equals(report.getProcessResult()) ? "경고" : "문제없음");
             String resultClass = "HIDE".equals(report.getProcessResult()) ? "b-danger"
                                : ("WARN".equals(report.getProcessResult()) ? "b-yellow" : "b-gray");
      %>
      <tr>
        <td><%=report.getReportNo()%></td>
        <td><span class="badge b-gray"><%=kindName%></span></td>
        <td>
          <span class="nm3"><%=siteTextHtml(report.getTargetName() == null ? "대상을 찾을 수 없습니다." : report.getTargetName())%></span>
          <span class="sm"><%=siteTextHtml(report.getReason())%> · <%=kindName%> #<%=report.getTargetNo()%></span>
        </td>
        <td><%=siteTextHtml(report.getMemberId())%></td>
        <td><%=siteTextHtml(report.getRegDate())%></td>
        <td><span class="badge <%=resultClass%>"><%=resultName%></span></td>
        <td><%=siteTextHtml(report.getProcessDate())%></td>
      </tr>
      <%   }
         }
      %>
      </tbody>
    </table>
  </div>
  <% if (reportDoneTotalPage > 1) { %>
  <div class="pager">
  <%   int reportDoneFrom = Math.max(1, reportDoneNowPage - 4);
       int reportDoneTo = Math.min(reportDoneTotalPage, reportDoneFrom + 9);
       if (reportDoneNowPage > 1) { %>
    <a href="<%=request.getContextPath()%>/admin/index.jsp?tab=report&reportTab=done&reportDonePage=<%=reportDoneNowPage - 1%>">이전</a>
  <%   }
       for (int i = reportDoneFrom; i <= reportDoneTo; i++) { %>
    <a class="<%=i == reportDoneNowPage ? "on" : ""%>" href="<%=request.getContextPath()%>/admin/index.jsp?tab=report&reportTab=done&reportDonePage=<%=i%>"><%=i%></a>
  <%   }
       if (reportDoneNowPage < reportDoneTotalPage) { %>
    <a href="<%=request.getContextPath()%>/admin/index.jsp?tab=report&reportTab=done&reportDonePage=<%=reportDoneNowPage + 1%>">다음</a>
  <%   } %>
  </div>
  <% } %>

  <% } else if ("hidden".equals(reportTab)) { %>
  <div class="tb">
    <table class="list">
      <thead><tr>
        <th style="width:90px">게시글 번호</th><th>게시글 제목</th><th style="width:130px">작성자</th>
        <th style="width:150px">작성일</th><th style="width:90px">상태</th><th style="width:90px">보기</th>
      </tr></thead>
      <tbody>
      <% if (hiddenBoardList.size() == 0) { %>
      <tr><td colspan="6" class="empty">숨김 게시글이 없습니다.</td></tr>
      <% } else {
           for (int i = 0; i < hiddenBoardList.size(); i++) {
             BoardBean board = hiddenBoardList.get(i);
      %>
      <tr>
        <td><%=board.getBoardNo()%></td>
        <td><span class="nm3"><%=siteTextHtml(board.getTitle())%></span></td>
        <td><%=siteTextHtml(board.getWriterName())%></td>
        <td><%=siteTextHtml(board.getRegDate())%></td>
        <td><span class="badge b-danger">숨김</span></td>
        <td><a class="btn btn-ghost btn-sm"
               href="<%=request.getContextPath()%>/community/read.jsp?board_no=<%=board.getBoardNo()%>&amp;hiddenBoardPage=<%=hiddenBoardNowPage%>">보기</a></td>
      </tr>
      <%   }
         }
      %>
      </tbody>
    </table>
  </div>
  <% if (hiddenBoardTotalPage > 1) { %>
  <div class="pager">
  <%   int hiddenBoardFrom = Math.max(1, hiddenBoardNowPage - 4);
       int hiddenBoardTo = Math.min(hiddenBoardTotalPage, hiddenBoardFrom + 9);
       if (hiddenBoardNowPage > 1) { %>
    <a href="<%=request.getContextPath()%>/admin/index.jsp?tab=report&reportTab=hidden&hiddenBoardPage=<%=hiddenBoardNowPage - 1%>">이전</a>
  <%   }
       for (int i = hiddenBoardFrom; i <= hiddenBoardTo; i++) { %>
    <a class="<%=i == hiddenBoardNowPage ? "on" : ""%>" href="<%=request.getContextPath()%>/admin/index.jsp?tab=report&reportTab=hidden&hiddenBoardPage=<%=i%>"><%=i%></a>
  <%   }
       if (hiddenBoardNowPage < hiddenBoardTotalPage) { %>
    <a href="<%=request.getContextPath()%>/admin/index.jsp?tab=report&reportTab=hidden&hiddenBoardPage=<%=hiddenBoardNowPage + 1%>">다음</a>
  <%   } %>
  </div>
  <% } %>

  <% } else { %>
  <div class="tb">
    <table class="list">
      <thead><tr>
        <th style="width:56px">번호</th><th style="width:96px">종류</th><th>내용</th>
        <th style="width:110px">신고한 사람</th><th style="width:100px">날짜</th><th style="width:200px">처리</th>
      </tr></thead>
      <tbody>
      <% if (waitReport.size() == 0) { %>
      <tr>
        <td colspan="6" class="empty">처리할 신고가 없습니다.</td>
      </tr>
      <% } else {
           for (int i = 0; i < waitReport.size(); i++) {
             ReportBean report = waitReport.get(i);

             /* 대상에 따라 뱃지 글자와 "보기" 주소가 달라진다.
                매칭 상대는 관리자가 들어갈 화면이 없어 보기 단추를 두지 않는다. */
             String kind     = report.getTargetKind();
             String kindName = "게시글";
             String viewUrl  = request.getContextPath()
                             + "/community/read.jsp?board_no=" + report.getTargetNo();
             if ("AGENCY".equals(kind)) {
               kindName = "기관";
               viewUrl  = request.getContextPath()
                        + "/share/agencyDetail.jsp?agency_no=" + report.getTargetNo();
             } else if ("LINK".equals(kind)) {
               kindName = "매칭 상대";
               viewUrl  = null;
             }
      %>
      <tr>
        <td><%=report.getReportNo()%></td>
        <td><span class="badge b-gray"><%=kindName%></span></td>
        <td>
          <span class="nm3"><%= report.getTargetName() == null
                                ? "대상을 찾을 수 없습니다." : report.getTargetName() %></span>
          <span class="sm"><%=report.getReason()%> · <%=kindName%> #<%=report.getTargetNo()%></span>
        </td>
        <td><%=report.getMemberId()%></td><td><%=report.getRegDate()%></td>
        <td><div class="act2">
          <% if (viewUrl != null) { %>
          <a class="btn btn-ghost btn-sm" href="<%=viewUrl%>">보기</a>
          <% } %>
          <form method="post" action="<%=request.getContextPath()%>/admin/reportProc.jsp">
            <input type="hidden" name="report_no" value="<%=report.getReportNo()%>">
            <% if (!"LINK".equals(kind)) { %>
            <button type="submit" name="act" value="hide" class="btn btn-primary btn-sm">숨기기</button>
            <% } %>
            <button type="submit" name="act" value="warn" class="btn btn-ghost btn-sm">경고</button>
            <button type="submit" name="act" value="pass" class="btn btn-ghost btn-sm">문제없음</button>
          </form>
        </div></td>
      </tr>
      <%   }
         }
      %>
      </tbody>
    </table>
  </div>
  <% } %>

  <%-- 태그 관리 영역 (10월2일21시수정) --%>
  <% } else if ("tag".equals(tab)) { %>
  <div class="tagbox">
    <h2>태그 · 단어 사전</h2>
    <p class="sh">사용 중지된 태그는 새 선택에서 빠지며, 기존 요청·경험·게시글 기록은 유지됩니다.</p>
    <div class="tb">
      <table class="list">
        <thead><tr>
          <th>코드</th><th>태그명</th><th>종류</th><th>대상</th><th>자동 추천 단어</th>
          <th>순서</th><th>사용 여부</th><th>관리</th>
        </tr></thead>
        <tbody>
        <% if (tags.size() == 0) { %>
        <tr><td colspan="8" class="empty">등록된 태그가 없습니다.</td></tr>
        <% } else {
             for (int i = 0; i < tags.size(); i++) {
               TagBean tag = tags.get(i);
               String formId = "tagEdit" + i;
        %>
        <tr>
          <td class="nm3"><%=tag.getTagCode()%></td>
          <td><input form="<%=formId%>" type="text" name="tag_name" maxlength="30" value="<%=tag.getTagName()%>"></td>
          <td><select form="<%=formId%>" name="tag_kind">
            <option value="SITUATION" <%= "SITUATION".equals(tag.getTagKind()) ? "selected" : "" %>>상황</option>
            <option value="ITEM" <%= "ITEM".equals(tag.getTagKind()) ? "selected" : "" %>>물품</option>
          </select></td>
          <td><select form="<%=formId%>" name="target_type">
            <option value="" <%= tag.getTargetType() == null ? "selected" : "" %>>-</option>
            <option value="SENIOR" <%= "SENIOR".equals(tag.getTargetType()) ? "selected" : "" %>>어르신</option>
            <option value="DISABLED" <%= "DISABLED".equals(tag.getTargetType()) ? "selected" : "" %>>장애인</option>
            <option value="INFANT" <%= "INFANT".equals(tag.getTargetType()) ? "selected" : "" %>>영유아</option>
          </select></td>
          <td><input form="<%=formId%>" type="text" name="keywords" maxlength="500" value="<%=tag.getKeywords() == null ? "" : tag.getKeywords()%>"></td>
          <td><input form="<%=formId%>" type="number" name="sort_no" value="<%=tag.getSortNo()%>"></td>
          <td><span class="badge <%= "Y".equals(tag.getUseYn()) ? "b-mint" : "b-gray" %>"><%= "Y".equals(tag.getUseYn()) ? "사용" : "미사용" %></span></td>
          <td><div class="act2">
            <form id="<%=formId%>" method="post" action="<%=request.getContextPath()%>/admin/tagProc.jsp">
              <input type="hidden" name="act" value="update">
              <input type="hidden" name="tag_code" value="<%=tag.getTagCode()%>">
            </form>
            <button form="<%=formId%>" type="submit" class="btn btn-ghost btn-sm">수정</button>
            <form method="post" action="<%=request.getContextPath()%>/admin/tagProc.jsp">
              <input type="hidden" name="act" value="<%= "Y".equals(tag.getUseYn()) ? "disable" : "enable" %>">
              <input type="hidden" name="tag_code" value="<%=tag.getTagCode()%>">
              <button type="submit" class="btn btn-ghost btn-sm" <%= "Y".equals(tag.getUseYn()) ? "style=\"color:var(--danger)\"" : "" %>><%= "Y".equals(tag.getUseYn()) ? "사용 중지" : "사용" %></button>
            </form>
          </div></td>
        </tr>
        <%   }
           }
        %>
        </tbody>
      </table>
    </div>

    <% if (tagTotalPage > 1) { %>
    <div class="pager">
    <%   int tagFrom = Math.max(1, tagNowPage - 4);
         int tagTo = Math.min(tagTotalPage, tagFrom + 9);
         if (tagNowPage > 1) { %>
      <a href="<%=request.getContextPath()%>/admin/index.jsp?tab=tag&nowPage=<%=tagNowPage - 1%>">이전</a>
    <%   }
         for (int i = tagFrom; i <= tagTo; i++) { %>
      <a class="<%=i == tagNowPage ? "on" : ""%>" href="<%=request.getContextPath()%>/admin/index.jsp?tab=tag&nowPage=<%=i%>"><%=i%></a>
    <%   }
         if (tagNowPage < tagTotalPage) { %>
      <a href="<%=request.getContextPath()%>/admin/index.jsp?tab=tag&nowPage=<%=tagNowPage + 1%>">다음</a>
    <%   } %>
    </div>
    <% } %>

    <form class="addtag" method="post" action="<%=request.getContextPath()%>/admin/tagProc.jsp">
      <input type="hidden" name="act" value="insert">
      <input type="text" name="tag_code" maxlength="10" placeholder="코드 (예: S01)">
      <input type="text" name="tag_name" maxlength="30" placeholder="새 태그 이름">
      <select name="tag_kind">
        <option value="SITUATION">상황</option>
        <option value="ITEM">물품</option>
      </select>
      <select name="target_type">
        <option value="">대상 없음</option><option value="SENIOR">어르신</option>
        <option value="DISABLED">장애인</option><option value="INFANT">영유아</option>
      </select>
      <input type="text" name="keywords" maxlength="500" placeholder="자동 추천 단어 (쉼표 구분)">
      <input type="number" name="sort_no" value="0" placeholder="순서">
      <button type="submit" class="btn btn-primary">태그 추가</button>
    </form>
  </div>

  <%-- 상태 일괄 갱신 영역 (10월2일21시수정) --%>
  <% } else if ("status".equals(tab)) { %>
  <div class="card">
    <div class="card-head"><h2>상태 일괄 갱신</h2></div>
    <p class="notice-mini">서버의 오늘 날짜를 기준으로 대여 연체, 돌봄 요청서 만료, 구직 공고 만료 상태를 갱신합니다.</p>
    <form method="post" action="<%=request.getContextPath()%>/admin/statusProc.jsp">
      <input type="hidden" name="act" value="refresh">
      <button type="submit" class="btn btn-primary">상태 갱신 실행</button>
    </form>
  </div>

  <% if (adm08HasResult && adm08Error != null) { %>
  <div class="card">
    <div class="card-head"><h2>상태 갱신 결과</h2></div>
    <div class="notice-line"><span class="badge b-danger">오류</span> <%=adm08Error%></div>
  </div>
  <% } else if (adm08HasResult) { %>
  <div class="card">
    <div class="card-head"><h2>상태 갱신 결과</h2></div>
    <div class="notice-line">상태 갱신이 완료되었습니다.</div>
    <p class="notice-mini">
      연체 대여: <%=adm08OverdueCount.intValue()%>건<br>
      만료 요청서: <%=adm08RequestCount.intValue()%>건<br>
      만료 구직 공고: <%=adm08JobCount.intValue()%>건<br>
      생성된 알림: <%=adm08AlarmCount.intValue()%>건
    </p>
    <p style="margin:16px 0 0;font-weight:700">총 <%=adm08OverdueCount.intValue() + adm08RequestCount.intValue() + adm08JobCount.intValue()%>건의 상태가 갱신되었습니다.</p>
  </div>
  <% } %>

  <%-- 화면 안내 문구 목록·저장 영역 --%>
  <% } else if ("siteText".equals(tab)) { %>
  <div class="card">
    <div class="card-head"><h2>문구 수정</h2></div>
    <p class="notice-mini">DB에 등록된 화면 목록</p>
    <% if (pageKeys.size() == 0) { %>
    <div class="empty">등록된 화면 문구가 없습니다.</div>
    <% } else { %>
    <div class="notice-line">
    <%   for (int i = 0; i < pageKeys.size(); i++) {
           String pageKey = pageKeys.get(i);
           boolean selected = pageKey.equals(selectedPageKey); %>
      <a class="badge <%=selected ? "b-mint" : "b-gray"%>" href="?tab=siteText&amp;page=<%=siteTextHtml(pageKey)%>"><%=siteTextHtml(pageKey)%></a>
    <%   } %>
    </div>
    <% } %>

    <% if (invalidPageKey) { %>
    <div class="empty">등록된 화면 문구가 없습니다.</div>
    <% } else if (selectedPageKey != null) { %>
    <p class="notice-mini">선택 화면: <b><%=siteTextHtml(selectedPageKey)%></b></p>
    <p class="notice-mini">[[문구]]는 강조되고, {n}·{q}는 화면의 값으로 바뀝니다.</p>
    <div class="act2" style="margin:16px 0">
      <button type="button" class="btn btn-primary btn-sm" id="siteTextEditMode">문구 편집</button>
      <button type="button" class="btn btn-ghost btn-sm" id="siteTextPreviewMode">미리보기</button>
    </div>
    <div id="siteTextEditPanel">
    <div class="tb">
      <table class="list">
        <thead><tr><th style="width:260px">문구 이름</th><th>현재 내용</th><th style="width:190px">처리</th></tr></thead>
        <tbody>
        <% if (pageTexts.size() == 0) { %>
          <tr><td colspan="3" class="empty">등록된 화면 문구가 없습니다.</td></tr>
        <% } else {
             for (int i = 0; i < pageTexts.size(); i++) {
               SiteTextBean bean = pageTexts.get(i);
               boolean multi = "Y".equals(bean.getMultiYn()); %>
          <tr>
            <td><b><%=siteTextHtml(bean.getLabel())%></b><span class="sm"><%=siteTextHtml(bean.getTextKey())%></span></td>
            <td>
              <textarea id="siteTextContent<%=i%>" rows="<%=multi ? 4 : 2%>" maxlength="500"
                data-key="<%=siteTextHtml(bean.getTextKey())%>" data-page="<%=siteTextHtml(bean.getPageKey())%>"
                data-multi="<%=bean.getMultiYn()%>" data-original="<%=siteTextHtml(bean.getContent())%>"><%=siteTextHtml(bean.getContent())%></textarea>
              <span class="sm" id="siteTextResult<%=i%>"></span>
            </td>
            <td class="c"><div class="act2">
              <button type="button" class="btn btn-ghost btn-sm" id="siteTextCancel<%=i%>" data-site-text-cancel="<%=i%>">수정 취소</button>
              <button type="button" class="btn btn-primary btn-sm" data-site-text-save="<%=i%>">저장</button>
            </div></td>
          </tr>
        <%   }
           } %>
        </tbody>
      </table>
    </div>
    </div>
    <div id="siteTextPreviewPanel" style="display:none">
      <% if (previewPath == null) { %>
      <div class="empty">미리보기를 지원하지 않는 화면입니다.</div>
      <% } else { %>
      <p class="notice-mini">실제 JSP 화면 미리보기입니다. 저장하지 않은 입력 내용은 편집 화면에 유지되지만, 미리보기에는 마지막 저장 내용이 표시됩니다.</p>
      <iframe id="siteTextPreviewFrame" title="<%=siteTextHtml(selectedPageKey)%> 화면 미리보기"
        data-src="<%=siteTextHtml(request.getContextPath() + previewPath)%>" scrolling="auto"
        style="width:100%;height:760px;border:1px solid var(--line);border-radius:var(--r-lg);background:#fff"></iframe>
      <% } %>
    </div>
    <% } %>
  </div>

  <% if (selectedPageKey != null && pageTexts.size() > 0) { %>
  <script>
  (function(){
    var CTX = '<%=request.getContextPath()%>';
    var buttons = document.querySelectorAll('[data-site-text-save]');
    var cancelButtons = document.querySelectorAll('[data-site-text-cancel]');
    var savedContents = {};
    var editModeButton = document.getElementById('siteTextEditMode');
    var previewModeButton = document.getElementById('siteTextPreviewMode');
    var editPanel = document.getElementById('siteTextEditPanel');
    var previewPanel = document.getElementById('siteTextPreviewPanel');
    var previewFrame = document.getElementById('siteTextPreviewFrame');

    function showResult(result, message, warn){
      result.textContent = message;
      result.style.color = warn ? 'var(--danger)' : 'var(--mint-dark)';
      toast(message, warn);
    }

    function save(button){
      if (button.disabled) return;
      var no = button.getAttribute('data-site-text-save');
      var box = document.getElementById('siteTextContent' + no);
      var result = document.getElementById('siteTextResult' + no);
      var cancel = document.getElementById('siteTextCancel' + no);
      var content = box.value.replace(/\r\n?/g, '\n').trim();
      if (box.getAttribute('data-multi') !== 'Y') content = content.replace(/\n/g, ' ');
      if (!content) { warnField(box, '문구를 비울 수는 없습니다.'); return; }
      if (content.length > 500) { warnField(box, '문구는 500자까지 적을 수 있습니다.'); return; }
      if (content === savedContents[no]) {
        showResult(result, '변경된 내용이 없습니다.', false);
        return;
      }

      button.disabled = true;
      cancel.disabled = true;
      button.textContent = '저장 중';
      var body = new URLSearchParams();
      body.append('key', box.getAttribute('data-key'));
      body.append('page', box.getAttribute('data-page'));
      body.append('multi', box.getAttribute('data-multi'));
      body.append('content', content);
      fetch(CTX + '/admin/siteTextProc.jsp', { method: 'POST', body: body })
        .then(function(response){ return response.json(); })
        .then(function(res){
          if (res.login) {
            showResult(result, res.msg, true);
            var back = location.pathname.substring(CTX.length) + location.search;
            setTimeout(function(){ location.href = CTX + '/member/login.jsp?url=' + encodeURIComponent(back); }, 1500);
            return;
          }
          if (!res.ok) { showResult(result, res.msg, true); return; }
          box.value = content;
          box.setAttribute('data-original', content);
          savedContents[no] = content;
          showResult(result, res.msg, false);
        })
        .catch(function(){ showResult(result, '저장하지 못했습니다. 잠시 뒤 다시 눌러 주세요.', true); })
        .then(function(){
          button.disabled = false;
          cancel.disabled = false;
          button.textContent = '저장';
        });
    }

    function cancel(button){
      if (button.disabled) return;
      var no = button.getAttribute('data-site-text-cancel');
      var box = document.getElementById('siteTextContent' + no);
      var result = document.getElementById('siteTextResult' + no);
      box.value = savedContents[no];
      box.classList.remove('bad');
      showResult(result, '수정 내용을 취소했습니다.', false);
    }

    function setMode(mode){
      var editMode = mode === 'edit';
      editPanel.style.display = editMode ? '' : 'none';
      previewPanel.style.display = editMode ? 'none' : '';
      editModeButton.className = 'btn ' + (editMode ? 'btn-primary' : 'btn-ghost') + ' btn-sm';
      previewModeButton.className = 'btn ' + (editMode ? 'btn-ghost' : 'btn-primary') + ' btn-sm';
      if (!editMode && previewFrame && !previewFrame.getAttribute('src')) {
        previewFrame.setAttribute('src', previewFrame.getAttribute('data-src'));
      }
    }

    for (var i = 0; i < buttons.length; i++) {
      var no = buttons[i].getAttribute('data-site-text-save');
      savedContents[no] = document.getElementById('siteTextContent' + no).value;
      buttons[i].addEventListener('click', function(){ save(this); });
    }
    for (var i = 0; i < cancelButtons.length; i++) {
      cancelButtons[i].addEventListener('click', function(){ cancel(this); });
    }
    editModeButton.addEventListener('click', function(){ setMode('edit'); });
    previewModeButton.addEventListener('click', function(){ setMode('preview'); });
  })();
  </script>
  <% } %>

  <%-- 회원 정지·해제 영역 (10월2일21시수정) --%>
  <% } else if ("member".equals(tab)) { %>
  <div class="tb">
    <table class="list">
      <thead><tr>
        <th style="width:110px">아이디</th><th style="width:100px">이름</th><th style="width:90px">유형</th>
        <th>지역</th><th style="width:100px">가입일</th><th style="width:80px">경고</th><th style="width:90px">상태</th><th style="width:180px">처리</th>
      </tr></thead>
      <tbody>
      <% if (members.size() == 0) { %>
      <tr>
        <td colspan="8" class="empty">등록된 회원이 없습니다.</td>
      </tr>
      <% } else {
           for (int i = 0; i < members.size(); i++) {
             MemberBean bean = members.get(i);
             Integer warnCount = memberWarnCount.get(bean.getMemberId());
             int warn = warnCount == null ? 0 : warnCount.intValue();
             String typeName = "USER".equals(bean.getMemberType()) ? "이용자"
                 : "CAREGIVER".equals(bean.getMemberType()) ? "돌보미"
                 : "AGENCY".equals(bean.getMemberType()) ? "기관"
                 : "ADMIN".equals(bean.getMemberType()) ? "관리자" : "-";
      %>
      <tr>
        <td class="nm3"><%=bean.getMemberId()%></td>
        <td><%=bean.getName()%><span class="sm"><%=bean.getPhone()%></span></td>
        <td><%=typeName%></td><td><%=bean.getGu()%></td><td><%=bean.getRegDate()%></td>
        <td>경고 <%=warn%>회</td>
        <td>
        <% if ("ACTIVE".equals(bean.getStatus())) { %>
          <span class="badge b-mint">정상</span>
        <% } else if ("SUSPENDED".equals(bean.getStatus())) { %>
          <span class="badge b-danger">정지</span>
        <% } else if ("WITHDRAWN".equals(bean.getStatus())) { %>
          <span class="badge b-gray">탈퇴</span>
        <% } else { %>
          <span class="badge b-gray">-</span>
        <% } %>
        </td>
        <td><div class="act2">
        <% if (!"ADMIN".equals(bean.getMemberType()) && "ACTIVE".equals(bean.getStatus())) { %>
          <form method="post" action="<%=request.getContextPath()%>/admin/memberProc.jsp" onsubmit="var reason = prompt('이용 정지 사유를 입력하세요.'); if (reason == null || reason.trim() === '') return false; reason = reason.trim(); if (reason.length > <%=maxSuspendReasonLength%>) { alert('정지 사유는 최대 <%=maxSuspendReasonLength%>자까지 입력할 수 있습니다.'); return false; } this.querySelector('input[name=reason]').value = reason;">
            <input type="hidden" name="member_id" value="<%=bean.getMemberId()%>">
            <input type="hidden" name="reason" value="">
            <button type="submit" name="act" value="suspend" class="btn btn-ghost btn-sm" style="color:var(--danger)">정지</button>
          </form>
        <% } else if (!"ADMIN".equals(bean.getMemberType()) && "SUSPENDED".equals(bean.getStatus())) { %>
          <form method="post" action="<%=request.getContextPath()%>/admin/memberProc.jsp">
            <input type="hidden" name="member_id" value="<%=bean.getMemberId()%>">
            <button type="submit" name="act" value="release" class="btn btn-primary btn-sm">정지 해제</button>
          </form>
        <% } else { %>
          <span class="sm">상태 변경 불가</span>
        <% } %>
        </div></td>
      </tr>
      <%   }
         }
      %>
      </tbody>
    </table>
  </div>

  <% if (memberTotalPage > 1) { %>
  <div class="pager">
  <%   int memberFrom = Math.max(1, memberNowPage - 4);
       int memberTo = Math.min(memberTotalPage, memberFrom + 9);
       if (memberNowPage > 1) { %>
    <a href="<%=request.getContextPath()%>/admin/index.jsp?tab=member&nowPage=<%=memberNowPage - 1%>">이전</a>
  <%   }
       for (int i = memberFrom; i <= memberTo; i++) { %>
    <a class="<%=i == memberNowPage ? "on" : ""%>" href="<%=request.getContextPath()%>/admin/index.jsp?tab=member&nowPage=<%=i%>"><%=i%></a>
  <%   }
       if (memberNowPage < memberTotalPage) { %>
    <a href="<%=request.getContextPath()%>/admin/index.jsp?tab=member&nowPage=<%=memberNowPage + 1%>">다음</a>
  <%   } %>
  </div>
  <% } %>

  <% } else { %>
  <%-- 기본 : 기관 승인 --%>
  <div class="tb">
    <table class="list">
      <thead><tr>
        <th style="width:56px">번호</th><th>기관명</th><th style="width:130px">사업자번호</th>
        <th style="width:110px">대표자</th><th>주소</th><th style="width:100px">신청일</th>
        <th style="width:100px">증빙파일</th><th style="width:230px">처리</th>
      </tr></thead>
      <tbody>
      <% if (waitAgency.size() == 0) { %>
      <tr>
        <td colspan="8" class="empty">승인 대기 중인 기관이 없습니다.</td>
      </tr>
      <% } else {
           for (int i = 0; i < waitAgency.size(); i++) {
             AgencyBean bean = waitAgency.get(i);
             UploadFileBean certFile = null;
             if ("RENTAL".equals(bean.getAgencyType()) && bean.getMemberId() != null) {
               certFile = agencyFileMgr.getRentalCertificateFile(bean.getAgencyNo(), bean.getMemberId());
             }
      %>
      <tr>
        <td><%=bean.getAgencyNo()%></td>
        <td><span class="nm3"><%=bean.getAgencyName()%></span><span class="sm"><%=bean.getPhone()%></span></td>
        <td><%=bean.getBizNo()%></td><td>-</td>
        <td><%=bean.getAddr1()%><span class="sm"><%=bean.getAddr2()%></span></td>
        <td><%=bean.getRegDate()%></td>
        <td>
        <% if (certFile != null) { %>
          <a class="btn btn-ghost btn-sm" target="_blank" href="<%=request.getContextPath()%>/file?kind=CERT&name=<%=java.net.URLEncoder.encode(certFile.getSavedName(), "UTF-8")%>">PDF 확인</a>
        <% } else { %>
          <span class="sm">첨부 없음</span>
        <% } %>
        </td>
        <td>
          <form method="post" action="<%=request.getContextPath()%>/admin/agencyProc.jsp" class="act2">
            <input type="hidden" name="agency_no" value="<%=bean.getAgencyNo()%>">
            <span class="btn btn-sm"><span class="badge b-yellow">승인 대기</span></span>
            <button type="submit" name="act" value="approve" class="btn btn-primary btn-sm">승인</button>
            <button type="button" class="btn btn-ghost btn-sm" data-reject-open data-agency-no="<%=bean.getAgencyNo()%>">반려</button>
          </form>
        </td>
      </tr>
      <%   }
         }
      %>
      </tbody>
    </table>
  </div>
  <% if (totalPage > 1) { %>
  <div class="pager">
  <%   int from = Math.max(1, nowPage - 4);
       int to = Math.min(totalPage, from + 9);
       if (nowPage > 1) { %>
    <a href="<%=request.getContextPath()%>/admin/index.jsp?tab=agency&nowPage=<%=nowPage - 1%>">이전</a>
  <%   }
       for (int i = from; i <= to; i++) { %>
    <a class="<%=i == nowPage ? "on" : ""%>" href="<%=request.getContextPath()%>/admin/index.jsp?tab=agency&nowPage=<%=i%>"><%=i%></a>
  <%   }
       if (nowPage < totalPage) { %>
    <a href="<%=request.getContextPath()%>/admin/index.jsp?tab=agency&nowPage=<%=nowPage + 1%>">다음</a>
  <%   } %>
  </div>
  <% } %>
  <p style="font-size:13px;color:var(--sub);margin-top:16px;line-height:1.8">
    승인하시면 기관에 알림이 가고, 바로 물품을 올릴 수 있게 됩니다.
    반려하실 때는 이유를 적어 주셔야 기관이 다시 신청할 수 있습니다.
  </p>
  <dialog id="agencyRejectDialog">
    <form method="post" action="<%=request.getContextPath()%>/admin/agencyProc.jsp">
      <p>반려 사유를 입력하세요.</p>
      <input type="hidden" name="agency_no" id="agencyRejectAgencyNo">
      <textarea name="reject_reason" id="agencyRejectReason" maxlength="200" rows="4"></textarea>
      <div>
        <button type="button" class="btn btn-ghost btn-sm" id="agencyRejectCancel">취소</button>
        <button type="submit" name="act" value="reject" class="btn btn-primary btn-sm" id="agencyRejectConfirm" disabled>반려 확정</button>
      </div>
    </form>
  </dialog>
  <% } %>
</main>

<script>
(function() {
  var dialog = document.getElementById("agencyRejectDialog");
  if (!dialog) return;

  var agencyNo = document.getElementById("agencyRejectAgencyNo");
  var reason = document.getElementById("agencyRejectReason");
  var cancel = document.getElementById("agencyRejectCancel");
  var confirm = document.getElementById("agencyRejectConfirm");
  var buttons = document.querySelectorAll("button[data-reject-open]");

  function resetReject() {
    agencyNo.value = "";
    reason.value = "";
    confirm.disabled = true;
  }

  reason.addEventListener("input", function() {
    confirm.disabled = reason.value.trim().length === 0;
  });

  for (var i = 0; i < buttons.length; i++) {
    buttons[i].addEventListener("click", function() {
      agencyNo.value = this.getAttribute("data-agency-no");
      reason.value = "";
      confirm.disabled = true;
      dialog.showModal();
      reason.focus();
    });
  }

  cancel.addEventListener("click", function() {
    resetReject();
    dialog.close();
  });

  dialog.addEventListener("close", resetReject);
})();

(function() {
  var dialog = document.getElementById("caregiverRejectDialog");
  if (!dialog) return;

  var memberId = document.getElementById("caregiverRejectMemberId");
  var reason = document.getElementById("caregiverRejectReason");
  var cancel = document.getElementById("caregiverRejectCancel");
  var confirm = document.getElementById("caregiverRejectConfirm");
  var buttons = document.querySelectorAll("button[data-caregiver-reject-open]");

  function resetReject() {
    memberId.value = "";
    reason.value = "";
    confirm.disabled = true;
  }

  reason.addEventListener("input", function() {
    confirm.disabled = reason.value.trim().length === 0;
  });

  for (var i = 0; i < buttons.length; i++) {
    buttons[i].addEventListener("click", function() {
      memberId.value = this.getAttribute("data-member-id");
      reason.value = "";
      confirm.disabled = true;
      dialog.showModal();
      reason.focus();
    });
  }

  cancel.addEventListener("click", function() {
    resetReject();
    dialog.close();
  });

  dialog.addEventListener("close", resetReject);
})();

</script>

<%@ include file="/inc/bottom.jsp" %>
