<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.common.*" %>
<%@ page import="careshare.care.*" %>
<%@ page import="careshare.share.*" %>
<%@ page import="careshare.community.*" %>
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
%>
<%
/* ════════════════════════════════════════════════════════════════
   화면 1 · 메인        담당 : 케어 ① (팀장)
   기능 : 돌봄·용품 바로가기, 통합 검색(SCH-06), 상황 태그 탐색
   테이블 : tag, caregiver, product, board (전부 조회만)
   ════════════════════════════════════════════════════════════════ */

request.setAttribute("menu",  "");
request.setAttribute("title", "돌봄과 용품을 한 곳에서");

/* 상황 태그는 관리자가 등록해 둔 것을 읽어 온다 (sql/tag.sql).
   글이 많이 달린 순서로 여덟 개만 보여 준다. */
TagMgr tagMgr = new TagMgr();
Vector<TagBean> hotTags = tagMgr.listPopularTag(8);

/* ── "케어쉐어에서 찾고 있어요" 세 칸 ──
   CARE 칸   : 돌보미로 로그인했으면 자기 활동 지역·돌봄 대상에 맞는 열린 요청서,
                 보호자로 로그인했으면 내 모집 중 요청서에 맞는 돌보미 1위 (MAT-04 추천 결과).
                   요청서가 여럿이면 칸 오른쪽 위에서 고른다 (?req=요청서 번호),
                 그 밖에는(비로그인·모집 중 요청서 없음) 전체에서 우수 등급·평점 순으로 돌보미 한 명.
                 돌보미에게 돌보미를 보여 줄 이유가 없어서 갈랐다.
   인기 용품   : 누적 대여가 가장 많은 품목
   미해결 질문 : 채택된 답변이 없는 질문 (CMU-09) */
RecommendMgr recMgr = new RecommendMgr();
Vector<RecommendBean> topCgv = new Vector<RecommendBean>();
boolean cgvFit = false;
/* 보호자 : 모집 중인 내 요청서 가운데 고른 것(없으면 가장 최근 것)의 추천 결과를 점수 순으로 읽어
   1위를 보여 준다. 추천 결과는 요청서를 저장할 때 RecommendMgr.makeRecommend 가 미리 만들어 둔다.
   ★ req 값은 주소창에서 바꿀 수 있으므로 내 모집 중 요청서 번호일 때만 쓴다. */
Vector<CareRequestBean> myReqs = new Vector<CareRequestBean>();
CareRequestBean selReq = null;
if (session.getAttribute("idKey") != null && "USER".equals(session.getAttribute("typeKey"))) {
	myReqs = new RequestMgr().listByMember((String) session.getAttribute("idKey"), "RECRUIT");
	String reqParam = request.getParameter("req");
	for (int i = 0; i < myReqs.size(); i++) {
		if (String.valueOf(myReqs.get(i).getRequestNo()).equals(reqParam)) selReq = myReqs.get(i);
	}
	if (selReq == null && myReqs.size() > 0) selReq = myReqs.get(0);
	if (selReq != null) {
		topCgv = recMgr.listRecommend(selReq.getRequestNo(), null);
		cgvFit = (topCgv.size() > 0);
	}
}
/* 돌보미로 로그인했으면 CARE 칸을 돌보미 쪽으로 바꾼다.
   조건은 RequestMgr.listOpenSearch 의 fitId 가 건다 — 그 돌보미의 활동 지역과
   돌봄 대상·가능 요일에 맞고 지금 모집 중이며 먼저 제안을 받는 요청서만 골라 온다.
   ★ 가능 요일(fitDay)까지 넘겨야 화면 9-2(requestList.jsp 78줄)와 조건이 같아진다.
     안 넘기면 요일이 안 맞는 요청서가 메인에 떴다가, 눌러 들어간 목록에는 없다. */
Vector<CareRequestBean> fitReq = new Vector<CareRequestBean>();
if (session.getAttribute("idKey") != null && "CAREGIVER".equals(session.getAttribute("typeKey"))) {
	String myCgvId = (String) session.getAttribute("idKey");
	CaregiverBean myCgv = new CaregiverMgr().getCaregiver(myCgvId);
	fitReq = new RequestMgr().listOpenSearch(null, null, null, null, myCgvId,
	             (myCgv == null ? null : myCgv.getDayBit()), null, myCgvId, 0, 1);
}

/* 보여 줄 요청서도 없고 맞는 돌보미도 없으면 돌보미 한 명을 고른다.
   보호자면 돌봄 프로필(마이페이지에서 정한 돌봄 대상·지역)에 맞는 돌보미를 먼저 찾는다 — 돌봄 찾기 홈(care/home.jsp)과 같은 기준.
   맞는 사람이 없거나 비로그인이면 예전처럼 전체에서 고른다 (10월 6일 수정 — 전에는 돌봄 프로필을 고쳐도 메인이 그대로였다).
   보호자가 요청서를 골랐는데 맞는 돌보미가 없을 때는 고르지 않는다 (다른 사람을 "맞는 돌보미" 로 보이면 안 된다) */
if (fitReq.size() == 0 && topCgv.size() == 0 && selReq == null) {
	if ("USER".equals(session.getAttribute("typeKey")))
		topCgv = recMgr.listForProfile((String) session.getAttribute("idKey"), 1);
	if (topCgv.size() == 0) topCgv = recMgr.listForProfile(null, 1);
}

Vector<ProductBean> hotItem = new TotalSearchMgr().listPopularProduct(1);
Vector<BoardBean>   openQna = new BoardMgr().listNoAnswer(3);

/* ── 위쪽 안내 띠 ──
   approve : 돌보미·기관이 로그인했는데 아직 승인 전이거나 반려된 경우 (loginProc 가 보낸다, MEM-04)
   suspended : 정지 회원이 로그인한 경우 (loginProc 가 보낸다, ADM-04)
   leave   : 탈퇴를 마친 경우 (leaveProc 가 보낸다, MEM-07) */
String approve  = request.getParameter("approve");
String suspended = request.getParameter("suspended");
String noticeTx = null, noticeLink = null, noticeBtn = null;
boolean noticeWarn = false;
String sessType = (String) session.getAttribute("typeKey");
String who      = "AGENCY".equals(sessType) ? "기관" : "돌보미";
String joinPage = "AGENCY".equals(sessType) ? "/member/agencyJoin.jsp" : "/member/caregiverJoin.jsp";
/* ★ 화면 안내 문구는 DB(site_text)에서 읽는다 (10월 6일 수정, 돌봄 찾기 홈과 같은 방식).
     관리자로 들어오면 오른쪽 아래 "문구 고치기" 로 화면에서 바로 고친다 (inc/bottom.jsp).
     위쪽 안내 띠(승인 대기·반려·정지·탈퇴)는 상황에 따라 바뀌는 처리 결과라 코드에 남긴다.
     오른쪽 그림(hero-visual)의 돌보미 카드도 그림이라 그대로 둔다. */
PageText pageTxt = new PageText("index", "ADMIN".equals(sessType));

if ("1".equals(suspended) && session.getAttribute("idKey") != null) {
	noticeTx = "이용이 정지된 계정입니다. 글쓰기·신청이 제한됩니다.";
} else if (approve != null && session.getAttribute("idKey") != null) {
	if ("PENDING".equals(approve)) {
		noticeTx = who + " 등록을 관리자가 확인하고 있습니다. 승인되면 알림으로 알려 드리며, 그 전에는 추천과 검색에 나오지 않습니다.";
	} else if ("REJECTED".equals(approve)) {
		String[] ap = new MemberMgr().getApprove((String) session.getAttribute("idKey"), sessType);
		noticeTx = who + " 등록이 반려되었습니다."
		         + (ap[1] == null ? "" : " 사유 : " + h(ap[1]))
		         + " 내용을 고쳐 다시 내 주세요.";
		noticeWarn = true;  noticeLink = joinPage;  noticeBtn = "등록 내용 고치기";
	} else if ("NONE".equals(approve)) {
		noticeTx = "아직 " + who + " 등록을 마치지 않으셨습니다. 등록을 마치셔야 서비스를 쓰실 수 있습니다.";
		noticeLink = joinPage;  noticeBtn = who + " 등록하기";
	}
} else if ("1".equals(request.getParameter("leave"))) {
	noticeTx = "탈퇴가 처리되었습니다. 그동안 케어쉐어를 이용해 주셔서 고맙습니다.";
}
%>
<%@ include file="/inc/top.jsp" %>

<style>
/* 이 화면 전용 — 공통 규칙은 careshare.css 에 있다 */
.hero{
    background:linear-gradient(135deg,#eefaf7 0%,#f8fcfb 58%,#f1f7f6 100%);
    border-bottom:1px solid #edf3f1;
  }
.hero-inner{
    width:1200px;
    margin:0 auto;
    min-height:410px;
    display:flex;
    align-items:center;
    position:relative;
    overflow:hidden;
  }
.hero-copy{width:610px;padding:55px 0 60px}
.eyebrow{
    display:inline-flex;align-items:center;gap:7px;
    padding:7px 12px;border-radius:20px;
    background:#dff5f0;color:#2d9788;font-size:12px;font-weight:700;
    margin-bottom:18px;
  }
.hero h1{
    margin:0;
    font-size:40px;line-height:1.28;letter-spacing:-.045em;
    font-weight:800;color:#263b37;
  }
.hero h1 span,.hero h1 b{color:var(--mint-dark)}
.hero p{
    margin:17px 0 28px;color:#6b7b77;font-size:16px;line-height:1.7;
  }
.search-icon{font-size:20px;color:#7c8b88;margin-right:12px}
.hero-visual{
    position:absolute;right:10px;bottom:0;width:470px;height:340px;
  }
.blob{
    position:absolute;right:18px;bottom:12px;width:390px;height:290px;
    background:#d8f2ed;border-radius:55% 45% 42% 58%/48% 50% 50% 52%;
    transform:rotate(-6deg);
  }
.visual-card{
    position:absolute;background:#fff;border:1px solid #e2eeeb;
    box-shadow:var(--shadow);border-radius:16px;padding:18px;
  }
.visual-main{right:35px;bottom:35px;width:295px}
.visual-mini{left:35px;top:62px;width:165px}
.vc-title{font-size:13px;font-weight:800;margin-bottom:13px}
.person{display:flex;align-items:center;gap:12px}
.avatar{width:43px;height:43px;border-radius:50%;background:#dff5f0;display:grid;place-items:center;font-size:20px}
img.avatar{object-fit:cover}   /* 사진일 때 비율이 틀어지지 않게 잘라서 채운다 */
.person b{font-size:13px}
.person small{display:block;color:#8a9694;margin-top:4px}
.stars{color:#e5b52f;font-size:12px;margin-top:10px}
.mini-line{height:8px;background:#edf3f1;border-radius:5px;margin:9px 0}
.mini-line.short{width:70%}
main{width:1200px;margin:0 auto;padding:48px 0 70px}
.section{margin-bottom:48px}
.shortcut-grid{display:grid;grid-template-columns:1fr 1fr;gap:18px}
.shortcut{
    background:#fff;border:1px solid var(--line);border-radius:20px;
    padding:28px 30px;display:flex;align-items:center;justify-content:space-between;
    min-height:145px;box-shadow:0 5px 18px rgba(35,66,61,.035);
    transition:.18s;
  }
.shortcut:hover{transform:translateY(-2px);box-shadow:var(--shadow)}
.shortcut .left{display:flex;gap:18px;align-items:center}
.shortcut-icon{
    width:64px;height:64px;border-radius:18px;display:grid;place-items:center;font-size:30px;
  }
.care .shortcut-icon{background:#e9f8f5}
.share .shortcut-icon{background:#f5f1ff}
.shortcut h3{margin:0 0 8px;font-size:18px}
.shortcut p{margin:0;color:var(--sub);font-size:14px;line-height:1.55}
.arrow{font-size:23px;color:#a2afac}
.tags{
    display:flex;flex-wrap:wrap;gap:10px;
  }
.tag{
    border:1px solid #dce9e5;background:#fff;color:#536360;
    border-radius:22px;padding:10px 16px;font-size:14px;
  }
.tag:hover{border-color:#9ed9cf;color:var(--mint-dark);background:var(--mint-soft)}
.three-grid{display:grid;grid-template-columns:repeat(3,1fr);gap:18px}
.panel{
    background:#fff;border:1px solid var(--line);border-radius:18px;
    padding:22px;min-height:225px;
  }
.panel-label{font-size:12px;color:var(--mint-dark);font-weight:800;margin-bottom:9px}
/* CARE 칸 머리 — 왼쪽 CARE, 오른쪽 요청서 고르기 */
.panel#care{transition:opacity .15s}
.care-head{display:flex;justify-content:space-between;align-items:center;gap:10px;margin-bottom:9px}
.care-head .panel-label{margin-bottom:0}
/* 요청서 고르기 — 브라우저 기본 모양을 지우고 민트색 알약 모양으로. 화살표는 그림으로 그린다 */
.care-req{-webkit-appearance:none;appearance:none;max-width:72%;height:30px;padding:0 30px 0 13px;
  font-family:inherit;font-size:12px;font-weight:700;color:var(--mint-dark);
  background:var(--mint-soft) url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 24 24' fill='none' stroke='%232d9788' stroke-width='2.6' stroke-linecap='round' stroke-linejoin='round'%3E%3Cpath d='m6 9 6 6 6-6'/%3E%3C/svg%3E") no-repeat right 11px center / 12px 12px;
  border:1px solid transparent;border-radius:999px;cursor:pointer;
  white-space:nowrap;overflow:hidden;text-overflow:ellipsis;transition:border-color .15s, box-shadow .15s}
.care-req:hover{border-color:#bfe4dc}
.care-req:focus{outline:none;border-color:var(--mint);box-shadow:0 0 0 3px rgba(45,151,136,.15)}
.care-req option{color:var(--text);font-weight:400;background:#fff}
.care-more{display:inline-block;margin-top:14px;font-size:13px;font-weight:700;color:var(--mint-dark);text-decoration:none}
.panel h3{font-size:17px;margin:0 0 18px}
.profile{display:flex;align-items:center;gap:12px;margin-bottom:15px}
.profile .avatar{width:46px;height:46px}
.profile-text b{font-size:14px}
.profile-text small{display:block;color:#8a9694;margin-top:4px}
.rating{font-size:13px;color:#d7aa25}
.info-row{display:flex;justify-content:space-between;border-top:1px solid #eef2f1;padding:10px 0 0;margin-top:9px;font-size:13px}
.info-row span:first-child{color:#8a9694}
.item-thumb{
    height:105px;border-radius:13px;background:linear-gradient(145deg,#edf7f5,#f7f5ef);
    display:grid;place-items:center;font-size:42px;margin-bottom:14px;
  }
.item-name{font-size:14px;font-weight:800}
.item-meta{font-size:13px;color:#899592;margin-top:5px}
.question{padding:11px 0;border-bottom:1px solid #edf1f0}
.question:last-child{border-bottom:0}
.question b{display:block;font-size:14px;margin-bottom:5px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.question span{font-size:11px;color:#8b9895}
.community-box{
    background:#fff;border:1px solid var(--line);border-radius:20px;
    padding:26px 28px;display:grid;grid-template-columns:1fr 1fr 1fr;gap:0;
  }
.community-col{padding:0 25px;border-right:1px solid #edf1f0}
.community-col:first-child{padding-left:0}
.community-col:last-child{border-right:0;padding-right:0}
.community-col h3{font-size:15px;margin:0 0 13px}
.community-col p{font-size:13px;color:#8a9694;line-height:1.65;margin:0 0 13px}
.text-link{font-size:13px;font-weight:700;color:var(--mint-dark)}
body.logged-in .guest-only{display:none}
body.logged-in .user-only{display:flex}
.user-only .name{color:var(--text);font-weight:700}
body.as-caregiver nav a.for-caregiver,
  body.as-agency    nav a.for-agency,
  body.as-admin     nav a.for-admin{display:inline-block}
@media(max-width:1220px){
    .header-inner,main,.hero-inner,.footer-inner{width:1100px}
.hero-visual{right:-20px}
.hero-copy{width:570px}
.search{width:550px}
}
/* 위 @media 는 원래 닫는 괄호가 없었다. 닫지 않으면 아래 규칙이 좁은 화면에서만 적용된다. */
.search-icon svg{display:block}
.avatar svg,.shortcut-icon svg,.item-thumb svg{display:block}
.notice-band{border-bottom:1px solid #9ed9cf;background:var(--mint-soft);color:var(--mint-dark)}
.notice-band.warn{background:#fdf1ee;border-color:#f1cdc0;color:#a8512e}
.notice-band div{width:1200px;margin:0 auto;padding:14px 0;font-size:14px;display:flex;gap:16px;align-items:center}
.notice-band span{flex:1}
</style>

<% if (noticeTx != null) { %>
<div class="notice-band<%= noticeWarn ? " warn" : "" %>"><div>
  <span><%= noticeTx %></span>
<%   if (noticeLink != null) { %>
  <a class="btn btn-primary btn-sm" href="<%=request.getContextPath()%><%= noticeLink %>"><%= noticeBtn %></a>
<%   } %>
</div></div>
<% } %>

<section class="hero">
  <div class="hero-inner">
    <div class="hero-copy">
      <div class="eyebrow"><%= pageTxt.text("main.hero.eyebrow") %></div>
      <h1><%= pageTxt.text("main.hero.title") %></h1>
      <p><%= pageTxt.text("main.hero.desc") %></p>

      <%-- 통합 검색 — 돌봄 상황 태그 · 용품 · 커뮤니티 글을 한 번에 찾는다 (totalSearch.jsp) --%>
      <form class="search" method="get" action="<%=request.getContextPath()%>/totalSearch.jsp">
        <span class="search-icon"><svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><circle cx="11" cy="11" r="7"/><path d="M20 20l-3.5-3.5"/></svg></span>
        <input type="text" name="q" maxlength="50" placeholder="돌봄, 용품, 커뮤니티를 검색해보세요">
        <button type="submit">검색</button>
      </form>
    </div>

    <div class="hero-visual" aria-hidden="true">
      <div class="blob"></div>
      <div class="visual-card visual-mini">
        <div class="vc-title">추천 돌보미</div>
        <div class="person">
          <div class="avatar"><svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="#2d9788" stroke-width="1.8" stroke-linecap="round"><circle cx="12" cy="8" r="4"/><path d="M4 21c0-4.4 3.6-7 8-7s8 2.6 8 7"/></svg></div>
          <div><b>김○○ 돌보미</b><small>해운대구 · 경력 5년</small></div>
        </div>
        <div class="stars">★★★★★ 4.9</div>
      </div>

      <div class="visual-card visual-main">
        <div class="vc-title">내 상황에 맞는 돌봄</div>
        <div class="mini-line"></div>
        <div class="mini-line short"></div>
        <div class="person" style="margin-top:16px">
          <div class="avatar"><svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="#2d9788" stroke-width="1.8" stroke-linecap="round"><circle cx="12" cy="8" r="4"/><path d="M4 21c0-4.4 3.6-7 8-7s8 2.6 8 7"/></svg></div>
          <div><b>조건에 맞는 돌보미를 찾아보세요</b><small>지역 · 일정 · 필요한 도움을 기준으로 추천</small></div>
        </div>
      </div>
    </div>
  </div>
</section>

<main>

  <!-- 설계서 11장 공통 메인: 돌봄·용품 바로가기 -->
  <section class="section">
    <div class="section-head">
      <div>
        <h2><%= pageTxt.text("main.go.title") %></h2>
        <p><%= pageTxt.text("main.go.desc") %></p>
      </div>
    </div>

    <div class="shortcut-grid">
      <a class="shortcut care" href="<%=request.getContextPath()%>/care/home.jsp">
        <div class="left">
          <div class="shortcut-icon"><svg width="30" height="30" viewBox="0 0 24 24" fill="none" stroke="#2d9788" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M12 20s-7-4.4-7-10a4 4 0 0 1 7-2.6A4 4 0 0 1 19 10c0 5.6-7 10-7 10z"/></svg></div>
          <div>
            <h3><%= pageTxt.text("main.go.care.title") %></h3>
            <p><%= pageTxt.text("main.go.care.desc") %></p>
          </div>
        </div>
        <div class="arrow">›</div>
      </a>

      <a class="shortcut share" href="<%=request.getContextPath()%>/share/search.jsp">
        <div class="left">
          <div class="shortcut-icon"><svg width="30" height="30" viewBox="0 0 24 24" fill="none" stroke="#7a64c8" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><circle cx="9" cy="4" r="1.6"/><path d="M9 7v6h6l3 6"/><path d="M9 10h5"/><circle cx="9.5" cy="16.5" r="4.5"/></svg></div>
          <div>
            <h3><%= pageTxt.text("main.go.share.title") %></h3>
            <p><%= pageTxt.text("main.go.share.desc") %></p>
          </div>
        </div>
        <div class="arrow">›</div>
      </a>
    </div>
  </section>

  <!-- 설계서의 상황 태그 연결 구조 -->
  <section class="section">
    <div class="section-head">
      <div>
        <h2><%= pageTxt.text("main.tag.title") %></h2>
        <p><%= pageTxt.text("main.tag.desc") %></p>
      </div>
      <a class="more" href="<%=request.getContextPath()%>/community/list.jsp">전체 태그 보기 ›</a>
    </div>

    <div class="tags">
      <% if (hotTags.size() == 0) { %>
        <span style="font-size:14px;color:#9ba7a4"><%= pageTxt.text("main.tag.none") %></span>
      <% } else {
           for (int i = 0; i < hotTags.size(); i++) {
               TagBean tg = hotTags.get(i);
      %>
        <a class="tag"
           href="<%=request.getContextPath()%>/community/list.jsp?tag=<%= tg.getTagCode() %>">#<%= h(tg.getTagName()) %></a>
      <%   }
         } %>
    </div>
  </section>

  <!-- 메인에서 연결되는 추천/인기/미해결 정보 -->
  <section class="section">
    <div class="section-head">
      <div>
        <h2><%= pageTxt.text("main.now.title") %></h2>
        <p><%= pageTxt.text("main.now.desc") %></p>
      </div>
    </div>

    <div class="three-grid">

      <%-- CARE : 돌보미면 나에게 맞는 요청서, 보호자면 고른 요청서에 맞는 돌보미 1위, 아니면 돌보미 한 명 --%>
      <div class="panel" id="care">
        <div class="care-head">
          <div class="panel-label">CARE</div>
<% if (myReqs.size() > 0) { %>
          <%-- 고르면 화면 전체를 다시 열지 않고 이 칸만 바꾼다 (아래 changeCareReq) --%>
          <select class="care-req" title="요청서 고르기" onchange="changeCareReq(this.value)">
<%   for (int i = 0; i < myReqs.size(); i++) {
       CareRequestBean mq = myReqs.get(i);
       String mt = "SENIOR".equals(mq.getTargetType())   ? "어르신"
                 : "DISABLED".equals(mq.getTargetType()) ? "장애가 있는 가족"
                 : "INFANT".equals(mq.getTargetType())   ? "영유아·아동" : "돌봄";
       String md = mq.getStartDate() == null || mq.getStartDate().length() < 10 ? ""
                 : " · " + mq.getStartDate().substring(5, 7) + "/" + mq.getStartDate().substring(8, 10) + " 부터"; %>
            <option value="<%= mq.getRequestNo() %>" <%= mq.getRequestNo() == selReq.getRequestNo() ? "selected" : "" %>><%= mt %> · <%= h(mq.getGu()) %><%= md %></option>
<%   } %>
          </select>
<% } %>
        </div>
<% if (fitReq.size() > 0) {
     CareRequestBean q = fitReq.get(0);
     String tgName = "SENIOR".equals(q.getTargetType())   ? "어르신"
                   : "DISABLED".equals(q.getTargetType()) ? "장애가 있는 가족"
                   : "INFANT".equals(q.getTargetType())   ? "영유아·아동" : "돌봄";
     String ctName = "ONEDAY".equals(q.getCareType())  ? "하루"
                   : "REGULAR".equals(q.getCareType()) ? "정기"
                   : (q.getCareTypeEtc() == null || "".equals(q.getCareTypeEtc()) ? "기타" : h(q.getCareTypeEtc()));
     String[] DAYNM = { "월", "화", "수", "목", "금", "토", "일" };
     StringBuffer sbDay = new StringBuffer();
     if (q.getDayBit() != null) {
         for (int d = 0; d < q.getDayBit().length() && d < 7; d++) {
             if (q.getDayBit().charAt(d) == '1') {
                 if (sbDay.length() > 0) sbDay.append(" · ");
                 sbDay.append(DAYNM[d]);
             }
         }
     }
     String hhmm = timeRange(q.getStartTime(), q.getEndTime()); %>
        <h3><%= pageTxt.text("main.care.req.title") %></h3>
        <%-- 위에서 "나에게 맞는 요청서" 라고 보여 줬으니, 눌렀을 때도 같은 조건(fit=Y)으로
             열려야 한다. 안 붙이면 전체 목록이 나와서 방금 본 요청서를 다시 찾아야 한다 --%>
        <a href="<%=request.getContextPath()%>/care/requestList.jsp?fit=Y" style="color:inherit;text-decoration:none">
        <div class="profile">
          <div class="avatar"><svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="#2d9788" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round"><path d="M14 3H7a2 2 0 0 0-2 2v14a2 2 0 0 0 2 2h10a2 2 0 0 0 2-2V8z"/><path d="M14 3v5h5"/><path d="M9 13h6"/><path d="M9 17h4"/></svg></div>
          <div class="profile-text">
            <b><%= tgName %> 돌봄 · <%= h(q.getGu()) %></b>
            <small><%= sbDay.length() == 0 ? "요일 협의" : sbDay.toString() %><%= hhmm.length() == 0 ? "" : " &nbsp;" + hhmm %></small>
          </div>
        </div>
        </a>
        <div class="rating" style="color:#8a9694"><%= q.getStartDate() %> 부터</div>
        <div class="info-row"><span>형태</span><span><%= ctName %></span></div>
        <div class="info-row"><span>금액</span><span><%= q.getPay() > 0 ? "시간당 " + String.format("%,d", q.getPay()) + "원" : "협의" %></span></div>
<% } else if (topCgv.size() == 0 && selReq != null) { %>
        <h3><%= pageTxt.text("main.care.fit.title") %></h3>
        <p style="font-size:13px;color:#8a9694"><%= pageTxt.text("main.care.fit.none") %></p>
        <a class="care-more" href="<%=request.getContextPath()%>/care/recommend.jsp?request_no=<%= selReq.getRequestNo() %>">추천 화면에서 보기 ›</a>
<% } else if (topCgv.size() == 0) { %>
        <h3><%= pageTxt.text("main.care.top.title") %></h3>
        <p style="font-size:13px;color:#8a9694"><%= pageTxt.text("main.care.top.none") %></p>
<% } else {
     RecommendBean cg = topCgv.get(0); %>
        <h3><%= pageTxt.text(cgvFit ? "main.care.fit.title" : "main.care.top.title") %></h3>
        <%-- 요청서에 맞는 돌보미면 프로필에서 그 요청서가 미리 골라져 있게 request_no 를 넘긴다 --%>
        <a href="<%=request.getContextPath()%>/care/caregiverProfile.jsp?id=<%= cg.getCaregiverId() %><%= cgvFit ? "&request_no=" + selReq.getRequestNo() : "" %>" style="color:inherit;text-decoration:none">
        <div class="profile">
          <%-- 사진을 올린 돌보미는 사진, 아니면 사람 모양 아이콘.
               주소를 고르는 일은 RecommendMgr 가 한다 --%>
          <% String pimg = cg.getPhotoSrc(); %>
          <% if (pimg != null) { %>
          <img class="avatar" src="<%=request.getContextPath()%><%= pimg %>" alt="">
          <% } else { %>
          <div class="avatar"><svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="#2d9788" stroke-width="1.8" stroke-linecap="round"><circle cx="12" cy="8" r="4"/><path d="M4 21c0-4.4 3.6-7 8-7s8 2.6 8 7"/></svg></div>
          <% } %>
          <div class="profile-text">
            <b><%= h(cg.getMaskName()) %> 돌보미<%= "EXCELLENT".equals(cg.getMatchGrade()) ? " · 우수" : "" %></b>
            <small><%= h(cg.getGu()) %><%= cg.getAgeRange() == null ? "" : " · " + h(cg.getAgeRange()) %></small>
          </div>
        </div>
        </a>
        <div class="rating"><%= cg.getReviewCount() > 0 ? "★ " + cg.getAvgRating() + " (후기 " + cg.getReviewCount() + ")" : "새 돌보미" %></div>
<%   if (cgvFit) { %>
        <div class="info-row"><span>추천 점수</span><span><b style="color:var(--mint-dark)"><%= cg.getScore() %>점</b> · <%= topCgv.size() %>명 중 1위</span></div>
<%   } %>
        <div class="info-row"><span>경력</span><span><%= cg.getCareerYear() %>년</span></div>
        <div class="info-row"><span>희망 금액</span><span><%= cg.getPay() > 0 ? "시간당 " + String.format("%,d", cg.getPay()) + "원" : "협의" %></span></div>
<%   if (cgvFit) { %>
        <a class="care-more" href="<%=request.getContextPath()%>/care/recommend.jsp?request_no=<%= selReq.getRequestNo() %>">추천 돌보미 모두 보기 ›</a>
<%   } else if ("USER".equals(session.getAttribute("typeKey"))) { %>
        <a class="care-more" href="<%=request.getContextPath()%>/care/requestForm.jsp">요청서를 쓰면 조건에 맞는 돌보미를 찾아 드립니다 ›</a>
<%   } %>
<% } %>
      </div>

      <%-- SHARE : 인기 용품 --%>
      <div class="panel">
        <div class="panel-label">SHARE</div>
        <h3><%= pageTxt.text("main.share.title") %></h3>
        <div class="item-thumb"><svg width="46" height="46" viewBox="0 0 24 24" fill="none" stroke="#7c9c95" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"><circle cx="9" cy="4" r="1.6"/><path d="M9 7v6h6l3 6"/><path d="M9 10h5"/><circle cx="9.5" cy="16.5" r="4.5"/></svg></div>
<% if (hotItem.size() == 0) { %>
        <div class="item-meta"><%= pageTxt.text("main.share.none") %></div>
<% } else {
     ProductBean hp = hotItem.get(0); %>
        <a href="<%=request.getContextPath()%>/totalSearch.jsp?q=<%= java.net.URLEncoder.encode(hp.getItemName(), "UTF-8") %>" style="color:inherit;text-decoration:none">
          <div class="item-name"><%= h(hp.getItemName()) %></div>
        </a>
        <div class="item-meta">누적 대여 <%= hp.getRentalCount() %>회 · 지금 대여 가능 기관 <%= hp.getAgencyCount() %>곳</div>
<% } %>
      </div>

      <%-- COMMUNITY : 미해결 질문 --%>
      <div class="panel">
        <div class="panel-label">COMMUNITY</div>
        <h3><%= pageTxt.text("main.qna.title") %></h3>
<% if (openQna.size() == 0) { %>
        <p style="font-size:13px;color:#8a9694"><%= pageTxt.text("main.qna.none") %></p>
<% }
   for (int i = 0; i < openQna.size(); i++) {
       BoardBean qb = openQna.get(i); %>
        <a class="question" style="display:block;color:inherit;text-decoration:none"
           href="<%=request.getContextPath()%>/community/read.jsp?board_no=<%= qb.getBoardNo() %>">
          <b><%= h(qb.getTitle()) %></b>
          <span><%= qb.getGu() == null ? "" : h(qb.getGu()) + " · " %>댓글 <%= qb.getCommentCount() %>개</span>
        </a>
<% } %>
      </div>

    </div>
  </section>

  <!-- 커뮤니티와 케어/쉐어의 연결 -->
  <section class="section">
    <div class="section-head">
      <div>
        <h2><%= pageTxt.text("main.cmu.title") %></h2>
        <p><%= pageTxt.text("main.cmu.desc") %></p>
      </div>
      <a class="more" href="<%=request.getContextPath()%>/community/home.jsp">커뮤니티 홈 ›</a>
    </div>

    <div class="community-box">
      <div class="community-col">
        <h3><%= pageTxt.text("main.cmu.info.title") %></h3>
        <p><%= pageTxt.text("main.cmu.info.desc") %></p>
        <a class="text-link" href="<%=request.getContextPath()%>/community/list.jsp?cat=INFO">게시글 보기 ›</a>
      </div>
      <div class="community-col">
        <h3><%= pageTxt.text("main.cmu.review.title") %></h3>
        <p><%= pageTxt.text("main.cmu.review.desc") %></p>
        <a class="text-link" href="<%=request.getContextPath()%>/community/list.jsp?cat=REVIEW">후기 보기 ›</a>
      </div>
      <div class="community-col">
        <h3><%= pageTxt.text("main.cmu.qna.title") %></h3>
        <p><%= pageTxt.text("main.cmu.qna.desc") %></p>
        <a class="text-link" href="<%=request.getContextPath()%>/community/list.jsp?cat=QNA">질문 보기 ›</a>
      </div>
    </div>
  </section>

</main>

<script>
/* CARE 칸 요청서 고르기
   같은 메인 화면을 ?req=번호 로 몰래 받아 와서 CARE 칸(#care)만 갈아 끼운다.
   화면 전체를 새로 열면 깜빡이고 스크롤이 움직이기 때문이다.
   주소창도 ?req=번호 로 바꿔 두어, 새로고침해도 고른 요청서가 그대로 나온다.
   받아 오지 못하면 예전처럼 화면을 통째로 연다. */
function changeCareReq(no) {
  var url  = '<%=request.getContextPath()%>/index.jsp?req=' + encodeURIComponent(no);
  var care = document.getElementById('care');
  care.style.opacity = '0.5';
  fetch(url)
    .then(function(res) { return res.text(); })
    .then(function(html) {
      var doc   = new DOMParser().parseFromString(html, 'text/html');
      var fresh = doc.getElementById('care');
      if (!fresh) { location.href = url; return; }
      care.innerHTML = fresh.innerHTML;
      care.style.opacity = '';
      history.replaceState(null, '', url);
    })
    .catch(function() { location.href = url; });
}
</script>

<%@ include file="/inc/bottom.jsp" %>
