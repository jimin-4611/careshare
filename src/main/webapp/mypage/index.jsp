<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.common.*" %>
<%@ page import="careshare.care.*" %>
<%
/* 화면 22 · 마이페이지 (보호자)   담당 : 케어 ① (팀장)
   기능 : MEM-06 ~ MEM-08, REQ-06, RNT-09 / 테이블 : member, member_option, care_request, rental, board
   ── 돌보미는 화면 9-1, 기관은 화면 14 를 쓴다. 이 화면은 보호자와 공통 회원 정보용이다. */
request.setAttribute("menu",  "");
request.setAttribute("title", "마이페이지");
if (session.getAttribute("idKey") == null) { response.sendRedirect(request.getContextPath()+"/member/login.jsp"); return; }
String tab = request.getParameter("tab");
if (tab == null) tab = "request";
MemberMgr  mgr = new MemberMgr();
MemberBean me  = mgr.getMember((String) session.getAttribute("idKey"));

/* DB 가 아직 없거나 세션의 아이디가 DB 에 없으면 me 가 null 이다.
   그대로 두면 아래에서 500 이 나므로 로그인 화면으로 돌려보낸다.
   (devLogin.jsp 로 임시 로그인만 하고 DB 를 안 연 경우가 여기에 해당한다) */
if (me == null) {
	response.sendRedirect(request.getContextPath() + "/member/login.jsp?err=0");
	return;
}

/* 내 요청서 — 진행 중인 것과 끝난 것을 모두 본다 (status 를 null 로 주면 전부) */
RequestMgr rMgr = new RequestMgr();
Vector<CareRequestBean> reqs = rMgr.listByMember((String) session.getAttribute("idKey"), null);

/* 대여 내역(쉐어)과 내가 쓴 글(커뮤니티)은 다른 사람이 맡은 클래스가 필요하다.
   RentalMgr · BoardMgr 이 나오면 여기에 이어 붙인다. */

/* 처리 파일이 보내 주는 결과 번호 */
String msg = request.getParameter("msg");
%>
<%@ include file="/inc/top.jsp" %>

<style>
main{width:1100px;margin:0 auto;padding:30px 0 80px;display:flex;gap:24px;align-items:flex-start}
.side{width:260px;flex:none;position:sticky;top:98px}
.body{flex:1;min-width:0}
.me{background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);padding:24px;text-align:center;
  margin-bottom:16px}
.me .av{width:70px;height:70px;border-radius:20px;margin:0 auto 12px;background:#dcf2ed;color:#237f72;
  display:grid;place-items:center;font-size:24px;font-weight:800}
.me h3{margin:0 0 4px;font-size:17px}
.me .sub2{font-size:13px;color:var(--sub);margin-bottom:15px}
.snav{background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);overflow:hidden}
.snav a{display:block;padding:13px 20px;font-size:14px;color:#44544f;text-decoration:none;
  border-bottom:1px solid #f0f4f3}
.snav a:last-child{border-bottom:0}
.snav a:hover{background:#fbfdfc}
.snav a.on{background:var(--mint-soft);color:var(--mint-dark);font-weight:700}
.snav a b{float:right;color:#9ba7a4;font-weight:400}
.snav a.on b{color:var(--mint-dark)}
.mrow{background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);padding:20px 24px;
  margin-bottom:12px;display:flex;gap:16px;align-items:center}
.mrow .t{flex:1;min-width:0}
.mrow .t b{font-size:15px;display:block;margin-bottom:5px}
.mrow .t small{font-size:13px;color:var(--sub);line-height:1.7;display:block}
.mrow .a{flex:none;display:flex;gap:8px}
.rw{display:flex;gap:14px}
.rw .field{flex:1}
.nonebox{padding:60px 20px;text-align:center;color:#9ba7a4;font-size:15px;background:#fff;
  border:1px solid var(--line);border-radius:var(--r-lg)}
</style>

<section class="page-head">
  <div class="page-head-inner"><h1>마이페이지</h1><p>내 요청서와 대여 내역, 회원 정보를 관리합니다.</p></div>
</section>

<main>
  <div class="side">
    <div class="me">
      <div class="av"><%= me.getName().substring(0, 1) %></div>
      <h3><%= me.getName() %></h3>
      <div class="sub2"><%
           String mt = me.getMemberType();
           if ("CAREGIVER".equals(mt))   out.print("돌보미");
           else if ("AGENCY".equals(mt)) out.print("기관");
           else if ("ADMIN".equals(mt))  out.print("관리자");
           else                          out.print("보호자");
           if (me.getGu() != null) out.print(" · " + me.getGu());
         %></div>
      <a class="btn btn-ghost btn-sm" style="width:100%" href="?tab=info">회원 정보 고치기</a>
    </div>
    <div class="snav">
      <a class="<%= "request".equals(tab)?"on":"" %>" href="?tab=request">내 요청서 <b><%= reqs.size() %></b></a>
      <a class="<%= "match".equals(tab)?"on":"" %>"   href="?tab=match">매칭 내역</a>
      <a class="<%= "rental".equals(tab)?"on":"" %>"  href="?tab=rental">대여 내역</a>
      <a class="<%= "post".equals(tab)?"on":"" %>"    href="?tab=post">내가 쓴 글</a>
      <a class="<%= "info".equals(tab)?"on":"" %>"    href="?tab=info">회원 정보</a>
    </div>
  </div>

  <div class="body">

  <% if ("info".equals(tab)) { %>
    <div class="form-sec">
      <h2>회원 정보</h2>
      <p class="sh">아이디와 회원 유형은 바꿀 수 없습니다.</p>
<% if (msg != null) { %>
      <div class="<%= "1".equals(msg) || "5".equals(msg) ? "ok-box" : "no-box" %>"><%
           if      ("1".equals(msg)) out.print("회원 정보를 저장했습니다.");
           else if ("2".equals(msg)) out.print("지금 비밀번호가 맞지 않습니다.");
           else if ("3".equals(msg)) out.print("새 비밀번호 두 칸이 서로 다릅니다.");
           else if ("4".equals(msg)) out.print("새 비밀번호는 네 자 이상이어야 합니다.");
           else if ("5".equals(msg)) out.print("비밀번호를 바꾸었습니다.");
           else if ("6".equals(msg)) out.print("비밀번호가 맞지 않아 탈퇴하지 못했습니다.");
           else if ("7".equals(msg)) out.print("진행 중인 매칭이 있어 탈퇴하실 수 없습니다. 돌봄을 마치신 뒤에 다시 시도해 주세요.");
           else if ("8".equals(msg)) out.print("반납하지 않은 물품이 있어 탈퇴하실 수 없습니다. 기관에 반납하신 뒤에 다시 시도해 주세요.");
         %></div>
<% } %>
      <form method="post" action="<%=request.getContextPath()%>/member/updateProc.jsp">
        <div class="rw">
          <div class="field"><label>아이디</label>
            <input type="text" value="<%= me.getMemberId() %>" readonly style="background:#f6f9f8"></div>
          <div class="field"><label>회원 유형</label>
            <input type="text" readonly style="background:#f6f9f8" value="<%
              if      ("CAREGIVER".equals(me.getMemberType())) out.print("돌보미");
              else if ("AGENCY".equals(me.getMemberType()))    out.print("기관");
              else if ("ADMIN".equals(me.getMemberType()))     out.print("관리자");
              else                                             out.print("보호자");
            %>"></div>
        </div>
        <div class="rw" style="margin-top:14px">
          <div class="field"><label>이름</label><input type="text" name="name" value="<%= me.getName() %>" required></div>
          <div class="field"><label>전화번호</label><input type="text" name="phone" value="<%= me.getPhone() %>" required></div>
        </div>
        <div class="field" style="margin-top:14px">
          <label>이메일</label><input type="email" name="email" value="<%= me.getEmail() == null ? "" : me.getEmail() %>">
        </div>
        <div class="field" style="margin-top:14px">
          <label>주소</label>
          <input type="text" readonly style="background:#f6f9f8"
                 value="<%= me.getAddr1() == null ? "" : me.getAddr1() %>">
          <input type="text" name="addr2" style="margin-top:8px"
                 value="<%= me.getAddr2() == null ? "" : me.getAddr2() %>">
        </div>
        <button type="submit" class="btn btn-primary" style="margin-top:18px">저장</button>
      </form>
    </div>

    <div class="form-sec">
      <h2>비밀번호 바꾸기</h2>
      <form method="post" action="<%=request.getContextPath()%>/member/passwdProc.jsp">
        <div class="field"><label>지금 비밀번호</label><input type="password" name="oldpw"></div>
        <div class="rw" style="margin-top:14px">
          <div class="field"><label>새 비밀번호</label><input type="password" name="newpw"></div>
          <div class="field"><label>새 비밀번호 확인</label><input type="password" name="newpw2"></div>
        </div>
        <button type="submit" class="btn btn-primary" style="margin-top:18px">바꾸기</button>
      </form>
    </div>

    <div class="form-sec">
      <h2>회원 탈퇴</h2>
      <p class="sh">진행 중인 매칭이나 반납하지 않은 물품이 있으면 탈퇴하실 수 없습니다.</p>
      <%-- 링크 한 번으로 탈퇴되면 안 되므로 비밀번호를 받는다 --%>
      <form method="post" action="<%=request.getContextPath()%>/member/leaveProc.jsp"
            onsubmit="return confirm('정말 탈퇴하시겠습니까? 되돌릴 수 없습니다.')">
        <div class="field" style="max-width:280px">
          <label>비밀번호를 한 번 더 적어 주세요</label>
          <input type="password" name="passwd" required>
        </div>
        <button type="submit" class="btn btn-ghost" style="color:var(--danger);margin-top:12px">탈퇴하기</button>
      </form>
    </div>

  <% } else if ("rental".equals(tab)) { %>
    <div class="mrow">
      <span class="badge b-mint">대여 중</span>
      <span class="t"><b>수동 휠체어 · 해운대복지용구센터</b>
        <small>2026-09-01 ~ 10-01 &nbsp;|&nbsp; 방문 수령 &nbsp;|&nbsp; 대여료 30,000원 + 보증금 50,000원<br>
        반납까지 8일 남았습니다</small></span>
      <span class="a">
        <a class="btn btn-ghost btn-sm" href="<%=request.getContextPath()%>/share/extendProc.jsp?rental_no=102">연장</a>
        <a class="btn btn-primary btn-sm" href="<%=request.getContextPath()%>/share/agencyDetail.jsp?agency_no=1">기관 보기</a>
      </span>
    </div>
    <div class="mrow">
      <span class="badge b-yellow">승인 대기</span>
      <span class="t"><b>전동 침대 · 수영복지용구</b>
        <small>2026-10-01 부터 3개월 &nbsp;|&nbsp; 배송 &nbsp;|&nbsp; 설치 문의 남김</small></span>
      <span class="a">
        <a class="btn btn-ghost btn-sm" href="<%=request.getContextPath()%>/share/rentalProc.jsp?rental_no=107&act=cancel">신청 취소</a>
      </span>
    </div>
    <div class="mrow">
      <span class="badge b-gray">반납 완료</span>
      <span class="t"><b>보행 보조기 · 해운대복지용구센터</b>
        <small>2026-06-01 ~ 07-01 &nbsp;|&nbsp; 보증금 돌려받음</small></span>
      <span class="a">
        <a class="btn btn-ghost btn-sm" href="<%=request.getContextPath()%>/share/review.jsp?rental_no=88">후기 쓰기</a>
      </span>
    </div>

  <% } else if ("post".equals(tab)) { %>
    <div class="mrow">
      <span class="badge b-mint">질문</span>
      <span class="t"><b>야간에만 돌봐 주실 분을 구할 수 있을까요</b>
        <small>2026-09-22 &nbsp;|&nbsp; 조회 47 &nbsp;|&nbsp; 답변 0 &nbsp;|&nbsp; 도움됨 1</small></span>
      <span class="a">
        <a class="btn btn-ghost btn-sm" href="<%=request.getContextPath()%>/community/write.jsp?board_no=227">고치기</a>
        <a class="btn btn-primary btn-sm" href="<%=request.getContextPath()%>/community/read.jsp?board_no=227">보기</a>
      </span>
    </div>
    <div class="mrow">
      <span class="badge b-gray">물품 후기</span>
      <span class="t"><b>휠체어 빌릴 때 폭을 꼭 재 보세요</b>
        <small>2026-09-21 &nbsp;|&nbsp; 조회 412 &nbsp;|&nbsp; 답변 12 &nbsp;|&nbsp; 도움됨 35</small></span>
      <span class="a">
        <a class="btn btn-ghost btn-sm" href="<%=request.getContextPath()%>/community/write.jsp?board_no=226">고치기</a>
        <a class="btn btn-primary btn-sm" href="<%=request.getContextPath()%>/community/read.jsp?board_no=226">보기</a>
      </span>
    </div>

  <% } else if ("match".equals(tab)) { %>
    <div class="mrow">
      <span class="badge b-mint">진행 중</span>
      <span class="t"><b>김영순 돌보미 · 어머니 주간 돌봄</b>
        <small>월 · 수 · 금 &nbsp;09:00 ~ 14:00 &nbsp;|&nbsp; 2026-10-01 ~ 12-31 &nbsp;|&nbsp; 시간당 15,000원</small></span>
      <span class="a">
        <a class="btn btn-ghost btn-sm" href="<%=request.getContextPath()%>/care/chat.jsp?link_no=52">대화</a>
        <a class="btn btn-primary btn-sm" href="<%=request.getContextPath()%>/care/matchDetail.jsp?link_no=52">상세</a>
      </span>
    </div>
    <div class="mrow">
      <span class="badge b-yellow">문의 중</span>
      <span class="t"><b>박○○ 돌보미 · 아버지 병원 동행</b>
        <small>화 · 목 &nbsp;13:00 ~ 17:00 &nbsp;|&nbsp; 어제 문의함</small></span>
      <span class="a">
        <a class="btn btn-primary btn-sm" href="<%=request.getContextPath()%>/care/chat.jsp?link_no=58">대화</a>
      </span>
    </div>

  <% } else { %>
    <%-- 기본 : 내 요청서 --%>
    <% if (reqs.size() == 0) { %>
      <div class="mrow" style="display:block;text-align:center;color:var(--sub);padding:44px 20px">
        아직 쓰신 요청서가 없습니다.<br>
        요청서를 쓰시면 조건에 맞는 돌보미를 점수 순으로 찾아 드립니다.
      </div>
    <% } else {
         for (int i = 0; i < reqs.size(); i++) {
             CareRequestBean q = reqs.get(i);

             /* 상태 표시 — 색과 글자를 함께 정한다 */
             String st = q.getStatus();
             String stCls = "b-gray", stTxt = "끝남";
             if      ("RECRUIT".equals(st)) { stCls = "b-mint";   stTxt = "모집 중"; }
             else if ("MATCHED".equals(st)) { stCls = "b-yellow"; stTxt = "매칭됨"; }
             else if ("DONE".equals(st))    { stCls = "b-gray";   stTxt = "돌봄 완료"; }
             else if ("CANCELED".equals(st)){ stCls = "b-gray";   stTxt = "취소함"; }
             else if ("EXPIRED".equals(st)) { stCls = "b-gray";   stTxt = "기간 지남"; }

             /* 요일 비트를 한글로 */
             String[] DAY_NAME = { "월", "화", "수", "목", "금", "토", "일" };
             StringBuffer sbDay = new StringBuffer();
             if (q.getDayBit() != null) {
                 for (int d = 0; d < q.getDayBit().length() && d < 7; d++) {
                     if (q.getDayBit().charAt(d) == '1') {
                         if (sbDay.length() > 0) sbDay.append(" · ");
                         sbDay.append(DAY_NAME[d]);
                     }
                 }
             }
    %>
    <div class="mrow">
      <span class="badge <%= stCls %>"><%= stTxt %></span>
      <span class="t">
        <b><%
           String tt = q.getTargetType();
           if      ("SENIOR".equals(tt))   out.print("어르신");
           else if ("DISABLED".equals(tt)) out.print("장애인");
           else if ("INFANT".equals(tt))   out.print("아이");
           else out.print(q.getTargetEtc() == null ? "기타" : q.getTargetEtc());
           out.print(" 돌봄 · " + q.getGu());
         %></b>
        <small>
          <%= sbDay.length() == 0 ? "요일 지정 없음" : sbDay.toString() %>
          &nbsp;<%= q.getStartTime() == null ? ""
                  : q.getStartTime().substring(0, 5) + " ~ " + q.getEndTime().substring(0, 5) %>
          &nbsp;|&nbsp; <%= q.getStartDate() %>
          <%= "ONEDAY".equals(q.getCareType()) ? "하루" : "부터 정기" %>
          &nbsp;|&nbsp; <%= q.getPay() > 0 ? String.format("%,d", q.getPay()) + "원" : "협의" %>
        </small>
      </span>
      <span class="a">
        <%-- 모집 중일 때만 고칠 수 있다. 매칭된 뒤에 조건이 바뀌면 안 된다. --%>
        <% if ("RECRUIT".equals(st)) { %>
        <a class="btn btn-ghost btn-sm"
           href="<%=request.getContextPath()%>/care/requestForm.jsp?request_no=<%= q.getRequestNo() %>">고치기</a>
        <a class="btn btn-primary btn-sm"
           href="<%=request.getContextPath()%>/care/recommend.jsp?request_no=<%= q.getRequestNo() %>">추천 보기</a>
        <% } else if ("MATCHED".equals(st)) { %>
        <a class="btn btn-primary btn-sm"
           href="<%=request.getContextPath()%>/care/matchDetail.jsp?request_no=<%= q.getRequestNo() %>">매칭 보기</a>
        <% } %>
      </span>
    </div>
    <%   }
       } %>
    <div style="display:flex;justify-content:flex-end;margin-top:16px">
      <a class="btn btn-primary" href="<%=request.getContextPath()%>/care/requestForm.jsp">새 요청서 쓰기</a>
    </div>
  <% } %>

  </div>
</main>

<%@ include file="/inc/bottom.jsp" %>
