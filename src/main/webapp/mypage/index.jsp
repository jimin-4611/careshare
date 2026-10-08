<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.common.*" %>
<%@ page import="careshare.care.*" %>
<%@ page import="careshare.share.*" %>
<%@ page import="careshare.community.*" %>
<%!
	/* 화면에 찍기 전에 HTML 특수문자를 바꾼다. 다른 회원·기관이 적은 글자로 스크립트가 실행되지 않게 (10월 6일 추가) */
	static String h(String v) {
		if (v == null) return "";
		return v.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;").replace("'", "&#39;");
	}
	/* "22:00:00","06:00:00" → "22:00 ~ 06:00 (익일)". 끝이 시작보다 이르면 다음 날이다 (기능설계서 3.3) */
	static String timeRange(String st, String et) {
		if (st == null || et == null || st.length() < 5 || et.length() < 5) return "";
		String s = st.substring(0, 5), e = et.substring(0, 5);
		return s + " ~ " + e + (e.compareTo(s) < 0 ? " (익일)" : "");
	}
	/* 기간 — 하루는 그날만, 정기·기타는 시작일 ~ 종료일과 형태 이름 */
	static String periodText(String type, String typeEtc, String start, String end) {
		if ("ONEDAY".equals(type)) return start + " 하루";
		String name = "REGULAR".equals(type) ? "정기"
		            : (typeEtc == null || "".equals(typeEtc.trim()) ? "기타" : h(typeEtc));
		return start + (end == null || "".equals(end) ? " 부터" : " ~ " + end) + " · " + name;
	}
%>
<%
/* 화면 22 · 마이페이지 (보호자)   담당 : 케어 ① (팀장)
   기능 : MYP-01 ~ MYP-05, MYP-08, MYP-09, MYP-11, MEM-05 ~ MEM-07, MAT-03
   테이블 : member, member_option, care_request, care_link, rental, return_alert, board
   ── 돌보미는 화면 9-1, 기관은 화면 14 를 쓴다. 이 화면은 보호자와 공통 회원 정보용이다.
   ── 칸(tab)마다 필요한 것만 DB 에서 읽는다. 한 번에 전부 읽으면 느려진다. */
request.setAttribute("menu",  "mypage");
request.setAttribute("title", "마이페이지");
if (session.getAttribute("idKey") == null) {
	response.sendRedirect(request.getContextPath() + "/member/login.jsp?url=/mypage/index.jsp");
	return;
}
String myId = (String) session.getAttribute("idKey");
String tab = request.getParameter("tab");
if (tab == null) tab = "request";
MemberMgr  mgr = new MemberMgr();
MemberBean me  = mgr.getMember(myId);

/* DB 가 아직 없거나 세션의 아이디가 DB 에 없으면 me 가 null 이다.
   그대로 두면 아래에서 500 이 나므로 로그인 화면으로 돌려보낸다.
   (devLogin.jsp 로 임시 로그인만 하고 DB 를 안 연 경우가 여기에 해당한다) */
if (me == null) {
	response.sendRedirect(request.getContextPath() + "/member/login.jsp?err=0");
	return;
}

RequestMgr rMgr = new RequestMgr();
MyPageMgr  pMgr = new MyPageMgr();
BoardMgr   bMgr = new BoardMgr();

/* 왼쪽 메뉴 숫자에 쓰므로 요청서는 늘 읽는다 */
Vector<CareRequestBean> reqs = rMgr.listByMember(myId, null);

/* 칸별 자료 */
Vector<CareLinkBean>     links   = new Vector<CareLinkBean>();
Vector<RentalBean>       rentals = new Vector<RentalBean>();
Vector<ReturnAlertBean>  alerts  = new Vector<ReturnAlertBean>();
Vector<BoardBean>        posts   = new Vector<BoardBean>();
Vector<MemberOptionBean> myTarget = new Vector<MemberOptionBean>();
Vector<MemberOptionBean> myTag    = new Vector<MemberOptionBean>();
Vector<TagBean>          sitTags  = new Vector<TagBean>();
int[] act   = new int[5];
int[] trust = new int[4];
/* 내 활동의 작은 칸 — post(쓴 글, 처음) / answer(쓴 답변) / comment(쓴 댓글) (10월 6일 추가) */
String sub = request.getParameter("sub");
if (!"answer".equals(sub) && !"comment".equals(sub)) sub = "post";
Vector<MyReplyBean> replies = new Vector<MyReplyBean>();

if ("match".equals(tab))  links   = pMgr.listMatch(myId);
if ("rental".equals(tab) || "review".equals(tab)) rentals = pMgr.listRental(myId);
if ("alert".equals(tab))  alerts  = pMgr.listAlert(myId);
if ("post".equals(tab)) {
	act = bMgr.getActivity(myId);
	if ("answer".equals(sub))       replies = pMgr.listMyAnswer(myId);
	else if ("comment".equals(sub)) replies = pMgr.listMyComment(myId);
	else                            posts   = bMgr.listByMember(myId);
}
if ("trust".equals(tab))  trust   = pMgr.getTrustCount(myId);
if ("profile".equals(tab)) {
	myTarget = mgr.getOption(myId, "TARGET");
	myTag    = mgr.getOption(myId, "INTEREST_TAG");
	TagMgr tMgr = new TagMgr();
	sitTags  = tMgr.listTag("SITUATION");   // 관심 태그는 상황 태그만 (설계서 6.6, 10월 7일 수정)
}

/* 처리 파일이 보내 주는 결과 */
String msg = request.getParameter("msg");
String msgText = null;
boolean msgOk = true;
if (msg != null) {
	if      ("1".equals(msg))  msgText = "회원 정보를 저장했습니다.";
	else if ("2".equals(msg)) { msgText = "지금 비밀번호가 맞지 않습니다."; msgOk = false; }
	else if ("3".equals(msg)) { msgText = "새 비밀번호 두 칸이 서로 다릅니다."; msgOk = false; }
	else if ("4".equals(msg)) { msgText = "새 비밀번호는 네 자 이상이어야 합니다."; msgOk = false; }
	else if ("5".equals(msg))  msgText = "비밀번호를 바꾸었습니다.";
	else if ("c1".equals(msg)) msgText = "요청서를 취소했습니다. 진행 중이던 문의도 함께 닫혔습니다.";
	else if ("c0".equals(msg)) { msgText = "취소하지 못했습니다. 모집 중인 요청서만 취소할 수 있습니다."; msgOk = false; }
	else if ("e0".equals(msg)) { msgText = "모집 중인 본인의 요청서만 고칠 수 있습니다."; msgOk = false; }
	else if ("e1".equals(msg)) { msgText = "본인이 쓰신 요청서의 추천 결과만 보실 수 있습니다."; msgOk = false; }
	/* 회원 정보 저장이 서버 검사에서 막힌 경우 (updateProc, 10월 6일 추가) */
	else if ("v1".equals(msg)) { msgText = "이름을 적어 주세요. (30자까지)"; msgOk = false; }
	else if ("v2".equals(msg)) { msgText = "전화번호를 숫자와 - 로 적어 주세요. 예 : 010-1234-5678"; msgOk = false; }
	else if ("v3".equals(msg)) { msgText = "이메일 주소를 다시 확인해 주세요."; msgOk = false; }
	else if ("v4".equals(msg)) { msgText = "상세 주소는 100자까지 적을 수 있습니다."; msgOk = false; }
	else if ("v5".equals(msg)) { msgText = "주소 다시 찾기로 부산광역시 안의 주소를 골라 주세요."; msgOk = false; }
	else if ("p1".equals(msg)) msgText = "돌봄 프로필을 저장했습니다. 커뮤니티 홈과 돌보미 추천에 바로 반영됩니다.";
	else if ("p2".equals(msg)) { msgText = "돌봄이 필요한 분을 한 분 이상 골라 주세요."; msgOk = false; }
	else if ("a1".equals(msg)) msgText = "알림 신청을 취소했습니다.";
}

String[] DAY_NAME = { "월", "화", "수", "목", "금", "토", "일" };
%>
<%@ include file="/inc/top.jsp" %>

<style>
/* 돌봄 대상을 하나도 안 골랐을 때 고르는 칸을 주황 테두리로 (10월 8일 추가) */
.choice-grid.bad label > span{border-color:#e0684f;box-shadow:0 0 0 3px rgba(224,104,79,.12)}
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
.mrow .a form{margin:0}
.rw{display:flex;gap:14px}
.rw .field{flex:1}
.nonebox{padding:44px 20px;text-align:center;color:#9ba7a4;font-size:15px;background:#fff;
  border:1px solid var(--line);border-radius:var(--r-lg);line-height:1.8}
.msgbox{border-radius:var(--r-sm);padding:12px 16px;font-size:14px;margin-bottom:14px}
.msgbox.ok{background:var(--mint-soft);color:var(--mint-dark);border:1px solid #9ed9cf}
.msgbox.no{background:#fdf1ee;color:#a8512e;border:1px solid #f1cdc0}
.stat{display:flex;gap:12px;margin-bottom:16px}
.stat div{flex:1;background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);padding:16px;text-align:center}
.stat b{display:block;font-size:22px;color:var(--mint-dark);font-weight:800}
.stat small{font-size:12px;color:var(--sub)}
.why{width:100%;border-collapse:collapse;font-size:13px;margin-top:6px}
.why th,.why td{border-bottom:1px solid #f0f4f3;padding:10px 8px;text-align:left}
.why th{color:var(--sub);font-weight:600}
.why tr.on td{background:var(--mint-soft);font-weight:700}
.alarm-list label{display:inline-flex;gap:6px;align-items:center;margin:0 14px 8px 0;font-size:14px}
</style>

<%
/* ★ 화면 안내 문구는 DB(site_text)에서 읽는다 (10월 7일 수정, 돌봄 찾기 홈과 같은 방식).
     관리자로 들어오면 오른쪽 아래 "문구 고치기" 로 화면에서 바로 고친다 (inc/bottom.jsp).
     메뉴 이름·입력칸 이름·버튼·상태 이름·처리 결과 메시지·등급 기준표는 코드에 둔다. */
PageText pageTxt = new PageText("mypage", "ADMIN".equals(session.getAttribute("typeKey")));
%>
<section class="page-head">
  <div class="page-head-inner"><h1><%= pageTxt.text("mypage.head.title") %></h1><p><%= pageTxt.text("mypage.head.desc") %></p></div>
</section>

<main>
  <div class="side">
    <div class="me">
      <%-- 이름이 비어 있는 옛 자료가 있어도 화면이 멈추지 않게 (10월 6일 수정) --%>
      <div class="av"><%= me.getName() == null || me.getName().length() == 0 ? "?" : h(me.getName().substring(0, 1)) %></div>
      <h3><%= h(me.getName()) %>
<% if ("EXCELLENT".equals(me.getMatchGrade()) || "EXCELLENT".equals(me.getRentGrade())) { %>
        <span class="badge b-mint" style="font-size:11px;vertical-align:middle">우수</span>
<% } %></h3>
      <div class="sub2"><%
           String mt = me.getMemberType();
           if ("CAREGIVER".equals(mt))   out.print("돌보미");
           else if ("AGENCY".equals(mt)) out.print("기관");
           else if ("ADMIN".equals(mt))  out.print("관리자");
           else                          out.print("보호자");
           if (me.getGu() != null && !"".equals(me.getGu())) out.print(" · " + me.getGu());
         %></div>
         <%-- 돌보미는 화면 9-1 에서 받은 문의·진행 중 매칭·내 공고·받은 후기를 본다.
              이 화면(22)은 돌보미도 그대로 쓴다. 회원 정보·대여 내역·신뢰 등급이 여기 있다. --%>
     <% if ("CAREGIVER".equals(me.getMemberType())) { %>
      <a class="btn btn-ghost btn-sm" style="width:100%" href="<%=request.getContextPath()%>/care/caregiverMypage.jsp">돌보미 활동 보기</a>
	<% } else { %>
      <a class="btn btn-ghost btn-sm" style="width:100%" href="?tab=profile">돌봄 프로필 정하기</a>
	<% } %>
    </div>
    <div class="snav">
      <a class="<%= "request".equals(tab)?"on":"" %>" href="?tab=request">내 요청서 <b><%= reqs.size() %></b></a>
      <a class="<%= "match".equals(tab)?"on":"" %>"   href="?tab=match">문의·매칭 내역</a>
      <a class="<%= "rental".equals(tab)?"on":"" %>"  href="?tab=rental">대여 내역</a>
      <a class="<%= "review".equals(tab)?"on":"" %>"  href="?tab=review">후기 쓸 것</a>
      <a class="<%= "alert".equals(tab)?"on":"" %>"   href="?tab=alert">반납 알림 신청</a>
      <a class="<%= "post".equals(tab)?"on":"" %>"    href="?tab=post">내 활동</a>
      <a class="<%= "profile".equals(tab)?"on":"" %>" href="?tab=profile">돌봄 프로필</a>
      <a class="<%= "trust".equals(tab)?"on":"" %>"   href="?tab=trust">신뢰 등급</a>
      <a class="<%= "info".equals(tab)?"on":"" %>"    href="?tab=info">회원 정보</a>
    </div>
  </div>

  <div class="body">
<% if (msgText != null) { %>
    <div class="msgbox <%= msgOk ? "ok" : "no" %>"><%= msgText %></div>
<% } %>

  <% if ("info".equals(tab)) { %>
    <%-- ═══ 회원 정보 (MEM-05) ═══ --%>
    <div class="form-sec">
      <h2><%= pageTxt.text("mypage.info.title") %></h2>
      <p class="sh"><%= pageTxt.text("mypage.info.desc") %></p>
      <%-- novalidate : 브라우저 기본 말풍선 대신 공통 토스트로 알려 준다 (아래 checkInfo, 10월 6일 수정) --%>
      <form method="post" action="<%=request.getContextPath()%>/member/updateProc.jsp" novalidate onsubmit="return checkInfo(this)">
        <div class="rw">
          <div class="field"><label>아이디</label>
            <input type="text" value="<%= h(me.getMemberId()) %>" readonly style="background:#f6f9f8"></div>
          <div class="field"><label>회원 유형</label>
            <input type="text" readonly style="background:#f6f9f8" value="<%
              if      ("CAREGIVER".equals(me.getMemberType())) out.print("돌보미");
              else if ("AGENCY".equals(me.getMemberType()))    out.print("기관");
              else if ("ADMIN".equals(me.getMemberType()))     out.print("관리자");
              else                                             out.print("보호자");
            %>"></div>
        </div>
        <div class="rw" style="margin-top:14px">
          <div class="field"><label>이름</label><input type="text" name="name" value="<%= h(me.getName()) %>" required></div>
          <div class="field"><label>전화번호</label><input type="text" name="phone" value="<%= h(me.getPhone()) %>" required></div>
        </div>
        <div class="field" style="margin-top:14px">
          <label>이메일</label><input type="email" name="email" value="<%= h(me.getEmail()) %>">
        </div>
        <div class="field" style="margin-top:14px">
          <label>주소</label>
          <%-- 주소 다시 찾기 (MEM-05, 10월 6일 추가). 가입 화면과 같은 주소 찾기 창을 쓴다.
               고르면 setZip 이 아래 두 숨은 칸을 채운다. 비어 있으면 updateProc 가 주소를 그대로 둔다 --%>
          <div style="display:flex;gap:8px">
            <input type="text" id="addr1View" readonly style="background:#f6f9f8;flex:1"
                   value="<%= h(me.getAddr1()) %>">
            <button type="button" class="btn btn-ghost" style="flex:none" onclick="openZip()">주소 다시 찾기</button>
          </div>
          <input type="hidden" name="zipcode" id="zip" value="">
          <input type="hidden" name="addr1"   id="addr1" value="">
          <input type="text" name="addr2" id="addr2" maxlength="100" style="margin-top:8px"
                 placeholder="상세 주소 (동·호수)" value="<%= h(me.getAddr2()) %>">
          <p id="zipNote" style="display:none;margin:8px 0 0;font-size:12px;color:var(--mint-dark)">
            <%= pageTxt.text("mypage.info.zip.note") %></p>
        </div>
        <%-- 등급 보유 여부 (MEM-05). 용품 찾기에서 급여 적용 기관을 먼저 보여 주는 데 쓴다 (SCH-04).
             설계서가 "동의 시에만 저장" 이라고 해서 안내 문구를 같이 둔다 --%>
        <div class="field" style="margin-top:14px">
          <label>장기요양등급</label>
          <label style="display:flex;align-items:center;gap:8px;font-weight:400;font-size:14px">
            <input type="checkbox" name="care_grade_yn" value="Y"
                   <%= "Y".equals(me.getCareGradeYn()) ? "checked" : "" %>>
            장기요양등급을 받으셨습니다
          </label>
          <p style="margin:8px 0 0;font-size:12px;color:#8a9694">
            <%= pageTxt.text("mypage.info.grade.note") %></p>
        </div>
        <button type="submit" class="btn btn-primary" style="margin-top:18px">저장</button>
      </form>
    </div>

    <div class="form-sec">
      <h2><%= pageTxt.text("mypage.pw.title") %></h2>
      <form method="post" action="<%=request.getContextPath()%>/member/passwdProc.jsp" novalidate onsubmit="return checkPw(this)">
        <div class="field"><label>지금 비밀번호</label><input type="password" name="oldpw"></div>
        <div class="rw" style="margin-top:14px">
          <div class="field"><label>새 비밀번호</label><input type="password" name="newpw"></div>
          <div class="field"><label>새 비밀번호 확인</label><input type="password" name="newpw2"></div>
        </div>
        <button type="submit" class="btn btn-primary" style="margin-top:18px">바꾸기</button>
      </form>
    </div>

    <script>
    /* 보내기 전에 본다. 걸린 칸 하나만 공통 토스트와 칸 테두리로 알려 준다 (10월 6일 추가)
       서버(updateProc · passwdProc)도 같은 규칙으로 한 번 더 본다 */
    function checkInfo(f){
      if (!f.elements['name'].value.trim())                          return warnField(f.elements['name'], '이름을 적어 주세요.');
      if (!/^[0-9-]{9,20}$/.test(f.elements['phone'].value.trim()))  return warnField(f.elements['phone'], '전화번호를 숫자와 - 로 적어 주세요. 예 : 010-1234-5678');
      if (f.elements['email'].value.trim() && f.elements['email'].value.indexOf('@') < 1) return warnField(f.elements['email'], '이메일 주소를 다시 확인해 주세요.');
      return true;
    }
    /* 주소 찾기 창 (member/zipcode.jsp). 고른 줄을 setZip 으로 돌려준다 — 가입 화면과 같다 */
    function openZip(){
      window.open('<%=request.getContextPath()%>/member/zipcode.jsp', 'zip',
                  'width=520,height=560,scrollbars=yes');
    }
    function setZip(zip, addr){
      document.getElementById('zip').value       = zip;
      document.getElementById('addr1').value     = addr;
      document.getElementById('addr1View').value = addr;
      document.getElementById('addr2').value     = '';       // 예전 상세 주소는 새 주소와 맞지 않는다
      document.getElementById('zipNote').style.display = 'block';
      document.getElementById('addr2').focus();
    }
    function checkPw(f){
      if (!f.oldpw.value)                 return warnField(f.oldpw,  '지금 비밀번호를 적어 주세요.');
      if (f.newpw.value.length < 4)       return warnField(f.newpw,  '새 비밀번호는 네 자 이상이어야 합니다.');
      if (f.newpw.value !== f.newpw2.value) return warnField(f.newpw2, '새 비밀번호 두 칸이 서로 다릅니다.');
      return true;
    }
    </script>

    <div class="form-sec">
      <h2><%= pageTxt.text("mypage.leave.title") %></h2>
      <p class="sh"><%= pageTxt.text("mypage.leave.desc") %></p>
      <a class="btn btn-ghost" style="color:var(--danger)" href="<%=request.getContextPath()%>/member/leave.jsp">탈퇴</a>
    </div>

  <% } else if ("profile".equals(tab)) { %>
    <%-- ═══ 돌봄 프로필 (MEM-06) · 관심 태그 (MYP-08) ═══ --%>
<%
     /* 지금 저장된 값을 확인용 집합으로 모은다 */
     HashSet<String> tSet = new HashSet<String>();
     String tEtc = "";
     for (int i = 0; i < myTarget.size(); i++) {
         tSet.add(myTarget.get(i).getCodeValue());
         if (myTarget.get(i).getEtcText() != null) tEtc = myTarget.get(i).getEtcText();
     }
     HashSet<String> gSet = new HashSet<String>();
     HashSet<String> aSet = new HashSet<String>();
     for (int i = 0; i < myTag.size(); i++) {
         gSet.add(myTag.get(i).getTagCode());
         if ("Y".equals(myTag.get(i).getAlarmYn())) aSet.add(myTag.get(i).getTagCode());
     }
     String[] GU = { "해운대구", "수영구", "남구", "동래구", "부산진구", "연제구", "금정구", "북구",
                     "사상구", "사하구", "강서구", "영도구", "중구", "동구", "서구", "기장군" };
%>
    <form method="post" action="<%=request.getContextPath()%>/member/profileProc.jsp" id="pf">
    <div class="form-sec">
      <h2><%= pageTxt.text("mypage.profile.target.title") %></h2>
      <p class="sh"><%= pageTxt.text("mypage.profile.target.desc") %></p>
      <div class="choice-grid">
        <label><input type="checkbox" name="target" value="SENIOR"<%= tSet.contains("SENIOR") ? " checked" : "" %>><span>어르신</span></label>
        <label><input type="checkbox" name="target" value="DISABLED"<%= tSet.contains("DISABLED") ? " checked" : "" %>><span>장애가 있는 가족</span></label>
        <label><input type="checkbox" name="target" value="INFANT"<%= tSet.contains("INFANT") ? " checked" : "" %>><span>영유아·아동</span></label>
        <label><input type="checkbox" name="target" value="ETC" id="tgEtc"<%= tSet.contains("ETC") ? " checked" : "" %>><span>그 밖</span></label>
      </div>
      <div class="field" id="tgEtcWrap" style="margin-top:12px;display:<%= tSet.contains("ETC") ? "block" : "none" %>">
        <input type="text" name="target_etc" maxlength="50" value="<%= h(tEtc) %>" placeholder="어떤 분인지 적어 주세요">
      </div>
    </div>

    <div class="form-sec">
      <h2><%= pageTxt.text("mypage.profile.gu.title") %></h2>
      <p class="sh"><%= pageTxt.text("mypage.profile.gu.desc") %></p>
      <div class="field" style="max-width:280px">
        <select name="gu">
<% for (int i = 0; i < GU.length; i++) { %>
          <option<%= GU[i].equals(me.getGu()) ? " selected" : "" %>><%= GU[i] %></option>
<% } %>
        </select>
      </div>
    </div>

    <div class="form-sec">
      <h2><%= pageTxt.text("mypage.profile.tag.title") %> <small style="font-size:13px;color:var(--sub);font-weight:400">최대 3개</small></h2>
      <p class="sh"><%= pageTxt.text("mypage.profile.tag.desc") %></p>
      <label style="font-size:13px;color:var(--sub)">상황 태그</label>
      <div class="choice-grid" style="margin:8px 0 14px">
<% HashSet<String> sitSet = new HashSet<String>();
   for (int i = 0; i < sitTags.size(); i++) { TagBean t = sitTags.get(i); sitSet.add(t.getTagCode()); %>
        <label><input type="checkbox" name="tag" class="itag" value="<%= t.getTagCode() %>" data-name="<%= h(t.getTagName()) %>"<%= gSet.contains(t.getTagCode()) ? " checked" : "" %>><span><%= h(t.getTagName()) %></span></label>
<% }
   /* 관리자가 미사용으로 바꾼 태그라도 이미 고른 것은 그대로 보이고 지켜진다. 빼면 다시 고를 수 없다 (10월 7일 추가) */
   for (int i = 0; i < myTag.size(); i++) { MemberOptionBean o = myTag.get(i);
     if (sitSet.contains(o.getTagCode())) continue;
     String oName = o.getTagName() == null ? o.getTagCode() : o.getTagName(); %>
        <label><input type="checkbox" name="tag" class="itag" value="<%= h(o.getTagCode()) %>" data-name="<%= h(oName) %>" checked><span><%= h(oName) %> (사용 중지)</span></label>
<% } %>
      </div>
      <label style="font-size:13px;color:var(--sub)"><%= pageTxt.text("mypage.profile.alarm.label") %></label>
      <div class="alarm-list" id="alarmList" style="margin-top:8px"></div>
    </div>

    <button type="submit" class="btn btn-primary">돌봄 프로필 저장</button>
    </form>

    <script>
    /* 알림을 켜 둔 태그 — 처음 그릴 때만 쓴다 */
    var ALARM_ON = {<% for (String a : aSet) { %>'<%= a %>':1,<% } %>};

    /* 그 밖을 고르면 직접 적는 칸을 연다 */
    document.getElementById('tgEtc').addEventListener('change', function(){
      document.getElementById('tgEtcWrap').style.display = this.checked ? 'block' : 'none';
    });

    /* 관심 태그는 세 개까지. 넘으면 방금 누른 것을 되돌린다 */
    var itags = document.querySelectorAll('.itag');
    function drawAlarm(){
      var box = document.getElementById('alarmList');
      /* 다시 그리기 전에 지금 켜고 끈 상태를 기억해 둔다. 그래야 태그를 하나 더 골라도
         방금 바꾼 알림 설정이 처음 값으로 돌아가지 않는다. */
      box.querySelectorAll('input[name=tag_alarm]').forEach(function(a){
        ALARM_ON[a.value] = a.checked ? 1 : 0;
        document.querySelector('.itag[value="' + a.value + '"]').dataset.drawn = '1';
      });
      var html = '';
      itags.forEach(function(c){
        if (!c.checked) return;
        /* 새로 고른 태그는 알림을 켠 채로 시작한다 */
        var on = (ALARM_ON[c.value] === 1 || !c.dataset.drawn);
        html += '<label><input type="checkbox" name="tag_alarm" value="' + c.value + '"'
              + (on ? ' checked' : '') + '> ' + c.dataset.name + '</label>';
      });
      box.innerHTML = html || '<span style="font-size:13px;color:#9ba7a4">고른 관심 태그가 없습니다.</span>';
    }
    itags.forEach(function(c){
      if (c.checked) c.dataset.drawn = '1';
      c.addEventListener('change', function(){
        var n = document.querySelectorAll('.itag:checked').length;
        if (n > 3) { this.checked = false; alert('관심 태그는 세 개까지 고르실 수 있습니다.'); return; }
        drawAlarm();
      });
    });
    drawAlarm();
<% if ("USER".equals(session.getAttribute("typeKey"))) { %>
    /* 보호자는 돌봄이 필요한 분을 한 분 이상 고른다 (회원가입과 같은 규칙, 10월 8일 추가). 서버(profileProc)도 같은 것을 본다 */
    document.getElementById('pf').addEventListener('submit', function(e){
      if (document.querySelector('#pf input[name=target]:checked')) return;
      e.preventDefault();
      var grid = document.querySelector('#pf input[name=target]').closest('.choice-grid');
      grid.classList.add('bad');
      grid.addEventListener('change', function(){ grid.classList.remove('bad'); }, { once: true });
      grid.scrollIntoView({ block: 'center' });
      toast('돌봄이 필요한 분을 한 분 이상 골라 주세요.', true);
    });
<% } %>
    </script>

  <% } else if ("trust".equals(tab)) { %>
    <%-- ═══ 신뢰 등급 (MYP-11) — 기준은 기능 설계서 5.2 ═══ --%>
<%
     String rg = me.getRentGrade(), mg = me.getMatchGrade();
     String[] G_CODE = { "EXCELLENT", "NORMAL", "CAUTION", "LIMITED" };
     String[] G_NAME = { "우수", "일반", "주의", "제한" };
     String[] G_RENT = { "기한 내 반납 5회 이상, 최근 연체 없음", "기본 등급", "연체 1~2회", "연체 3회 이상 또는 장기 연체" };
     String[] G_MAT  = { "매칭 완료 5회 이상, 확정 후 취소 없음", "기본 등급", "확정 후 일방적 취소 1~2회", "확정 후 취소 3회 이상 또는 불이행 신고 확인" };
     String rgName = "일반", mgName = "일반";
     for (int i = 0; i < 4; i++) {
         if (G_CODE[i].equals(rg)) rgName = G_NAME[i];
         if (G_CODE[i].equals(mg)) mgName = G_NAME[i];
     }
%>
    <div class="stat">
      <div><b><%= rgName %></b><small>대여 신뢰 등급</small></div>
      <div><b><%= mgName %></b><small>매칭 신뢰 등급</small></div>
    </div>

    <div class="form-sec">
      <h2><%= pageTxt.text("mypage.trust.rent.title") %></h2>
      <p class="sh">기한 안에 반납 <b><%= trust[0] %></b>회 &nbsp;·&nbsp; 연체 <b><%= trust[1] %></b>회</p>
      <table class="why">
        <tr><th style="width:90px">등급</th><th>기준</th></tr>
<% for (int i = 0; i < 4; i++) { %>
        <tr class="<%= G_CODE[i].equals(rg) ? "on" : "" %>"><td><%= G_NAME[i] %></td><td><%= G_RENT[i] %></td></tr>
<% } %>
      </table>
    </div>

    <div class="form-sec">
      <h2><%= pageTxt.text("mypage.trust.match.title") %></h2>
      <p class="sh">매칭 완료 <b><%= trust[2] %></b>회 &nbsp;·&nbsp; 확정 뒤 취소 <b><%= trust[3] %></b>회</p>
      <table class="why">
        <tr><th style="width:90px">등급</th><th>기준</th></tr>
<% for (int i = 0; i < 4; i++) { %>
        <tr class="<%= G_CODE[i].equals(mg) ? "on" : "" %>"><td><%= G_NAME[i] %></td><td><%= G_MAT[i] %></td></tr>
<% } %>
      </table>
      <p class="sh" style="margin:14px 0 0"><%= pageTxt.text("mypage.trust.note") %></p>
    </div>

  <% } else if ("rental".equals(tab)) { %>
    <%-- ═══ 대여 내역 (MYP-01) · 거절 사유 (MYP-02) ═══ --%>
<%   if (rentals.size() == 0) { %>
    <div class="nonebox"><%= pageTxt.text("mypage.rental.none") %><br>
      <a href="<%=request.getContextPath()%>/share/search.jsp" style="color:var(--mint-dark)">용품 찾으러 가기</a></div>
<%   }
     java.time.LocalDate today = java.time.LocalDate.now();
     for (int i = 0; i < rentals.size(); i++) {
         RentalBean r = rentals.get(i);
         String st = r.getStatus();
         String cls = "b-gray", txt = st;
         if      ("REQUESTED".equals(st)) { cls = "b-yellow"; txt = "승인 대기"; }
         else if ("APPROVED".equals(st))  { cls = "b-mint";   txt = "수령 대기"; }
         else if ("RENTED".equals(st))    { cls = "b-mint";   txt = "대여 중"; }
         else if ("OVERDUE".equals(st))   { cls = "b-danger"; txt = "연체"; }
         else if ("RETURNED".equals(st))  { cls = "b-gray";   txt = "반납 완료"; }
         else if ("REJECTED".equals(st))  { cls = "b-danger"; txt = "거절됨"; }
         else if ("CANCELED".equals(st))  { cls = "b-gray";   txt = "취소함"; }

         String start = r.getStartDate() == null ? "" : r.getStartDate().substring(0, 10);
         String due   = r.getDueDate()   == null ? "" : r.getDueDate().substring(0, 10);
         String left  = "";
         if (("RENTED".equals(st) || "OVERDUE".equals(st)) && due.length() == 10) {
             long d = java.time.temporal.ChronoUnit.DAYS.between(today, java.time.LocalDate.parse(due));
             left = d >= 0 ? "반납까지 " + d + "일 남았습니다" : "반납일이 " + (-d) + "일 지났습니다";
         }
%>
    <div class="mrow">
      <span class="badge <%= cls %>"><%= txt %></span>
      <span class="t"><b><%= h(r.getItemName()) %> · <%= h(r.getAgencyName()) %></b>
        <small><%= start %> ~ <%= due %> (<%= r.getPeriodDays() %>일)
          &nbsp;|&nbsp; 월 대여료 <%= String.format("%,d", r.getRentFee()) %>원
<%       if (left.length() > 0) { %><br><%= left %><% } %>
<%       if ("REJECTED".equals(st) && r.getRejectReason() != null) { %><br>거절 사유 : <%= h(r.getRejectReason()) %><% } %>
        </small></span>
      <span class="a">
<%       if ("REQUESTED".equals(st)) { %>
        <a class="btn btn-ghost btn-sm" href="<%=request.getContextPath()%>/share/rentalProc.jsp?rental_no=<%= r.getRentalNo() %>&act=cancel"
           onclick="return confirm('대여 신청을 취소하시겠습니까?')">신청 취소</a>
<%       } else if ("RENTED".equals(st)) { %>
        <a class="btn btn-ghost btn-sm" href="<%=request.getContextPath()%>/share/extendForm.jsp?rental_no=<%= r.getRentalNo() %>">연장</a>
<%       } else if ("RETURNED".equals(st) && r.getReviewCount() == 0) { %>
        <a class="btn btn-ghost btn-sm" href="<%=request.getContextPath()%>/community/write.jsp?rental_no=<%= r.getRentalNo() %>">후기 쓰기</a>
<%       } %>
        <a class="btn btn-primary btn-sm" href="<%=request.getContextPath()%>/share/agencyDetail.jsp?agency_no=<%= r.getAgencyNo() %>">기관 보기</a>
      </span>
    </div>
<%   } %>

  <% } else if ("review".equals(tab)) { %>
    <%-- ═══ 후기 쓸 것 (MYP-03) — 반납이나 돌봄이 끝났는데 후기를 안 쓴 것 ═══ --%>
<%
     int waitCnt = 0;
     for (int i = 0; i < reqs.size(); i++) {
         CareRequestBean q = reqs.get(i);
         if (!"DONE".equals(q.getStatus()) || q.getRating() > 0) continue;
         waitCnt++;
%>
    <div class="mrow">
      <span class="badge b-yellow">돌봄 후기</span>
      <span class="t"><b>돌봄이 끝났습니다 · <%= h(q.getGu()) %></b>
        <small>시작 <%= q.getStartDate() %><%= q.getDoneDate() == null ? "" : " &nbsp;|&nbsp; 완료 " + q.getDoneDate().substring(0, 10) %></small></span>
      <span class="a">
        <a class="btn btn-primary btn-sm" href="<%=request.getContextPath()%>/care/matchDetail.jsp?request_no=<%= q.getRequestNo() %>">평점·후기 쓰기</a>
      </span>
    </div>
<%   }
     for (int i = 0; i < rentals.size(); i++) {
         RentalBean r = rentals.get(i);
         if (!"RETURNED".equals(r.getStatus()) || r.getReviewCount() > 0) continue;
         waitCnt++;
%>
    <div class="mrow">
      <span class="badge b-yellow">물품 후기</span>
      <span class="t"><b><%= h(r.getItemName()) %> · <%= h(r.getAgencyName()) %></b>
        <small>반납 <%= r.getReturnDate() == null ? "" : r.getReturnDate().substring(0, 10) %> &nbsp;|&nbsp; 인증 후기로 올라갑니다</small></span>
      <span class="a">
        <a class="btn btn-primary btn-sm" href="<%=request.getContextPath()%>/community/write.jsp?rental_no=<%= r.getRentalNo() %>">후기 쓰기</a>
      </span>
    </div>
<%   }
     if (waitCnt == 0) { %>
    <div class="nonebox"><%= pageTxt.text("mypage.review.none") %></div>
<%   } %>

  <% } else if ("alert".equals(tab)) { %>
    <%-- ═══ 반납 알림 신청 (MYP-04) ═══ --%>
<%   if (alerts.size() == 0) { %>
    <div class="nonebox"><%= pageTxt.text("mypage.alert.none") %><br>
      <span style="font-size:13px"><%= pageTxt.text("mypage.alert.none.desc") %></span></div>
<%   }
     for (int i = 0; i < alerts.size(); i++) {
         ReturnAlertBean a = alerts.get(i);
%>
    <div class="mrow">
      <span class="badge <%= a.getAvailableCount() > 0 ? "b-mint" : "b-gray" %>"><%= a.getAvailableCount() > 0 ? "지금 가능" : "기다리는 중" %></span>
      <span class="t"><b><%= h(a.getItemName()) %> · <%= h(a.getAgencyName()) %></b>
        <small>신청 <%= a.getRegDate().substring(0, 10) %>
          <%= a.getAvailableCount() > 0 ? " &nbsp;|&nbsp; 지금 " + a.getAvailableCount() + "대를 빌리실 수 있습니다" : "" %></small></span>
      <span class="a">
        <form method="post" action="<%=request.getContextPath()%>/mypage/alertCancelProc.jsp"
              onsubmit="return confirm('알림 신청을 취소하시겠습니까?')">
          <input type="hidden" name="alert_no" value="<%= a.getAlertNo() %>">
          <button type="submit" class="btn btn-ghost btn-sm">신청 취소</button>
        </form>
        <a class="btn btn-primary btn-sm" href="<%=request.getContextPath()%>/share/agencyDetail.jsp?agency_no=<%= a.getAgencyNo() %>">기관 보기</a>
      </span>
    </div>
<%   } %>

  <% } else if ("post".equals(tab)) { %>
    <%-- ═══ 내 활동 (MYP-05) ═══ --%>
    <div class="stat">
      <div><b><%= act[0] %></b><small>쓴 글</small></div>
      <div><b><%= act[1] %></b><small>쓴 답변</small></div>
      <div><b><%= act[2] %></b><small>쓴 댓글</small></div>
      <div><b><%= act[3] %></b><small>받은 도움됐어요</small></div>
      <div><b><%= act[4] %></b><small>채택된 답변</small></div>
    </div>
    <%-- 쓴 글 · 답변 · 댓글을 골라 본다 (MYP-05, 10월 6일 추가). .tabs 는 공통 CSS --%>
    <div class="tabs">
      <a class="<%= "post".equals(sub) ? "on" : "" %>"    href="?tab=post">쓴 글<span class="n"><%= act[0] %></span></a>
      <a class="<%= "answer".equals(sub) ? "on" : "" %>"  href="?tab=post&sub=answer">쓴 답변<span class="n"><%= act[1] %></span></a>
      <a class="<%= "comment".equals(sub) ? "on" : "" %>" href="?tab=post&sub=comment">쓴 댓글<span class="n"><%= act[2] %></span></a>
    </div>
<% if (!"post".equals(sub)) {
     boolean isAns = "answer".equals(sub);
     if (replies.size() == 0) { %>
    <div class="nonebox"><%= pageTxt.text(isAns ? "mypage.answer.none" : "mypage.comment.none") %><br>
      <a href="<%=request.getContextPath()%>/community/list.jsp" style="color:var(--mint-dark)">커뮤니티 둘러보기</a></div>
<%   }
     for (int i = 0; i < replies.size(); i++) {
         MyReplyBean r = replies.get(i);
         String bst = r.getBoardStatus();
         boolean gone = "DELETED".equals(bst) || "HIDDEN".equals(bst);     // 지워졌거나 가려진 글은 열 수 없다
         String body = r.getContent() == null ? "" : r.getContent().replace("\r", "").replace("\n", " ");
         if (body.length() > 80) body = body.substring(0, 80) + "…";
         String badgeCls, badgeTxt;
         if (isAns) { boolean picked = "Y".equals(r.getPickYn());
                      badgeCls = picked ? "b-mint" : "b-gray";  badgeTxt = picked ? "채택됨" : "답변"; }
         else       { badgeCls = "b-gray"; badgeTxt = "ANSWER".equals(r.getTargetKind()) ? "답변에 댓글" : "글에 댓글"; }
%>
    <div class="mrow">
      <span class="badge <%= badgeCls %>"><%= badgeTxt %></span>
      <span class="t"><b><%= h(body) %></b>
        <small><%= r.getRegDate() == null ? "" : r.getRegDate().substring(0, 10) %> &nbsp;|&nbsp;
          <%= gone ? ("DELETED".equals(bst) ? "지워진 글" : "가려진 글") : "글 : " + h(r.getBoardTitle()) %></small></span>
<%       if (!gone) { %>
      <span class="a">
        <a class="btn btn-primary btn-sm" href="<%=request.getContextPath()%>/community/read.jsp?board_no=<%= r.getBoardNo() %>">글 보기</a>
      </span>
<%       } %>
    </div>
<%   }
     int all = isAns ? act[1] : act[2];
     if (all > replies.size()) { %>
    <p style="font-size:13px;color:var(--sub);text-align:center"><%= pageTxt.text("mypage.reply.recent", replies.size()) %></p>
<%   }
   } else {
     if (posts.size() == 0) { %>
    <div class="nonebox"><%= pageTxt.text("mypage.post.none") %><br>
      <a href="<%=request.getContextPath()%>/community/write.jsp" style="color:var(--mint-dark)">첫 글 쓰기</a></div>
<%   }
     /* 분류 이름은 board_category 표에서 한 번에 읽어 둔다 (줄마다 조회하지 않는다) */
     HashMap<String, String> catMap = bMgr.getCategoryMap();
     for (int i = 0; i < posts.size(); i++) {
         BoardBean b = posts.get(i);
         String c = b.getCategory();
         String cName = (catMap.get(c) != null) ? catMap.get(c) : c;
         boolean hidden = "HIDDEN".equals(b.getStatus());
%>
    <div class="mrow">
      <span class="badge <%= hidden ? "b-danger" : "b-mint" %>"><%= hidden ? "가려짐" : cName %></span>
      <span class="t"><b><%= h(b.getTitle()) %></b>
        <small><%= b.getRegDate().substring(0, 10) %> &nbsp;|&nbsp; 조회 <%= b.getHit() %>
          &nbsp;|&nbsp; 답변 <%= b.getAnswerCount() %> &nbsp;|&nbsp; 댓글 <%= b.getCommentCount() %>
          &nbsp;|&nbsp; 도움됨 <%= b.getHelpfulCount() %></small></span>
      <span class="a">
        <a class="btn btn-ghost btn-sm" href="<%=request.getContextPath()%>/community/write.jsp?board_no=<%= b.getBoardNo() %>">고치기</a>
        <a class="btn btn-primary btn-sm" href="<%=request.getContextPath()%>/community/read.jsp?board_no=<%= b.getBoardNo() %>">보기</a>
      </span>
    </div>
<%   }
   } %>

  <% } else if ("match".equals(tab)) { %>
    <%-- ═══ 문의·매칭 내역 (MYP-09) ═══ --%>
<%   if (links.size() == 0) { %>
    <div class="nonebox"><%= pageTxt.text("mypage.match.none") %><br>
      <span style="font-size:13px"><%= pageTxt.text("mypage.match.none.desc") %></span></div>
<%   }
     for (int i = 0; i < links.size(); i++) {
         CareLinkBean l = links.get(i);
         String st = l.getStatus();
         String cls = "b-gray", txt = "끝남";
         if      ("CHAT".equals(st))     { cls = "b-yellow"; txt = "문의 중"; }
         else if ("OFFERED".equals(st))  { cls = "b-yellow"; txt = "제안 받음"; }
         else if ("ACCEPTED".equals(st)) { cls = "b-mint";   txt = "DONE".equals(l.getRequestStatus()) ? "돌봄 완료" : "매칭 확정"; }
         else if ("REJECTED".equals(st)) { cls = "b-gray";   txt = "거절"; }
         else if ("CLOSED".equals(st))   { cls = "b-gray";   txt = "종료"; }

         String tt = l.getTargetType();
         String tName = "SENIOR".equals(tt) ? "어르신" : "DISABLED".equals(tt) ? "장애가 있는 가족"
                      : "INFANT".equals(tt) ? "영유아·아동" : "기타";
         StringBuffer sbDay = new StringBuffer();
         if (l.getDayBit() != null) {
             for (int d = 0; d < l.getDayBit().length() && d < 7; d++) {
                 if (l.getDayBit().charAt(d) == '1') {
                     if (sbDay.length() > 0) sbDay.append(" · ");
                     sbDay.append(DAY_NAME[d]);
                 }
             }
         }
%>
    <div class="mrow">
      <span class="badge <%= cls %>"><%= txt %></span>
      <span class="t"><b><%= h(l.getCaregiverName()) %> 돌보미 · <%= tName %> 돌봄 · <%= h(l.getGu()) %></b>
        <small><%= sbDay.length() == 0 ? "요일 지정 없음" : sbDay.toString() %>
          &nbsp;<%= timeRange(l.getStartTime(), l.getEndTime()) %>
          &nbsp;|&nbsp; <%= "CAREGIVER".equals(l.getStartedBy()) ? "돌보미가 먼저 제안" : "내가 먼저 문의" %>
<%       if (l.getOfferPay() > 0) { %> &nbsp;|&nbsp; 제안 금액 시간당 <%= String.format("%,d", l.getOfferPay()) %>원<% } %>
<%       if (l.getUnreadCount() > 0) { %><br><b style="display:inline;font-size:13px;color:var(--mint-dark)">새 메시지 <%= l.getUnreadCount() %>개</b><% } %>
        </small></span>
      <span class="a">
<%       if (!"REJECTED".equals(st) && !"CLOSED".equals(st)) { %>
        <a class="btn btn-ghost btn-sm" href="<%=request.getContextPath()%>/care/chat.jsp?link_no=<%= l.getLinkNo() %>">대화</a>
<%       } %>
        <a class="btn btn-primary btn-sm" href="<%=request.getContextPath()%>/care/matchDetail.jsp?link_no=<%= l.getLinkNo() %>">상세</a>
      </span>
    </div>
<%   } %>

  <% } else { %>
    <%-- ═══ 기본 : 내 요청서 (MAT-03 고치기·취소) ═══ --%>
    <% if (reqs.size() == 0) { %>
      <div class="mrow" style="display:block;text-align:center;color:var(--sub);padding:44px 20px">
        <%= pageTxt.text("mypage.request.none") %>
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
           else out.print(q.getTargetEtc() == null ? "기타" : h(q.getTargetEtc()));
           out.print(" 돌봄 · " + h(q.getGu()));
         %></b>
        <small>
          <%= sbDay.length() == 0 ? "요일 지정 없음" : sbDay.toString() %>
          &nbsp;<%= timeRange(q.getStartTime(), q.getEndTime()) %>
          &nbsp;|&nbsp; <%= periodText(q.getCareType(), q.getCareTypeEtc(), q.getStartDate(), q.getEndDate()) %>
          &nbsp;|&nbsp; <%= q.getPay() > 0 ? String.format("%,d", q.getPay()) + "원" : "협의" %>
<%        if ("CANCELED".equals(st) && q.getCancelReason() != null) { %><br>취소 사유 : <%= h(q.getCancelReason()) %><% } %>
        </small>
      </span>
      <span class="a">
        <%-- 모집 중일 때만 고치거나 취소할 수 있다. 매칭된 뒤에 조건이 바뀌면 안 된다. --%>
        <% if ("RECRUIT".equals(st)) { %>
        <a class="btn btn-ghost btn-sm"
           href="<%=request.getContextPath()%>/care/requestForm.jsp?request_no=<%= q.getRequestNo() %>">고치기</a>
        <form method="post" action="<%=request.getContextPath()%>/care/requestProc.jsp" onsubmit="return askCancel(this)">
          <input type="hidden" name="act" value="cancel">
          <input type="hidden" name="request_no" value="<%= q.getRequestNo() %>">
          <input type="hidden" name="cancel_reason" value="">
          <button type="submit" class="btn btn-ghost btn-sm" style="color:var(--danger)">취소</button>
        </form>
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
    <script>
    /* 취소는 되돌릴 수 없으므로 한 번 더 묻는다. 사유는 적지 않아도 된다. */
    function askCancel(f){
      if (!confirm('이 요청서를 취소하시겠습니까?\n진행 중인 문의도 함께 닫히고, 되돌릴 수 없습니다.')) return false;
      var why = prompt('취소 사유를 적어 주세요. (적지 않으셔도 됩니다, 200자까지)', '');
      f.cancel_reason.value = (why == null) ? '' : why.slice(0, 200);
      return true;
    }
    </script>
  <% } %>

  </div>
</main>

<%@ include file="/inc/bottom.jsp" %>
