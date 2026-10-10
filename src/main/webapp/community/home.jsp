<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.common.*" %>
<%@ page import="careshare.community.*" %>
<%!
	/* 화면에 찍기 전에 HTML 특수문자를 바꾼다. 다른 회원이 적은 글자로 스크립트가 실행되지 않게 (10월 6일 추가)
	   아래에서 붙이는 boardRows.jspf 도 이 h() 를 쓴다. 조각은 세 번 붙으므로 거기서 선언하면 겹친다 */
	static String h(String v) {
		if (v == null) return "";
		return v.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;").replace("'", "&#39;");
	}
%>
<%
/* 화면 17 · 커뮤니티 홈   담당 : 케어 ① (팀장)
   기능 : CMU-01, CMU-09 / 테이블 : board, board_tag, tag, answer
   ── 커뮤니티가 케어와 쉐어를 잇는 자리다. 상황 태그를 누르면 같은 태그의
      열린 요청서(케어)와 관련 물품(쉐어)으로 넘어갈 수 있다.
   ── 게시판 분류는 시연 데이터와 같은 QNA / STORY / INFO / REVIEW 를 쓴다. */
request.setAttribute("menu",  "community");
request.setAttribute("title", "커뮤니티");

BoardMgr mgr = new BoardMgr();
TagMgr   tMgr = new TagMgr();
Vector<BoardBean>  hot    = mgr.listHot(5);            // 도움됐어요 많은 순
Vector<BoardBean>  noAns  = mgr.listNoAnswer(5);       // 채택된 답변이 없는 질문 (CMU-09)
Vector<TagBean>    tags   = tMgr.listPopularTag(8);    // 글이 많은 상황 태그
Vector<AnswerBean> rank   = mgr.listTopAnswerer(7, 5); // 이번 주 답변을 많이 하신 분

/* 로그인한 회원이면 돌봄 프로필(대상·관심 태그)에 맞춘 글을 먼저 보여 준다 (CMU-01).
   프로필이 없거나 비회원이면 최근 글을 보여 준다. */
String loginId = (String) session.getAttribute("idKey");
Vector<BoardBean> mine = new Vector<BoardBean>();
if (loginId != null) mine = mgr.listForMember(loginId, 5);
boolean custom = (mine.size() > 0);
if (!custom) mine = mgr.listRecent(5);

/* 게시글 분류 — board_category 표에서 읽는다. 화면에 글자를 박아 두지 않는다.
   이름을 고치거나 분류를 늘리고 줄일 때 표 한 줄만 바꾸면 여기가 따라 바뀐다. */
Vector<BoardCategoryBean> catList = mgr.getCategoryList();

/* 아래에서 세 번 붙이는 boardRows.jspf 가 줄마다 분류 이름을 찾는 데 쓴다 */
request.setAttribute("catMap", mgr.getCategoryMap());

/* ★ 화면 안내 문구는 DB(site_text)에서 읽는다 (10월 6일 수정, 돌봄 찾기 홈과 같은 방식).
     관리자로 들어오면 오른쪽 아래 "문구 고치기" 로 화면에서 바로 고친다 (inc/bottom.jsp).
     boardRows.jspf 의 "아직 글이 없습니다" 도 여기 pageTxt 를 쓴다.
     게시판 분류 카드(질문·겪은 이야기·정보·물품 후기)는 이미 board_category 표에서 읽는다. */
PageText pageTxt = new PageText("community/home", "ADMIN".equals(session.getAttribute("typeKey")));
%>
<%@ include file="/inc/top.jsp" %>

<style>
main{width:1200px;margin:0 auto;padding:32px 0 80px}
.cat{display:grid;grid-template-columns:repeat(4,1fr);gap:14px;margin-bottom:30px}
.cc{background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);padding:22px;
  text-decoration:none;color:inherit;display:block;box-shadow:0 5px 18px rgba(35,66,61,.035)}
.cc:hover{border-color:#c7e2dc}
.cc h3{margin:0 0 6px;font-size:16px}
.cc p{margin:0 0 12px;font-size:13px;color:var(--sub);line-height:1.6}
.cc .n{font-size:13px;color:var(--mint-dark);font-weight:700}
.two{display:flex;gap:22px;align-items:flex-start}
.mcol{flex:1;min-width:0}
.scol{width:320px;flex:none}
.sec{margin-bottom:28px}
.sec-h{display:flex;align-items:baseline;margin-bottom:13px}
.sec-h h2{margin:0;font-size:18px;letter-spacing:-.03em}
.sec-h a{margin-left:auto;font-size:13px;color:var(--mint-dark);text-decoration:none}
.plist{background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);overflow:hidden;box-shadow:0 5px 18px rgba(35,66,61,.035)}
.p{display:flex;gap:14px;align-items:flex-start;padding:17px 22px;border-bottom:1px solid #f0f4f3;
  text-decoration:none;color:inherit}
.p:last-child{border-bottom:0}
.p:hover{background:#fbfdfc}
.p .t{flex:1;min-width:0}
.p .t b{font-size:15px;display:block;margin-bottom:5px}
.p .t .tg{display:flex;flex-wrap:wrap;gap:5px;margin-bottom:6px}
.p .t .tg span{background:var(--mint-soft);color:var(--mint-dark);border-radius:var(--r-pill);
  padding:3px 9px;font-size:11px;font-weight:700}
.p .t small{font-size:12px;color:#9ba7a4}
.p .n2{flex:none;text-align:center;width:52px}
.p .n2 b{display:block;font-size:17px;font-weight:800;color:var(--mint-dark);line-height:1.3}
.p .n2 small{font-size:11px;color:#9ba7a4}
.box{background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);padding:20px 22px;margin-bottom:16px;box-shadow:0 5px 18px rgba(35,66,61,.035)}
.box h3{margin:0 0 13px;font-size:15px}
.tg2{display:flex;flex-wrap:wrap;gap:7px}
.tg2 a{border:1px solid #dce9e5;background:#fff;border-radius:var(--r-pill);padding:7px 14px;
  font-size:13px;color:#5b6b68;text-decoration:none}
.tg2 a:hover{border-color:var(--mint);color:var(--mint-dark)}
.tg2 a small{color:#9ba7a4;margin-left:4px}
.link-note{background:var(--mint-soft);border-radius:var(--r-sm);padding:13px 15px;font-size:13px;
  color:#2c7d70;line-height:1.7;margin-top:13px}
.rk{display:flex;gap:11px;align-items:center;padding:9px 0;border-bottom:1px solid #f4f7f6;
  text-decoration:none;color:inherit}
.rk:last-child{border-bottom:0}
.rk i{font-style:normal;font-weight:800;color:#c3cfcc;width:16px;flex:none;font-size:14px}
.rk i.top{color:var(--mint)}
.rk span{flex:1;min-width:0;font-size:14px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.rk b{flex:none;font-size:12px;color:#9ba7a4;font-weight:400}
</style>

<section class="page-head">
  <div class="page-head-inner">
    <h1><%= pageTxt.text("community.home.head.title") %></h1>
    <p><%= pageTxt.text("community.home.head.desc") %></p>
  </div>
</section>

<main>
  <div class="cat">
<% for (int i = 0; i < catList.size(); i++) {
       BoardCategoryBean bc = catList.get(i); %>
    <a class="cc" href="<%=request.getContextPath()%>/community/list.jsp?cat=<%= bc.getCategory() %>">
      <h3><%= bc.getCatName() %></h3><p><%= bc.getCatDesc() %></p><div class="n">글 <%= mgr.countCategory(bc.getCategory()) %></div></a>
<% } %>
  </div>

  <div class="two">
    <div class="mcol">
      <div class="sec">
        <div class="sec-h">
          <h2><%= pageTxt.text(custom ? "community.home.mine.title" : "community.home.recent.title") %></h2>
          <a href="<%=request.getContextPath()%>/community/list.jsp?sort=new">더 보기</a>
        </div>
<% if (custom) { %>
        <p style="margin:-6px 0 12px;font-size:13px;color:var(--sub)">
          <%= pageTxt.text("community.home.mine.note") %></p>
<% } else if (loginId != null) { %>
        <p style="margin:-6px 0 12px;font-size:13px;color:var(--sub)">
          <%= pageTxt.text("community.home.recent.note") %>
          <a href="<%=request.getContextPath()%>/mypage/index.jsp?tab=profile" style="color:var(--mint-dark)">돌봄 프로필 정하기</a></p>
<% } %>
        <div class="plist">
<%   request.setAttribute("rows", mine); request.setAttribute("num", "comment"); %>
<%@ include file="/WEB-INF/jspf/boardRows.jspf" %>
        </div>
      </div>

      <div class="sec">
        <div class="sec-h">
          <h2><%= pageTxt.text("community.home.hot.title") %></h2>
          <a href="<%=request.getContextPath()%>/community/list.jsp?sort=helpful">더 보기</a>
        </div>
        <div class="plist">
<%   request.setAttribute("rows", hot); request.setAttribute("num", "helpful"); %>
<%@ include file="/WEB-INF/jspf/boardRows.jspf" %>
        </div>
      </div>

      <div class="sec">
        <div class="sec-h">
          <h2><%= pageTxt.text("community.home.noans.title") %></h2>
          <a href="<%=request.getContextPath()%>/community/list.jsp?cat=QNA&sort=noans">더 보기</a>
        </div>
        <div class="plist">
<%   request.setAttribute("rows", noAns); request.setAttribute("num", "comment"); %>
<%@ include file="/WEB-INF/jspf/boardRows.jspf" %>
        </div>
      </div>
    </div>

    <div class="scol">
      <div class="box">
        <h3><%= pageTxt.text("community.home.write.title") %></h3>
        <a class="btn btn-primary" style="width:100%"
           href="<%=request.getContextPath()%>/community/write.jsp">글 쓰기</a>
        <p style="font-size:12px;color:#9ba7a4;line-height:1.7;margin:11px 0 0">
          <%= pageTxt.text("community.home.write.note") %>
        </p>
      </div>

      <div class="box">
        <h3><%= pageTxt.text("community.home.tag.title") %></h3>
        <div class="tg2">
<% for (int i = 0; i < tags.size(); i++) { TagBean t = tags.get(i); %>
          <a href="<%=request.getContextPath()%>/community/list.jsp?tag=<%= t.getTagCode() %>"><%= t.getTagName() %> <small><%= t.getUseCount() %></small></a>
<% } %>
        </div>
        <div class="link-note">
          <%= pageTxt.text("community.home.tag.note") %>
        </div>
      </div>

      <div class="box">
        <h3><%= pageTxt.text("community.home.rank.title") %></h3>
<% if (rank.size() == 0) { %>
        <p style="font-size:13px;color:#9ba7a4;margin:0"><%= pageTxt.text("community.home.rank.none") %></p>
<% }
   for (int i = 0; i < rank.size(); i++) {
       AnswerBean a = rank.get(i);
       String who = "CAREGIVER".equals(a.getWriterType()) ? " 돌보미"
                  : "USER".equals(a.getWriterType())      ? " 보호자" : ""; %>
        <div class="rk"><i class="<%= i < 3 ? "top" : "" %>"><%= i + 1 %></i><span><%= h(a.getWriterName()) %><%= who %></span><b><%= a.getAnswerCount() %></b></div>
<% } %>
      </div>
    </div>
  </div>
</main>

<%@ include file="/inc/bottom.jsp" %>
