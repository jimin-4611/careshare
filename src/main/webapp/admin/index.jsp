<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.common.*" %>
<%@ page import="careshare.care.*" %>
<%@ page import="careshare.community.*" %>
<%@ page import="careshare.share.*" %>
<%
/* 화면 24 · 관리자   담당 : 쉐어 ①
   기능 : ADM-01 ~ ADM-08, TRS-01 ~ TRS-04 / 테이블 : member, agency, report, tag, board
   ── 관리자만 들어올 수 있다. 세션 검사를 화면 맨 위에서 한다.
   ── 관리자가 하는 일 : 기관/돌보미 승인 · 신고 처리 · 태그/회원 관리 · 상태 일괄 갱신 */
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

<%
// 관리자 페이지 기능에 필요한 Mgr 생성 (10월2일21시수정)
AdminMgr mgr = new AdminMgr();

// 승인 대기 기관 목록 조회 (10월2일21시수정)
Vector<AgencyBean> waitAgency = mgr.listAgency("PENDING");
// 승인 대기 돌보미 목록 조회 (10월2일21시수정)
Vector<CaregiverBean> waitCaregiver = mgr.listCaregiver("PENDING");
// 회원 관리 목록 조회 (10월2일21시수정)
Vector<MemberBean> members = mgr.listMember();
// 처리 대기 신고 목록 조회 (10월2일21시수정)
Vector<ReportBean> waitReport = mgr.listReport();
// 태그 관리 목록 조회 (10월2일21시수정)
Vector<TagBean> tags = new TagMgr().listAllTag();
CaregiverMgr caregiverMgr = new CaregiverMgr();
// 관리자 상단 KPI 현황 집계 (10월2일21시수정)
int activeMatch = mgr.countActiveMatch();
int activeRental = mgr.countActiveRental();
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
    <div class="k todo"><div class="lb">승인 기다리는 기관</div><div class="nm"><%=waitAgency.size()%><small>곳</small></div></div>
    <div class="k alert"><div class="lb">처리 안 한 신고</div><div class="nm"><%=waitReport.size()%><small>건</small></div></div>
    <div class="k"><div class="lb">전체 회원</div><div class="nm"><%=members.size()%><small>명</small></div></div>
    <div class="k"><div class="lb">진행 중 매칭</div><div class="nm"><%=activeMatch%><small>건</small></div></div>
    <div class="k"><div class="lb">대여 중 물품</div><div class="nm"><%=activeRental%><small>대</small></div></div>
  </div>

  <%-- 관리자 탭 메뉴 출력 (10월2일21시수정) --%>
  <div class="tabs" style="margin-bottom:16px">
    <a class="<%= "agency".equals(tab)?"on":"" %>" href="?tab=agency">기관 승인 <b><%=waitAgency.size()%></b></a>
    <a class="<%= "caregiver".equals(tab)?"on":"" %>" href="?tab=caregiver">돌보미 승인 <b><%=waitCaregiver.size()%></b></a>
    <a class="<%= "report".equals(tab)?"on":"" %>" href="?tab=report">신고 처리 <b><%=waitReport.size()%></b></a>
    <a class="<%= "tag".equals(tab)?"on":"" %>"    href="?tab=tag">상황 태그</a>
    <a class="<%= "member".equals(tab)?"on":"" %>" href="?tab=member">회원 관리</a>
    <a class="<%= "status".equals(tab)?"on":"" %>" href="?tab=status">상태 갱신</a>
  </div>

  <%-- 돌보미 승인·반려 영역 (10월2일21시수정) --%>
  <% if ("caregiver".equals(tab)) { %>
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
            <span class="badge b-yellow">승인 대기</span>
            <button type="submit" name="act" value="approve" class="btn btn-primary btn-sm">승인</button>
            <input type="text" name="reject_reason" placeholder="반려 사유">
            <button type="submit" name="act" value="reject" class="btn btn-ghost btn-sm">반려</button>
          </form>
        </td>
      </tr>
      <%   }
         }
      %>
      </tbody>
    </table>
  </div>

  <%-- 신고 처리 영역 (10월2일21시수정) --%>
  <% } else if ("report".equals(tab)) { %>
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

  <%-- 회원 정지·해제 영역 (10월2일21시수정) --%>
  <% } else if ("member".equals(tab)) { %>
  <div class="tb">
    <table class="list">
      <thead><tr>
        <th style="width:110px">아이디</th><th style="width:100px">이름</th><th style="width:90px">유형</th>
        <th>지역</th><th style="width:100px">가입일</th><th style="width:90px">상태</th><th style="width:180px">처리</th>
      </tr></thead>
      <tbody>
      <% if (members.size() == 0) { %>
      <tr>
        <td colspan="7" class="empty">등록된 회원이 없습니다.</td>
      </tr>
      <% } else {
           for (int i = 0; i < members.size(); i++) {
             MemberBean bean = members.get(i);
             String typeName = "USER".equals(bean.getMemberType()) ? "이용자"
                 : "CAREGIVER".equals(bean.getMemberType()) ? "돌보미"
                 : "AGENCY".equals(bean.getMemberType()) ? "기관"
                 : "ADMIN".equals(bean.getMemberType()) ? "관리자" : "-";
      %>
      <tr>
        <td class="nm3"><%=bean.getMemberId()%></td>
        <td><%=bean.getName()%><span class="sm"><%=bean.getPhone()%></span></td>
        <td><%=typeName%></td><td><%=bean.getGu()%></td><td><%=bean.getRegDate()%></td>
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
        <% if ("ACTIVE".equals(bean.getStatus())) { %>
          <form method="post" action="<%=request.getContextPath()%>/admin/memberProc.jsp">
            <input type="hidden" name="member_id" value="<%=bean.getMemberId()%>">
            <button type="submit" name="act" value="suspend" class="btn btn-ghost btn-sm" style="color:var(--danger)">정지</button>
          </form>
        <% } else if ("SUSPENDED".equals(bean.getStatus())) { %>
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
      <% if (waitAgency.size() == 0) { %>
      <tr>
        <td colspan="7" class="empty">승인 대기 중인 기관이 없습니다.</td>
      </tr>
      <% } else {
           for (int i = 0; i < waitAgency.size(); i++) {
             AgencyBean bean = waitAgency.get(i);
      %>
      <tr>
        <td><%=bean.getAgencyNo()%></td>
        <td><span class="nm3"><%=bean.getAgencyName()%></span><span class="sm"><%=bean.getPhone()%></span></td>
        <td><%=bean.getBizNo()%></td><td>-</td>
        <td><%=bean.getAddr1()%><span class="sm"><%=bean.getAddr2()%></span></td>
        <td><%=bean.getRegDate()%></td>
        <td>
          <form method="post" action="<%=request.getContextPath()%>/admin/agencyProc.jsp" class="act2">
            <input type="hidden" name="agency_no" value="<%=bean.getAgencyNo()%>">
            <span class="badge b-yellow">승인 대기</span>
            <button type="submit" name="act" value="approve" class="btn btn-primary btn-sm">승인</button>
            <input type="text" name="reject_reason" placeholder="반려 사유">
            <button type="submit" name="act" value="reject" class="btn btn-ghost btn-sm">반려</button>
          </form>
        </td>
      </tr>
      <%   }
         }
      %>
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
