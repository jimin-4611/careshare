<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="java.net.URLEncoder" %>
<%@ page import="careshare.common.*" %>
<%@ page import="careshare.community.*" %>
<%!
	static String h(String v) {
		if (v == null) return "";
		return v.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;");
	}
	static String enc(String v) {
		try { return URLEncoder.encode(v, "UTF-8"); } catch (Exception e) { return ""; }
	}
%>
<%
/* 화면 18 · 게시글 목록   담당 : 케어 ②
   기능 : CMU-02, CMU-03, CMU-11, CMU-12 / 테이블 : board, board_tag, tag, answer, helpful
   ── 수업 ch15 게시판 목록과 같은 구조(번호·제목·글쓴이·날짜·조회).
      분류 · 태그(상황/물품) · 지역 · 정렬 · 검색(제목/내용/글쓴이/태그) 을 한 화면에서 건다.
   ── 태그는 태그 코드(tag=S01)로 받는다. 커뮤니티 홈의 태그 링크와 같다.
   ── 태그를 고르면 위쪽에 그 태그의 요약(글 수 · 활동 돌보미 · 열린 요청서 · 인기 물품)이 나온다 (CMU-12). */
request.setAttribute("menu",  "community");
request.setAttribute("title", "게시글 목록");

BoardMgr mgr = new BoardMgr();
TagMgr tMgr = new TagMgr();

/* 분류는 board_category 표에 있는 것만 쓴다 (화면에 글자를 박아 두지 않는다) */
Vector<BoardCategoryBean> cats = mgr.getCategoryList();
HashMap<String, String> catMap = mgr.getCategoryMap();

String cat = request.getParameter("cat");
if (cat != null && !catMap.containsKey(cat)) cat = null;

/* 공지만 모아 보기 — notice=Y. 공지는 분류와 상관없이 모이므로 분류는 받지 않는다 */
boolean notice = "Y".equals(request.getParameter("notice"));
if (notice) cat = null;

/* 태그 코드는 글자·숫자·밑줄만 받고, 없는 코드면 뺀다 */
String tag = request.getParameter("tag");
TagBean tagBean = null;
if (tag != null && tag.matches("[A-Za-z0-9_]+")) tagBean = tMgr.getTag(tag);
if (tagBean == null) tag = null;

String gu = request.getParameter("gu");
String[] guOpt = { "해운대구","수영구","남구","동래구","연제구","부산진구","금정구","북구",
                   "사상구","사하구","강서구","서구","중구","동구","영도구","기장군" };
if (gu != null && !Arrays.asList(guOpt).contains(gu)) gu = null;

String sort = request.getParameter("sort");
if (!"helpful".equals(sort) && !"hit".equals(sort) && !"noans".equals(sort)) sort = "new";

String field = request.getParameter("field");
if (!"title".equals(field) && !"content".equals(field) && !"writer".equals(field) && !"tag".equals(field)) field = "all";
String keyword = request.getParameter("keyword");
if (keyword != null) keyword = keyword.trim();
if (keyword != null && keyword.length() > 50) keyword = keyword.substring(0, 50);
if (keyword != null && keyword.length() == 0) keyword = null;

int nowPage = 1;
try { nowPage = Integer.parseInt(request.getParameter("nowPage")); } catch (Exception e2) {}
final int PER = 10;

int total = mgr.countBoard(cat, tag, gu, sort, field, keyword, notice);
int totalPage = Math.max(1, (total + PER - 1) / PER);
if (nowPage < 1) nowPage = 1;
if (nowPage > totalPage) nowPage = totalPage;
Vector<BoardBean> list = mgr.listBoard(cat, tag, gu, sort, field, keyword, notice, (nowPage - 1) * PER, PER);

/* 링크마다 붙일 조건. 정렬·쪽은 뺀 것(cond) / 태그까지 뺀 것(condNoTag) */
String qCat   = (cat == null) ? "" : "&cat=" + enc(cat);
String qTag   = (tag == null) ? "" : "&tag=" + enc(tag);
String qGu    = (gu  == null) ? "" : "&gu=" + enc(gu);
String qSrch  = (keyword == null) ? "" : "&field=" + field + "&keyword=" + enc(keyword);
String qNotice = notice ? "&notice=Y" : "";
String cond      = qCat + qTag + qGu + qSrch + qNotice;
String condNoTag = qCat + qGu + qSrch + qNotice;
String condNoCat = qTag + qGu + qSrch;            // 분류를 고르면 공지 모아 보기는 풀린다

Vector<TagBean> sitTags  = tMgr.listTag("SITUATION");
Vector<TagBean> itemTags = tMgr.listTag("ITEM");

/* CMU-12 태그 요약 */
int[] sum = null;
Vector<String[]> prod = null;
if (tag != null) {
	sum  = mgr.getTagSummary(tag);
	prod = mgr.listTagProduct(tag, 3);
}
boolean isSit = tagBean != null && "SITUATION".equals(tagBean.getTagKind());

String myGu = (String) session.getAttribute("guKey");      // 로그인한 회원의 구 — "우리 동네" 버튼에 쓴다
%>
<% PageText pageTxt = new PageText("community/list", "ADMIN".equals(session.getAttribute("typeKey"))); %>
<%@ include file="/inc/top.jsp" %>

<style>
main{width:1100px;margin:0 auto;padding:30px 0 80px}
.cats{display:flex;gap:8px;margin-bottom:12px}
.cats a{padding:9px 18px;border:1px solid var(--line);border-radius:var(--r-sm);background:#fff;font-size:14px;color:#5b6b68;text-decoration:none}
.cats a.on{background:var(--mint);border-color:var(--mint);color:#fff;font-weight:700}
.tg2{display:flex;flex-wrap:wrap;gap:7px;margin-bottom:10px;align-items:center}
.tg2 .k{font-size:12px;color:var(--sub);width:46px}
.tg2 a{border:1px solid #dce9e5;background:#fff;border-radius:var(--r-pill);padding:7px 14px;
  font-size:13px;color:#5b6b68;text-decoration:none}
.tg2 a.on{background:var(--mint-soft);border-color:var(--mint);color:var(--mint-dark);font-weight:700}
.sum{display:flex;gap:14px;background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);padding:18px 22px;
  margin:6px 0 18px;box-shadow:0 5px 18px rgba(35,66,61,.035);flex-wrap:wrap}
.sum .it{flex:1;min-width:150px}
.sum .it span{display:block;font-size:12px;color:var(--sub);margin-bottom:4px}
.sum .it b{font-size:20px;font-weight:800;color:#263b37}
.sum .it small{font-size:12px;color:var(--sub);font-weight:400;margin-left:4px}
.sum .it a{font-size:12px;color:var(--mint-dark);margin-left:8px}
.bar2{display:flex;align-items:center;gap:12px;margin:16px 0 14px;flex-wrap:wrap}
.bar2 .cnt{font-size:14px;color:var(--sub)}
.bar2 .cnt b{color:var(--text);font-weight:800}
.bar2 .tabs{margin-left:auto;margin-bottom:0}
.bar2 .srch{display:flex;gap:8px}
.bar2 .srch select{height:40px;width:96px}
.bar2 .srch input{height:40px;width:190px;border:1px solid #dce9e5;border-radius:var(--r-sm);
  padding:0 13px;font-size:14px;outline:0}
.loc{display:flex;gap:8px;align-items:center;margin-bottom:8px}
.loc select{height:38px;width:130px}
.tb{background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);overflow:hidden;box-shadow:0 5px 18px rgba(35,66,61,.035)}
table.list .c{text-align:center;color:var(--sub);font-size:13px}
table.list tr.nt td{background:#fffaf0}
table.list tbody tr.nt:hover td{background:#fffaf0;filter:brightness(.95)}      /* 마우스를 올리면 공지 배경색이 조금 어두워진다 (새 색을 쓰지 않고 같은 색을 어둡게) */
table.list tr.nt td.c:first-child{color:var(--mint-dark);font-weight:800}
table.list .ti a{color:inherit;text-decoration:none;font-weight:600}
table.list .ti a:hover{color:var(--mint-dark)}
table.list .ti .tgs{display:inline-flex;gap:5px;margin-right:7px;vertical-align:1px}
table.list .ti .tgs span{background:var(--mint-soft);color:var(--mint-dark);border-radius:var(--r-pill);
  padding:2px 8px;font-size:11px;font-weight:700}
table.list .ti .ans{color:var(--mint-dark);font-weight:800;font-size:13px;margin-left:6px}
table.list .ti .cat2{font-size:12px;color:#9ba7a4;display:block;margin-top:4px}
.wb{display:flex;justify-content:flex-end;margin-top:16px}
</style>

<section class="page-head">
  <div class="page-head-inner">
    <div class="crumb">커뮤니티 &nbsp;›&nbsp;
      <b><%= cat != null ? h(catMap.get(cat)) : "전체 글" %></b></div>
    <h1><%= tagBean != null ? pageTxt.text("community.list.head.title.tag", "{tag}", h(tagBean.getTagName())) : pageTxt.text("community.list.head.title") %></h1>
    <p><%= pageTxt.text("community.list.head.desc") %></p>
  </div>
</section>

<main>
  <div class="cats">
    <a class="<%= cat == null && !notice ? "on" : "" %>" href="?sort=<%=sort%><%=qTag%><%=qGu%><%=qSrch%>">전체</a>
    <a class="<%= notice ? "on" : "" %>" href="?notice=Y&sort=<%=sort%><%=qTag%><%=qGu%><%=qSrch%>">공지</a>
<% for (BoardCategoryBean cb : cats) { %>
    <a class="<%= cb.getCategory().equals(cat) ? "on" : "" %>" href="?cat=<%=enc(cb.getCategory())%>&sort=<%=sort%><%=qTag%><%=qGu%><%=qSrch%>"><%=h(cb.getCatName())%></a>
<% } %>
  </div>

  <div class="tg2">
    <span class="k">상황</span>
    <a class="<%= tag == null ? "on" : "" %>" href="?sort=<%=sort%><%=condNoTag%>">전체</a>
<% for (TagBean t : sitTags) { %>
    <a class="<%= t.getTagCode().equals(tag) ? "on" : "" %>" href="?sort=<%=sort%><%=condNoTag%>&tag=<%=enc(t.getTagCode())%>"><%=h(t.getTagName())%></a>
<% } %>
  </div>
<% if (itemTags.size() > 0) { %>
  <div class="tg2">
    <span class="k">물품</span>
<%   for (TagBean t : itemTags) { %>
    <a class="<%= t.getTagCode().equals(tag) ? "on" : "" %>" href="?sort=<%=sort%><%=condNoTag%>&tag=<%=enc(t.getTagCode())%>"><%=h(t.getTagName())%></a>
<%   } %>
  </div>
<% } %>

<% if (tagBean != null && sum != null) { %>
  <div class="sum">
    <div class="it"><span>이 태그가 붙은 글</span><b><%=sum[0]%></b><small>건</small></div>
<%   if (isSit) { %>
    <div class="it"><span>이 상황 경험이 있는 활동 돌보미</span><b><%=sum[1]%></b><small>명</small>
      <% if (sum[1] > 0) { %><a href="<%=request.getContextPath()%>/care/caregiverList.jsp?exp=<%=enc(tag)%>">보기</a><% } %></div>
    <div class="it"><span>지금 모집 중인 요청서</span><b><%=sum[2]%></b><small>건</small>
      <% if (sum[2] > 0) { %><a href="<%=request.getContextPath()%>/care/requestList.jsp?tag=<%=enc(tag)%>">보기</a><% } %></div>
<%   } %>
    <div class="it"><span>이 태그의 인기 물품 · 대여 가능</span>
<%   if (prod == null || prod.size() == 0) { %>
      <small style="margin-left:0"><%= pageTxt.text("community.list.sum.noreview") %></small>
<%   } else { for (String[] pr : prod) { %>
      <div style="font-size:14px;font-weight:700;margin-top:3px"><%=h(pr[0])%><small>후기 <%=pr[1]%> · 대여 가능 <%=pr[2]%>대</small></div>
<%   } } %>
    </div>
  </div>
<% } %>

  <div class="loc">
    <form method="get" style="display:flex;gap:8px;align-items:center;margin:0">
      <input type="hidden" name="sort" value="<%=sort%>">
<% if (notice) { %><input type="hidden" name="notice" value="Y"><% } %>
<% if (cat != null) { %><input type="hidden" name="cat" value="<%=h(cat)%>"><% } %>
<% if (tag != null) { %><input type="hidden" name="tag" value="<%=h(tag)%>"><% } %>
<% if (keyword != null) { %><input type="hidden" name="field" value="<%=field%>"><input type="hidden" name="keyword" value="<%=h(keyword)%>"><% } %>
      <select name="gu" onchange="this.form.submit()">
        <option value="">부산 전체</option>
<% for (String g : guOpt) { %>
        <option <%= g.equals(gu) ? "selected" : "" %>><%=g%></option>
<% } %>
      </select>
<% if (myGu != null && !"".equals(myGu) && !myGu.equals(gu)) { %>
      <a class="btn btn-ghost btn-sm" href="?sort=<%=sort%><%=qCat%><%=qTag%><%=qNotice%>&gu=<%=enc(myGu)%>">우리 동네(<%=h(myGu)%>)만 보기</a>
<% } %>
    </form>
  </div>

  <div class="bar2">
    <span class="cnt"><% if (notice) { %><%= pageTxt.text("community.list.notice.count", total) %><% } else { %>모두 <b><%=total%></b>건<% } %></span>
    <div class="tabs">
      <a class="<%= "new".equals(sort)?"on":"" %>"     href="?sort=new<%=cond%>">최신 순</a>
      <a class="<%= "helpful".equals(sort)?"on":"" %>" href="?sort=helpful<%=cond%>">도움됨 순</a>
      <a class="<%= "hit".equals(sort)?"on":"" %>"     href="?sort=hit<%=cond%>">조회 순</a>
      <a class="<%= "noans".equals(sort)?"on":"" %>"   href="?sort=noans<%=cond%>">해결 안 된 질문</a>
    </div>
    <form class="srch" method="get">
      <input type="hidden" name="sort" value="<%=sort%>">
<% if (notice) { %><input type="hidden" name="notice" value="Y"><% } %>
<% if (cat != null) { %><input type="hidden" name="cat" value="<%=h(cat)%>"><% } %>
<% if (tag != null) { %><input type="hidden" name="tag" value="<%=h(tag)%>"><% } %>
<% if (gu != null) { %><input type="hidden" name="gu" value="<%=h(gu)%>"><% } %>
      <select name="field">
        <option value="all"     <%= "all".equals(field) ? "selected" : "" %>>제목+내용</option>
        <option value="title"   <%= "title".equals(field) ? "selected" : "" %>>제목</option>
        <option value="content" <%= "content".equals(field) ? "selected" : "" %>>내용</option>
        <option value="writer"  <%= "writer".equals(field) ? "selected" : "" %>>글쓴이</option>
        <option value="tag"     <%= "tag".equals(field) ? "selected" : "" %>>태그</option>
      </select>
      <input type="text" name="keyword" maxlength="50" placeholder="검색어" value="<%= keyword == null ? "" : h(keyword) %>">
      <button type="submit" class="btn btn-ghost">찾기</button>
    </form>
  </div>

  <div class="tb">
    <table class="list">
      <thead>
        <tr>
          <th style="width:64px">번호</th>
          <th>제목</th>
          <th style="width:130px">글쓴이</th>
          <th style="width:104px">날짜</th>
          <th style="width:66px">조회</th>
          <th style="width:72px">도움됨</th>
        </tr>
      </thead>
      <tbody>
<% if (list.size() == 0) { %>
      <tr><td colspan="6" class="c" style="padding:46px 0">조건에 맞는 글이 없습니다.</td></tr>
<% } %>
<%
for (BoardBean b : list) {
  String catName = catMap.get(b.getCategory()) == null ? b.getCategory() : catMap.get(b.getCategory());
  boolean qna = "QNA".equals(b.getCategory());
  int replyCnt = qna ? b.getAnswerCount() : b.getCommentCount();
  String day = (b.getRegDate() == null || b.getRegDate().length() < 10) ? "" : b.getRegDate().substring(5, 10);
  String state = "";
  if (qna) state = (b.getPickAnswerNo() > 0 || "SOLVED".equals(b.getStatus())) ? " · 해결됨" : (b.getAnswerCount() == 0 ? " · 댓글 기다리는 중" : "");
%>
      <tr<%= "PINNED".equals(b.getStatus()) ? " class=\"nt\"" : "" %>>
        <td class="c"><%= "PINNED".equals(b.getStatus()) ? "공지" : String.valueOf(b.getBoardNo()) %></td>
        <td class="ti">
<%   if (b.getTagNames() != null && b.getTagNames().length() > 0) { String[] tn = b.getTagNames().split(","); %>
          <span class="tgs"><% for (int k = 0; k < tn.length && k < 3; k++) { %><span><%=h(tn[k])%></span><% } %></span>
<%   } %>
          <a href="<%=request.getContextPath()%>/community/read.jsp?board_no=<%=b.getBoardNo()%>"><%=h(b.getTitle())%></a>
<%   if (replyCnt > 0) { %><span class="ans">[<%=replyCnt%>]</span><% } %>
          <span class="cat2"><%=h(catName)%><%=state%></span>
        </td>
        <td class="c"><%=h(b.getWriterName())%></td>
        <td class="c"><%=day%></td>
        <td class="c"><%=b.getHit()%></td>
        <td class="c"><%=b.getHelpfulCount()%></td>
      </tr>
<% } %>
      </tbody>
    </table>
  </div>
  <div class="wb">
    <a class="btn btn-primary" href="<%=request.getContextPath()%>/community/write.jsp<%= cat == null ? "" : "?cat=" + enc(cat) %>">글 쓰기</a>
  </div>

<% if (list.size() > 0) { %>
  <div class="pager">
<%   /* 페이지 번호는 1~10, 11~20 처럼 10개씩 묶어서 보여 준다. 이전·다음은 묶음 단위로 옮기고, 맨처음·맨끝은 첫·끝 페이지로 간다
        (돌보미 찾기 caregiverList.jsp 와 같은 방식) */
     int from = ((nowPage - 1) / 10) * 10 + 1, to = Math.min(totalPage, from + 9);
     String pg = "?sort=" + sort + cond + "&nowPage=";
     if (nowPage > 1) { %><a href="<%=pg%>1">맨처음</a><% }
     if (from > 1) { %><a href="<%=pg%><%=from - 1%>">이전</a><% }
     for (int p = from; p <= to; p++) { %><a class="<%= p == nowPage ? "on" : "" %>" href="<%=pg%><%=p%>"><%=p%></a><% }
     if (to < totalPage) { %><a href="<%=pg%><%=to + 1%>">다음</a><% }
     if (nowPage < totalPage) { %><a href="<%=pg%><%=totalPage%>">맨끝</a><% } %>
  </div>
<% } %>
</main>

<%@ include file="/inc/bottom.jsp" %>
