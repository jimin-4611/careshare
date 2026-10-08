<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.care.*" %>
<%@ page import="careshare.common.*" %>
<%
/* 화면 4 · 돌봄 찾기 홈   담당 : 케어 ① (팀장)
   기능 : MAT-15 (맞춤 돌보미 추천), 요청서 작성 · 구직 공고 바로가기
   테이블 : care_request, request_option, tag, caregiver, job_post, member_option
   ── 케어 영역은 양방향이다. 보호자가 들어오면 요청서 쪽, 돌보미가 들어오면 공고 쪽을 크게 보여준다. */
request.setAttribute("menu",  "care");
request.setAttribute("title", "돌봄 찾기");

/* ★ 변수 이름에 주의한다.
   아래쪽의 top.jsp include 는 두 파일을 하나로 합치는 방식이라, top.jsp 가
   선언하는 idKey · typeKey · nameKey · login 과 이름이 겹치면
   "이미 정의된 변수" 컴파일 오류가 난다. 그래서 여기서는 다른 이름을 쓴다.
   (주석 안에도 스크립틀릿 닫는 기호를 적으면 안 된다. 거기서 잘린다.) */
String loginId   = (String)session.getAttribute("idKey");
String loginType = (String)session.getAttribute("typeKey");
boolean isCgv    = "CAREGIVER".equals(loginType);

RequestMgr   rMgr = new RequestMgr();
RecommendMgr mMgr = new RecommendMgr();
TagMgr       tMgr = new TagMgr();

/* 내 요청서 — 회원 유형과 상관없이 읽는다. 돌보미도 자기 가족 돌봄이 필요하면
   요청서를 쓸 수 있다 (돌보미는 보호자가 하는 일을 다 할 수 있고, 거기에
   돌보미 프로필과 일감 관리가 더해지는 관계다).
   "OPEN" 은 모집 중과 매칭됨만 가져온다. 끝난 요청서는 마이페이지에서 본다. */
Vector<CareRequestBean> myReq = new Vector<CareRequestBean>();
if (loginId != null) {
	myReq = rMgr.listByMember(loginId, "OPEN");
}

/* 맞춤 돌보미 (MAT-15) — 진행 중인 요청서가 없는 보호자에게,
   돌봄 프로필(대상·지역)에 맞고 지금 구직 중인 돌보미를 보여 준다. */
Vector<RecommendBean> fitCgv = new Vector<RecommendBean>();
boolean showFit = (loginId != null && "USER".equals(loginType) && myReq.size() == 0);
if (showFit) fitCgv = mMgr.listForProfile(loginId, 4);

int openCount = rMgr.countOpen(loginId);                 // 지금 열려 있는 요청 수 (내 요청서는 뺀다, 목록 화면과 같은 기준)
Vector<TagBean> sitTags = tMgr.listTagWithOpenCount(8);  // 상황 태그와 요청 수

/* 돌보미 둘러보기 — 승인 완료 · 활동 중인 돌보미 중 평점 높은 순 3명 (돌보미 찾기 화면과 같은 조회) */
CaregiverMgr cgMgr = new CaregiverMgr();
Vector<CaregiverBean> topCg = cgMgr.listSearch(null, null, null, null, null, "rating", 0, 3);

String[] DAY_NAME = { "월", "화", "수", "목", "금", "토", "일" };

/* ★ 화면 안내 문구는 DB(site_text)에서 읽는다 (10월 6일 수정).
     강사님 지시 : 바뀔 수 있는 글자는 JSP 에 박아 두지 않고, 관리자가 화면에서 직접 고친다.
     여기에는 문구 이름만 적는다. 문구 자체와 처음 값은 sql/table.sql 의 site_text 에 있다.
     관리자로 들어오면 문구 옆에 연필이 붙는다 (inc/bottom.jsp).
     계산해서 나오는 숫자(열린 요청서 수)와 버튼 글자·주소는 화면 동작이라 코드에 남긴다. */
PageText pageTxt = new PageText("care/home", "ADMIN".equals(loginType));
%>
<%!
	/* 화면에 찍는 값에서 HTML 을 막는다 */
	static String esc(String v) {
		if (v == null) return "";
		return v.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;");
	}
	/* "22:00:00","06:00:00" → "22:00 ~ 06:00 (익일)". 끝이 시작보다 이르면 다음 날이다 (기능설계서 3.3, 10월 6일 추가) */
	static String timeRange(String st, String et) {
		if (st == null || et == null || st.length() < 5 || et.length() < 5) return "";
		String s = st.substring(0, 5), e = et.substring(0, 5);
		return s + " ~ " + e + (e.compareTo(s) < 0 ? " (익일)" : "");
	}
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
.path .open{margin:0 0 18px;font-size:13px;color:var(--mint-dark)}
.path .open b{font-size:15px}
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
.split{display:grid;grid-template-columns:2fr 1fr;gap:20px;margin-bottom:34px;align-items:stretch}
.split .sec{margin-bottom:0;min-width:0;display:flex;flex-direction:column}
.split .sec > .mine,.split .sec > .empty{flex:1}
.cglist .r{color:inherit;text-decoration:none}
.cglist .t b{white-space:nowrap}
.cglist .t small{display:block;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.tagbar{display:flex;flex-wrap:wrap;gap:8px}
.tagbar a{border:1px solid #dce9e5;background:#fff;border-radius:var(--r-pill);padding:9px 16px;
  font-size:13px;color:#5b6b68;text-decoration:none}
.tagbar a:hover{border-color:var(--mint);color:var(--mint-dark)}
.tagbar a small{color:#9ba7a4;margin-left:5px}
.tagbar .none{font-size:13px;color:var(--sub);padding:9px 2px}
</style>

<section class="page-head">
  <div class="page-head-inner">
    <h1><%= pageTxt.text("care.home.head.title") %></h1>
    <p><%= pageTxt.text("care.home.head.desc") %></p>
  </div>
</section>

<main>
  <div class="two">
    <div class="path<%= isCgv ? "" : " hi" %>">
      <h2><%= pageTxt.text("care.home.need.title") %></h2>
      <p><%= pageTxt.text("care.home.need.desc") %></p>
      <%= pageTxt.list("care.home.need.steps") %>
      <div class="go">
<%-- 비회원은 로그인부터. 계정이 있는데 실수로 들어왔을 수 있으니 회원가입이 아니라
     로그인으로 보낸다. 로그인하면 url 을 따라 요청서 작성으로 바로 이어진다 (MEM-04) --%>
<% if (loginId == null) { %>
        <a class="btn btn-primary"
           href="<%=request.getContextPath()%>/member/login.jsp?url=/care/requestForm.jsp">로그인하고 요청서 작성하기</a>
<% } else { %>
        <a class="btn btn-primary"
           href="<%=request.getContextPath()%>/care/requestForm.jsp">요청서 작성하기</a>
<% } %>
      </div>
    </div>

    <div class="path<%= isCgv ? " hi" : "" %>">
      <h2><%= pageTxt.text("care.home.job.title") %></h2>
      <p><%= pageTxt.text("care.home.job.desc") %></p>
      <%= pageTxt.list("care.home.job.steps") %>
      <% if (openCount > 0) { %>
      <p class="open"><%= pageTxt.text("care.home.job.open", openCount) %></p>
      <% } %>
      <div class="go">
<%-- 공고는 승인받은 돌보미만 올릴 수 있다. 세 경우로 갈라 각자 갈 수 있는 곳으로 보낸다.
     비회원은 로그인으로 보낸다 — 계정이 있는데 실수로 들어왔을 수 있다.
     보호자는 member_type 을 바꾸는 길이 없어 갈 곳이 없으므로 안내만 둔다.
     여기에 공고 화면을 그냥 걸어 두면 로그인해도 다시 튕겨서 막다른 길이 된다. --%>
<% if (isCgv) { %>
        <a class="btn btn-primary"
           href="<%=request.getContextPath()%>/care/jobPost.jsp">구직 공고 올리기</a>
<% } else if (loginId == null) { %>
        <a class="btn btn-ghost"
           href="<%=request.getContextPath()%>/member/login.jsp?url=/care/jobPost.jsp">로그인하고 구직 공고 올리기</a>
<% } else { %>
        <p style="font-size:13px;color:#8a9694;margin:0">
          <%= pageTxt.text("care.home.job.onlycgv") %></p>
<% } %>
      </div>
    </div>
  </div>

  <div class="split">
  <div class="sec">
    <div class="sec-h">
      <h3><%= pageTxt.text("care.home.mine.title") %></h3>
      <% if (loginId != null) { %>
      <a href="<%=request.getContextPath()%>/mypage/index.jsp">전체 보기</a>
      <% } %>
    </div>

<%
    /* 네 가지로 갈린다.
       ① 로그인 안 함  ② 돌보미인데 요청서가 없음  ③ 요청서가 없음  ④ 요청서가 있음
       ④ 는 보호자와 돌보미가 같은 모양으로 본다. */
    if (loginId == null) {
%>
    <div class="empty">
      <p><%= pageTxt.text("care.home.mine.guest.title") %></p>
      <span><%= pageTxt.text("care.home.mine.guest.desc") %></span>
      <div style="margin-top:18px">
        <%-- 로그인하면 이 화면으로 돌아온다 (MEM-04). 위 두 버튼과 모양을 맞춘다 --%>
        <a class="btn btn-primary btn-sm" href="<%=request.getContextPath()%>/member/login.jsp?url=/care/home.jsp">로그인</a>
      </div>
    </div>

<%  } else if (isCgv && myReq.size() == 0) { %>
    <div class="empty">
      <p><%= pageTxt.text("care.home.mine.cgv.title") %></p>
      <span><%= pageTxt.text("care.home.mine.cgv.desc", openCount) %></span>
      <div style="margin-top:18px">
        <a class="btn btn-primary btn-sm" href="<%=request.getContextPath()%>/care/requestList.jsp">요청서 보러 가기</a>
        <a class="btn btn-ghost btn-sm" href="<%=request.getContextPath()%>/care/requestForm.jsp">요청서 작성하기</a>
      </div>
    </div>

<%  } else if (myReq.size() == 0) { %>
    <div class="empty">
      <p><%= pageTxt.text("care.home.mine.empty.title") %></p>
      <span><%= pageTxt.text("care.home.mine.empty.desc") %></span>
      <div style="margin-top:18px">
        <a class="btn btn-primary btn-sm" href="<%=request.getContextPath()%>/care/requestForm.jsp">요청서 작성하기</a>
      </div>
    </div>

<%  } else { %>
    <div class="mine">
<%
      for (int i = 0; i < myReq.size(); i++) {
          CareRequestBean r = myReq.get(i);
          int reqNo   = r.getRequestNo();
          boolean rec = "RECRUIT".equals(r.getStatus());

          int recCount  = rec ? mMgr.countRecommend(reqNo) : 0;   // 추천 수
          int linkCount = mMgr.countLink(reqNo);                  // 문의 중인 돌보미 수

          /* 요청서에는 제목이 없다. 대상 · 형태 · 지역을 이어 붙여 만든다. */
          String tg = r.getTargetType();
          String tgName = "SENIOR".equals(tg)   ? "어르신"
                        : "DISABLED".equals(tg) ? "장애인"
                        : "INFANT".equals(tg)   ? "아이"
                        : (r.getTargetEtc() == null ? "기타" : r.getTargetEtc());
          /* 돌봄 형태 — 기타는 적은 말을 그대로 보여 준다 (10월 6일 수정, 전에는 기타도 정기로 나왔다) */
          String ctName = "ONEDAY".equals(r.getCareType())  ? "하루 돌봄"
                        : "REGULAR".equals(r.getCareType()) ? "정기 돌봄"
                        : (r.getCareTypeEtc() == null || "".equals(r.getCareTypeEtc().trim()) ? "기타 돌봄" : esc(r.getCareTypeEtc()));
          String where  = r.getGu()
                        + (r.getDong() == null || "".equals(r.getDong()) ? "" : " " + r.getDong());

          /* 요일 7자리 비트를 "월 · 수 · 금" 으로 바꾼다 */
          StringBuffer sbDay = new StringBuffer();
          String bit = r.getDayBit();
          if (bit != null) {
              for (int d = 0; d < bit.length() && d < 7; d++) {
                  if (bit.charAt(d) == '1') {
                      if (sbDay.length() > 0) sbDay.append(" · ");
                      sbDay.append(DAY_NAME[d]);
                  }
              }
          }
          String days  = sbDay.length() == 0 ? "요일 지정 없음" : sbDay.toString();
          String time  = r.getStartTime() == null ? "시각 지정 없음" : timeRange(r.getStartTime(), r.getEndTime());
          String money = r.getPay() == 0 ? "협의"
                       : "시간당 " + String.format("%,d", r.getPay()) + "원";
%>
      <div class="r">
        <span class="badge <%= rec ? (linkCount > 0 ? "b-yellow" : "b-mint") : "b-gray" %>"><%=
              rec ? (linkCount > 0 ? "문의 중" : "모집 중") : "매칭됨" %></span>

        <span class="t">
          <b><%= esc(tgName) %> <%= ctName %> · <%= esc(where) %></b>
          <small><%= days %> &nbsp;<%= time %> &nbsp;|&nbsp; <%= r.getStartDate() %> 부터 &nbsp;|&nbsp; <%= money %></small>
        </span>

<%      if (rec) { %>
        <span class="n"><b><%= recCount %></b>명 추천</span>
        <a class="btn btn-ghost btn-sm"
           href="<%=request.getContextPath()%>/care/recommend.jsp?request_no=<%= reqNo %>">추천 보기</a>
<%      } else { %>
        <span class="n"><b><%= linkCount %></b>명 문의</span>
        <a class="btn btn-ghost btn-sm"
           href="<%=request.getContextPath()%>/care/matchDetail.jsp?request_no=<%= reqNo %>">매칭 보기</a>
<%      } %>
      </div>
<%    } %>
    </div>
<%  } %>
  </div>

  <%-- 돌보미 둘러보기 — 요청서 없이도 돌보미 찾기(SCH-05)로 들어가는 길. 평점 높은 순 3명 --%>
  <div class="sec">
    <div class="sec-h">
      <h3><%= pageTxt.text("care.home.cg.title") %></h3>
      <a href="<%=request.getContextPath()%>/care/caregiverList.jsp">전체 보기</a>
    </div>
<% if (topCg.size() == 0) { %>
    <div class="empty">
      <p><%= pageTxt.text("care.home.cg.none") %></p>
    </div>
<% } else { %>
    <div class="mine cglist">
<%   for (int i = 0; i < topCg.size(); i++) {
         CaregiverBean cg = topCg.get(i);
         MemberBean cm = cgMgr.getMember(cg.getMemberId());
         String cn = (cm == null || cm.getName() == null || cm.getName().length() == 0) ? "돌" : cm.getName();
         Vector<CaregiverOptionBean> crg = cgMgr.listOption(cg.getMemberId(), "REGION");
         String cRegion = crg.size() == 0 ? "" : crg.get(0).getCodeValue() + (crg.size() > 1 ? " 외 " + (crg.size() - 1) : "");
%>
      <a class="r" href="<%=request.getContextPath()%>/care/caregiverProfile.jsp?id=<%= esc(cg.getMemberId()) %>">
        <span class="t">
          <b><%= esc(cn.substring(0, 1)) %>○○ 돌보미<% if (cm != null && "EXCELLENT".equals(cm.getMatchGrade())) { %> <span class="badge b-mint">우수</span><% } %></b>
          <small><%= "M".equals(cg.getGender()) ? "남성" : "여성" %><%= cRegion.length() == 0 ? "" : " · " + esc(cRegion) %>
            · <%= cg.getReviewCount() > 0 ? "★ " + String.format("%.1f", cg.getAvgRating()) : "새 돌보미" %>
            · <%= cg.getCareerYear() > 0 ? "경력 " + cg.getCareerYear() + "년" : "경력 신규" %></small>
        </span>
      </a>
<%   } %>
    </div>
<% } %>
  </div>
  </div>

<% if (showFit) { %>
  <div class="sec">
    <div class="sec-h">
      <h3><%= pageTxt.text("care.home.fit.title") %></h3>
      <a href="<%=request.getContextPath()%>/mypage/index.jsp?tab=profile">돌봄 프로필 고치기</a>
    </div>
<%   if (fitCgv.size() == 0) { %>
    <div class="empty">
      <p><%= pageTxt.text("care.home.fit.none.title") %></p>
      <span><%= pageTxt.text("care.home.fit.none.desc") %></span>
    </div>
<%   } else { %>
    <div class="mine">
<%     for (int i = 0; i < fitCgv.size(); i++) {
           RecommendBean c = fitCgv.get(i);
           String sex = "M".equals(c.getGender()) ? "남성" : "F".equals(c.getGender()) ? "여성" : ""; %>
      <div class="r">
        <span class="badge <%= "EXCELLENT".equals(c.getMatchGrade()) ? "b-mint" : "b-gray" %>"><%=
              "EXCELLENT".equals(c.getMatchGrade()) ? "우수" : "구직 중" %></span>
        <span class="t">
          <b><%= esc(c.getMaskName()) %> 돌보미 · <%= esc(c.getGu()) %></b>
          <small><%= sex %><%= c.getAgeRange() == null ? "" : " " + esc(c.getAgeRange()) %>
            &nbsp;|&nbsp; 경력 <%= c.getCareerYear() %>년
            &nbsp;|&nbsp; <%= c.getReviewCount() > 0 ? "평점 " + c.getAvgRating() + " (" + c.getReviewCount() + ")" : "새 돌보미" %>
            &nbsp;|&nbsp; <%= c.getPay() > 0 ? "시간당 " + String.format("%,d", c.getPay()) + "원" : "금액 협의" %></small>
        </span>
        <span class="n"><b><%= c.getResponseRate() %>%</b>응답률</span>
        <a class="btn btn-ghost btn-sm"
           href="<%=request.getContextPath()%>/care/caregiverProfile.jsp?id=<%= c.getCaregiverId() %>">프로필</a>
      </div>
<%     } %>
    </div>
<%   } %>
  </div>
<% } %>

  <div class="sec">
    <div class="sec-h">
      <h3><%= pageTxt.text("care.home.tag.title") %></h3>
      <% if (!"AGENCY".equals(loginType)) { %>
      <a href="<%=request.getContextPath()%>/care/requestList.jsp">전체 보기</a>
      <% } %>
    </div>
    <div class="tagbar">
<%
      if (sitTags.size() == 0) {
%>
      <span class="none"><%= pageTxt.text("care.home.tag.none") %></span>
<%
      } else {
          for (int i = 0; i < sitTags.size(); i++) {
              TagBean t2 = sitTags.get(i);
%>
      <a href="<%=request.getContextPath()%>/care/requestList.jsp?tag=<%= t2.getTagCode() %>"><%=
         esc(t2.getTagName()) %> <small><%= t2.getUseCount() %></small></a>
<%        }
      } %>
    </div>
  </div>
</main>

<%@ include file="/inc/bottom.jsp" %>
