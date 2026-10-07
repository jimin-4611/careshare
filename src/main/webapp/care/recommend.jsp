<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.care.*" %>
<%@ page import="careshare.common.*" %>
<%@ page import="careshare.share.ProductBean" %>
<%!
	/* 화면에 찍기 전에 HTML 특수문자를 바꾼다. 다른 회원이 적은 글자로 스크립트가 실행되지 않게 (10월 6일 추가) */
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
/* ════════════════════════════════════════════════════════════════
   화면 5 · 추천 목록      담당 : 케어 ① (팀장)
   기능 : MAT-04, MAT-05, STA-02 / 테이블 : recommend, caregiver, care_request
   ── 100점 배점 : 일정 28 · 업무 24 · 상황경험 14 · 평점 14 · 신뢰와 응답 15 · 선호 성별 5
   ── 점수는 RecommendMgr 가 계산해 recommend 테이블에 저장해 둔 값을 읽는다.
      화면을 열 때마다 다시 계산하지 않는다(요청서가 바뀔 때만 다시 계산).
   ════════════════════════════════════════════════════════════════ */

request.setAttribute("menu",  "care");
request.setAttribute("title", "추천 돌보미");

int reqNo = 0;
try { reqNo = Integer.parseInt(request.getParameter("request_no")); } catch (Exception e2) {}
String sort = request.getParameter("sort");
if (sort == null) sort = "score";

/* 점수는 요청서를 낼 때 RecommendMgr 가 계산해 recommend 에 넣어 둔 값이다.
   이 화면은 그것을 읽기만 한다. 화면을 열 때마다 다시 계산하지 않는다. */
RecommendMgr    mgr  = new RecommendMgr();
RequestMgr      rMgr = new RequestMgr();

/* ★ 이 화면은 요청서를 쓴 사람만 본다 (기능설계서 11장 화면 5 · 접근 권한 : 이용자).
     추천 결과에는 돌보미의 점수와 추천 이유가 들어 있어서, request_no 만 바꿔
     남의 요청서를 들여다보는 일을 막아야 한다. requestForm.jsp 와 같은 모양이다. */

/* 로그인부터. 로그인을 마치면 이 화면으로 돌아온다 (MEM-04) */
if (session.getAttribute("idKey") == null) {
	response.sendRedirect(request.getContextPath() + "/member/login.jsp?url="
	    + java.net.URLEncoder.encode("/care/recommend.jsp?request_no=" + reqNo, "UTF-8"));
	return;
}

/* 본인이 쓴 요청서인지 본다. 작성자를 알려면 요청서를 먼저 읽어야 한다.
   없는 번호도 여기서 같이 걸러진다 (req == null) */
CareRequestBean req  = rMgr.getRequest(reqNo);
if (req == null || !req.getMemberId().equals(session.getAttribute("idKey"))) {
	response.sendRedirect(request.getContextPath() + "/mypage/index.jsp?tab=request&msg=e1");
	return;
}

Vector<RecommendBean> list = mgr.listRecommend(reqNo, sort);
int linked = mgr.countLink(reqNo);            // 지금 문의 중인 수 (최대 5)
/* 동시에 문의할 수 있는 수 — 매칭 신뢰 등급이 주의(CAUTION)면 3명, 아니면 5명.
   대화를 실제로 막는 ChatMgr · MatchMgr 와 같은 기준이다 (10월 6일 수정) */
MemberBean me = new MemberMgr().getMember((String) session.getAttribute("idKey"));
int maxLink = (me != null && "CAUTION".equals(me.getMatchGrade())) ? 3 : 5;

/* 요청서의 필요한 도움·상황 태그는 request_option 에 따로 들어 있다.
   ★ kind 는 HELP 와 SITUATION 두 가지뿐이다 (table.sql 의 request_option 주석).
     requestProc.jsp 120줄이 SITUATION 으로 넣으므로 여기서도 그 이름으로 읽는다.
     TAG 로 읽으면 늘 빈 목록이 되어 상황 칸이 "지정 없음" 으로 나온다. */
Vector<String> helpList = rMgr.getOption(reqNo, "HELP");
String helpEtc = rMgr.getHelpEtc(reqNo);      // 필요한 도움 "기타" 에 적은 말 (10월 6일 추가)
Vector<String> tagList  = rMgr.getOption(reqNo, "SITUATION");

/* 상황 태그는 요청서에 코드(S01 …)로만 들어 있다. 화면에는 이름으로 보여야 하므로
   tag 표에서 코드-이름 사전을 만들어 둔다 (requestList.jsp 88줄과 같은 방식).
   사전에 없는 코드는 태그를 지운 경우이므로 코드를 그대로 보여 준다. */
Map<String, String> tagName = new HashMap<String, String>();
for (TagBean tb : new TagMgr().listTag("SITUATION")) tagName.put(tb.getTagCode(), tb.getTagName());

/* 이 상황에서 많이 빌린 용품 (STA-02).
   같은 상황 태그를 쓴 다른 분들이 실제로 빌린 제품을 품목별로 묶어 세 개만 가져온다.
   상황 태그를 안 적은 요청서면 빈 목록이 온다 — 아래에서 안내로 받는다. */
Vector<ProductBean> sitItem = new TotalSearchMgr().listPopularBySituation(reqNo, 3);

/* 코드값을 사람이 읽는 말로 바꾼다 */
String[] DAY_NAME = { "월", "화", "수", "목", "금", "토", "일" };
%>
<%@ include file="/inc/top.jsp" %>

<style>
main{width:1200px;margin:0 auto;padding:30px 0 80px;display:flex;gap:22px;align-items:flex-start}
.list-col{flex:1;min-width:0}
.side-col{width:300px;flex:none;position:sticky;top:98px}
.req-box{background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);padding:20px 22px;
  margin-bottom:18px;box-shadow:0 5px 18px rgba(35,66,61,.035)}
.req-box h3{margin:0 0 12px;font-size:15px}
.req-box dl{display:grid;grid-template-columns:74px 1fr;gap:8px 12px;font-size:13px;margin:0}
.req-box dt{color:var(--sub)}
.req-box dd{margin:0}
.req-box .btn{width:100%;margin-top:16px}
.bars{background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);padding:20px 22px;
  margin-top:18px;box-shadow:0 5px 18px rgba(35,66,61,.035)}
.bars h3{margin:0 0 6px;font-size:15px}
.bars p{margin:0 0 14px;font-size:12px;color:var(--sub);line-height:1.6}
.bars .b{display:flex;align-items:center;gap:9px;font-size:13px;margin-bottom:9px}
.bars .b span{flex:none;width:70px;color:#5b6b68}
.bars .b i{flex:1;height:7px;background:#eef3f1;border-radius:4px;overflow:hidden;font-style:normal}
.bars .b i b{display:block;height:100%;background:var(--mint);border-radius:4px}
.bars .b em{flex:none;font-style:normal;color:#9ba7a4;width:30px;text-align:right}
.sit{background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);padding:20px 22px;
  box-shadow:0 5px 18px rgba(35,66,61,.035)}
.sit h3{margin:0 0 6px;font-size:15px}
.sit > p{margin:0 0 14px;font-size:12px;color:var(--sub);line-height:1.6}
.sit a.it{display:flex;align-items:baseline;gap:8px;padding:9px 0;border-top:1px solid #eef3f1;
  text-decoration:none;color:inherit}
.sit a.it:first-of-type{border-top:0}
.sit a.it b{font-size:14px;font-weight:700}
.sit a.it small{margin-left:auto;font-size:12px;color:#9ba7a4;flex:none}
.sit a.it:hover b{color:var(--mint-dark)}
.sit .none{font-size:13px;color:#9ba7a4;margin:0}
.sortbar{display:flex;align-items:center;gap:10px;margin-bottom:14px}
.sortbar .cnt{font-size:14px;color:var(--sub)}
.sortbar .cnt b{color:var(--text);font-weight:800}
.sortbar .tabs{margin-left:auto}
.cg{background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);padding:20px 22px;
  margin-bottom:12px;display:flex;gap:18px;align-items:flex-start;box-shadow:0 5px 18px rgba(35,66,61,.035)}
.cg:hover{border-color:#c7e2dc}
.cg .rank{width:30px;flex:none;text-align:center;font-size:19px;font-weight:800;color:#c3cfcc;
  padding-top:22px}
.cg .rank.top{color:var(--mint)}
.cg .av{width:64px;height:64px;border-radius:18px;flex:none;background:#dcf2ed;color:#237f72;
  display:grid;place-items:center;font-size:21px;font-weight:800}
/* 사진이 있는 돌보미는 같은 자리에 사진을 넣는다. 비율이 틀어지지 않게 잘라서 채운다 */
.cg img.av{object-fit:cover;background:#eef6f4}
.cg .info{flex:1;min-width:0}
.cg .info h4{margin:0 0 5px;font-size:16px;display:flex;align-items:center;gap:7px}
.cg .info .m{font-size:13px;color:var(--sub);margin-bottom:10px}
.cg .info .m b{color:#c99a1f}
.cg .why2{display:flex;flex-wrap:wrap;gap:6px}
.cg .why2 span{background:var(--mint-soft);color:var(--mint-dark);border-radius:var(--r-pill);
  padding:5px 11px;font-size:12px;font-weight:700}
.cg .why2 span.gray{background:#f0f4f3;color:#7b8a87;font-weight:400}
.cg .sc{width:116px;flex:none;text-align:center;border-left:1px solid #eef3f1;padding-left:18px}
.cg .sc .num{font-size:30px;font-weight:800;color:var(--mint-dark);line-height:1.1;
  letter-spacing:-.04em}
.cg .sc .num small{font-size:13px;color:#9ba7a4;font-weight:400}
.cg .sc .lb{font-size:12px;color:#9ba7a4;margin:3px 0 12px;white-space:nowrap}
.cg .sc .btn{width:100%}
.none-box{background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);
  padding:52px 30px;text-align:center;box-shadow:0 5px 18px rgba(35,66,61,.035)}
.none-box h3{margin:0 0 10px;font-size:18px}
.none-box p{margin:0 0 22px;font-size:14px;color:var(--sub);line-height:1.8}
.none-box .why3{display:inline-block;text-align:left;background:var(--bg);border-radius:var(--r-sm);
  padding:16px 20px;font-size:13px;color:#55625f;line-height:1.9;margin-bottom:22px}
.none-box .bl2{display:flex;gap:9px;justify-content:center}
.limit{background:#fffaf0;border:1px solid #f0e0bd;border-radius:var(--r-sm);padding:12px 15px;
  font-size:13px;color:#8a6d22;margin-bottom:14px}
</style>

<%
/* ★ 화면 안내 문구는 DB(site_text)에서 읽는다 (10월 7일 수정, 돌봄 찾기 홈과 같은 방식).
     이 화면은 본인 요청서의 추천만 보여 주므로 관리자는 들어올 수 없다 — 관리자 문구 관리에서 고친다.
     돌보미 카드의 값·정렬 이름·점수 배점은 계산과 묶여 있어 코드에 둔다. */
PageText pageTxt = new PageText("care/recommend", "ADMIN".equals(session.getAttribute("typeKey")));
%>
<section class="page-head">
  <div class="page-head-inner">
    <div class="crumb">돌봄 찾기 &nbsp;›&nbsp; <b><%= pageTxt.text("care.recommend.crumb") %></b></div>
    <h1><%= pageTxt.text("care.recommend.head.title") %></h1>
    <p><%= pageTxt.text("care.recommend.head.desc") %></p>
  </div>
</section>

<main>
  <div class="list-col">
<% if (linked > 0) { %>
    <div class="limit">
      <%= pageTxt.text("care.recommend.limit.max", maxLink) %>
      <%= pageTxt.text("care.recommend.limit.now", linked) %>
      <% if (linked >= maxLink) { %><%= pageTxt.text("care.recommend.limit.full") %><% } %>
    </div>
<% } %>

    <div class="sortbar">
      <span class="cnt">모두 <b><%= list.size() %></b>명</span>
      <div class="tabs">
        <a class="<%= "score".equals(sort) ? "on" : "" %>"
           href="?request_no=<%=reqNo%>&sort=score">점수 순</a>
        <a class="<%= "star".equals(sort) ? "on" : "" %>"
           href="?request_no=<%=reqNo%>&sort=star">평점 순</a>
        <a class="<%= "pay".equals(sort) ? "on" : "" %>"
           href="?request_no=<%=reqNo%>&sort=pay">금액 낮은 순</a>
      </div>
    </div>

<% if (list.size() == 0) { %>

    <%-- ═══ 추천이 0명일 때 ═══
         일정 기준(요일 50% · 시각 50%)에 못 미치는 돌보미는 RecommendMgr 에서
         아예 빠지므로, 조건이 까다로운 요청서는 추천이 0명일 수 있다.
         빈 화면만 두면 보호자는 무엇을 해야 할지 모른다.        --%>
    <div class="none-box">
      <h3><%= pageTxt.text("care.recommend.none.title") %></h3>
      <p><%= pageTxt.text("care.recommend.none.desc") %></p>
      <div class="why3">
        <%= pageTxt.text("care.recommend.none.tips") %>
      </div>
      <div class="bl2">
        <a class="btn btn-primary" href="<%=request.getContextPath()%>/care/requestForm.jsp?request_no=<%=reqNo%>">요청서 고치기</a>
        <a class="btn btn-ghost" href="<%=request.getContextPath()%>/care/caregiverList.jsp">돌보미 직접 찾아보기</a>
      </div>
    </div>

<% } else {
     for (int i = 0; i < list.size(); i++) {
         RecommendBean r = list.get(i);

         /* 이유 문장은 RecommendMgr 가 " · " 로 이어 붙여 저장해 둔 것이다.
            화면에서는 조각으로 나눠 표시한다. */
         String[] why = (r.getReason() == null || r.getReason().length() == 0)
                      ? new String[0] : r.getReason().split(" · ");
%>
    <div class="cg">
      <div class="rank<%= i < 3 ? " top" : "" %>"><%= i + 1 %></div>
      <%-- 사진을 올린 돌보미는 사진, 아니면 성 한 글자 아바타.
           사진 공개는 매칭 여부와 상관없다. 돌보미 본인이 올렸는지에만 달려 있다.
           매칭 확정 전에 가리는 것은 실명과 연락처다 (이름은 위에서 김○○ 로 나간다).
           주소를 고르는 일은 RecommendMgr 가 한다. 화면은 앞에 contextPath 만 붙인다. --%>
      <% String pimg = r.getPhotoSrc(); %>
      <% if (pimg != null) { %>
        <img class="av" src="<%=request.getContextPath()%><%= pimg %>" alt="">
      <% } else { %>
        <div class="av"><%= r.getMaskName().length() > 0 ? h(r.getMaskName().substring(0, 1)) : "?" %></div>
      <% } %>
      <div class="info">
        <h4><%= h(r.getMaskName()) %> 돌보미
          <% if ("EXCELLENT".equals(r.getMatchGrade())) { %>
            <span class="badge b-mint">우수</span>
          <% } %>
        </h4>
        <div class="m">
          <% if ("M".equals(r.getGender())) { %>남성 · <% } %>
          <% if ("F".equals(r.getGender())) { %>여성 · <% } %>
          <% if (r.getAgeRange() != null) { %><%= h(r.getAgeRange()) %> · <% } %>
          <%= h(r.getGu()) %>
          <% if (r.getCareerYear() > 0) { %> · 경력 <%= r.getCareerYear() %>년<% } %>
          <% if (r.getReviewCount() > 0) { %>
             · <b>★ <%= r.getAvgRating() %></b> (후기 <%= r.getReviewCount() %>)
          <% } else { %>
             · 후기 없음
          <% } %>
          <%-- 금액을 적지 않고 협의만 켜 둔 돌보미가 있다. 그때 0원이라고 쓰면 안 된다. --%>
          <% if (r.getPay() > 0) { %>
             · 시간당 <%= String.format("%,d", r.getPay()) %>원<%= "Y".equals(r.getPayNego()) ? " (협의 가능)" : "" %>
          <% } else { %>
             · 금액 협의
          <% } %>
        </div>
        <div class="why2">
          <% for (int k = 0; k < why.length; k++) { %>
            <span><%= h(why[k]) %></span>
          <% } %>
          <% if (r.getResponseRate() > 0) { %>
            <span class="gray">응답률 <%= r.getResponseRate() %>%</span>
          <% } %>
        </div>
      </div>
      <div class="sc">
        <div class="num"><%= r.getScore() %><small>점</small></div>
        <div class="lb">100점 만점</div>
        <a class="btn btn-primary btn-sm"
           href="<%=request.getContextPath()%>/care/caregiverProfile.jsp?id=<%= r.getCaregiverId() %>&request_no=<%=reqNo%>">프로필</a>
      </div>
    </div>
<%   }
   } %>
  </div>

  <div class="side-col">
    <div class="req-box">
      <h3><%= pageTxt.text("care.recommend.req.title") %></h3>
      <%-- req 는 위에서 본인 것인지 확인하고, 없거나 남의 것이면 돌려보냈다.
           그러니 여기서는 반드시 있다 --%>
      <dl>
        <dt>대상</dt>
        <dd><%
             String t = req.getTargetType();
             if ("SENIOR".equals(t))        out.print("어르신");
             else if ("DISABLED".equals(t)) out.print("장애인");
             else if ("INFANT".equals(t))   out.print("아이");
             else                           out.print(req.getTargetEtc() == null ? "기타" : h(req.getTargetEtc()));
             if (req.getAgeRange() != null) out.print(" (" + h(req.getAgeRange()) + ")");
           %></dd>

        <dt>지역</dt><dd><%= h(req.getGu()) %> <%= h(req.getDong()) %></dd>

        <dt>요일</dt>
        <dd><%
             String bit = req.getDayBit();
             StringBuffer sbDay = new StringBuffer();
             if (bit != null) {
                 for (int d = 0; d < bit.length() && d < 7; d++) {
                     if (bit.charAt(d) == '1') {
                         if (sbDay.length() > 0) sbDay.append(" · ");
                         sbDay.append(DAY_NAME[d]);
                     }
                 }
             }
             out.print(sbDay.length() == 0 ? "요일 지정 없음" : sbDay.toString());
           %></dd>

        <dt>시각</dt>
        <dd><%= req.getStartTime() == null ? "시각 지정 없음" : timeRange(req.getStartTime(), req.getEndTime()) %></dd>

        <dt>기간</dt>
        <dd><%= periodText(req.getCareType(), req.getCareTypeEtc(), req.getStartDate(), req.getEndDate()) %></dd>

        <dt>도움</dt>
        <dd><%
             if (helpList.size() == 0) out.print("지정 없음");
             for (int hi = 0; hi < helpList.size(); hi++) {
                 if (hi > 0) out.print(", ");
                 String hv = helpList.get(hi);
                 if ("기타".equals(hv) && helpEtc.length() > 0) hv = "기타(" + helpEtc + ")";
                 out.print(h(hv));
             }
           %></dd>

        <dt>상황</dt>
        <dd><%
             if (tagList.size() == 0) out.print("지정 없음");
             for (int g = 0; g < tagList.size(); g++) {
                 if (g > 0) out.print(", ");
                 String tn = tagName.get(tagList.get(g));
                 out.print(h(tn == null ? tagList.get(g) : tn));
             }
           %></dd>

        <dt>금액</dt>
        <dd><%= req.getPay() > 0 ? "시간당 " + String.format("%,d", req.getPay()) + "원" : "협의" %></dd>
      </dl>
      <a class="btn btn-ghost btn-sm"
         href="<%=request.getContextPath()%>/care/requestForm.jsp?request_no=<%=reqNo%>">요청서 고치기</a>
    </div>

    <%-- 이 상황에서 많이 빌린 용품 (STA-02) — 케어와 쉐어를 잇는 자리다.
         품목 이름을 누르면 용품 찾기로 넘어간다 (share/search.jsp). gu= 를 비워 보내 내 활동 지역이 아니라 부산 전체로 연다 --%>
    <div class="sit">
      <h3><%= pageTxt.text("care.recommend.sit.title") %></h3>
<% if (sitItem.size() == 0) { %>
      <p class="none"><%= pageTxt.text("care.recommend.sit.none") %><% if (tagList.size() == 0) { %> <%= pageTxt.text("care.recommend.sit.none.tag") %><% } %></p>
<% } else { %>
      <p><%= pageTxt.text("care.recommend.sit.desc") %></p>
<%   for (int v = 0; v < sitItem.size(); v++) {
         ProductBean sp = sitItem.get(v); %>
      <a class="it" href="<%=request.getContextPath()%>/share/search.jsp?gu=&keyword=<%= java.net.URLEncoder.encode(sp.getItemName(), "UTF-8") %>">
        <b><%= h(sp.getItemName()) %></b>
        <small><%= sp.getRentalCount() %>회<%= sp.getAgencyCount() > 0 ? " · " + sp.getAgencyCount() + "곳에서 대여 가능" : "" %></small>
      </a>
<%   } %>
<% } %>
    </div>

    <div class="bars">
      <h3><%= pageTxt.text("care.recommend.bars.title") %></h3>
      <p><%= pageTxt.text("care.recommend.bars.desc") %></p>
      <div class="b"><span>일정</span><i><b style="width:100%"></b></i><em>28</em></div>
      <div class="b"><span>업무</span><i><b style="width:86%"></b></i><em>24</em></div>
      <div class="b"><span>상황 경험</span><i><b style="width:50%"></b></i><em>14</em></div>
      <div class="b"><span>평점</span><i><b style="width:50%"></b></i><em>14</em></div>
      <div class="b"><span>신뢰·응답</span><i><b style="width:54%"></b></i><em>15</em></div>
      <div class="b"><span>선호 성별</span><i><b style="width:18%"></b></i><em>5</em></div>
      <p style="margin:12px 0 0">
        <%= pageTxt.text("care.recommend.bars.note") %></p>
    </div>
  </div>
</main>

<%@ include file="/inc/bottom.jsp" %>
