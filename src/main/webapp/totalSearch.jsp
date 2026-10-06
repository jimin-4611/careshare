<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.common.*" %>
<%@ page import="careshare.share.*" %>
<%@ page import="careshare.community.*" %>
<%!
	/* 화면에 찍기 전에 HTML 특수문자를 바꾼다. 다른 회원이 적은 글자로 스크립트가 실행되지 않게 (10월 6일 추가) */
	static String h(String v) {
		if (v == null) return "";
		return v.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;").replace("'", "&#39;");
	}
%>
<%
/* ════════════════════════════════════════════════════════════════
   통합 검색 결과      담당 : 케어 ① (팀장)
   기능 : SCH-06 통합 검색 (메인 화면 1에서 이어짐) / 테이블 : tag, product, item, agency, board (조회만)

   검색어 하나로 세 영역을 한 번에 보여 준다.
     상황 태그 — 요청서 작성의 태그 자동 제안(MAT-02)과 같은 단어 사전으로 찾는다.
                 "밤에 잠을 안 주무세요" 처럼 문장으로 적어도 태그를 찾아 준다.
                 태그를 누르면 같은 태그의 열린 요청서(케어)와 게시글(커뮤니티)로 간다.
     용품      — 품목명 · 제조사 · 모델명. 승인된 기관의 물품만.
     커뮤니티  — 글 제목 · 내용. 신고로 가려진 글은 빼고.
   돌보미는 이름으로 찾지 않는다. 개인정보라서, 대신 태그로 열린 요청서를 잇는다.
   ★ 돌보미를 찾으려는 분은 돌보미 검색(SCH-05, care/caregiverList.jsp)으로 안내한다 (10월 6일 추가)
     결과 아래 "돌보미" 칸, 결과가 없을 때 안내 문구, 상황 태그 줄의 "경험 있는 돌보미" 버튼.
     caregiverList 는 exp=태그코드 로 그 상황 경험이 있는 돌보미를 걸러 준다.
   각 영역의 "더 보기" 는 그 영역의 검색 화면으로 검색어를 넘긴다.
   ════════════════════════════════════════════════════════════════ */
request.setAttribute("menu",  "");
request.setAttribute("title", "통합 검색");

String q = request.getParameter("q");
if (q == null) q = "";
q = q.trim();
if (q.length() > 50) q = q.substring(0, 50);           // 너무 긴 검색어는 자른다

/* 화면에 다시 찍을 때 쓰는 값. 따옴표나 < 로 태그를 깨뜨리지 못하게 바꾼다 */
String qHtml = q.replace("&", "&amp;").replace("\"", "&quot;").replace("<", "&lt;").replace(">", "&gt;");
/* 주소 뒤에 붙일 값 */
String qUrl  = java.net.URLEncoder.encode(q, "UTF-8");

Vector<TagBean>     tags     = new Vector<TagBean>();
Vector<ProductBean> products = new Vector<ProductBean>();
Vector<BoardBean>   boards   = new Vector<BoardBean>();
int productTotal = 0, boardTotal = 0;

/* 게시글 분류 이름표 — board_category 표에서 한 번에 읽어 둔다.
   아래 목록에서 줄마다 조회하지 않기 위한 것이다.
   검색어가 없으면 목록도 없으므로 빈 채로 둔다. */
HashMap<String, String> catMap = new HashMap<String, String>();

if (q.length() > 0) {
	tags         = new TagMgr().matchTag(q);
	TotalSearchMgr sMgr = new TotalSearchMgr();
	products     = sMgr.searchProduct(q, 5);
	productTotal = sMgr.countProduct(q);
	BoardMgr bMgr = new BoardMgr();
	boards       = bMgr.searchBoard(q, 5);
	boardTotal   = bMgr.countSearch(q);
	catMap       = bMgr.getCategoryMap();
}
boolean nothing = (q.length() > 0 && tags.size() == 0 && productTotal == 0 && boardTotal == 0);

/* ★ 화면 안내 문구는 DB(site_text)에서 읽는다 (10월 6일 수정, 돌봄 찾기 홈과 같은 방식).
     관리자로 들어오면 오른쪽 아래 "문구 고치기" 로 화면에서 바로 고친다 (inc/bottom.jsp).
     안내 문장 가운데 끼어 있던 "돌보미 검색" 링크는 문구 아래 따로 둔다 (문구만 DB 에 두기 위해). */
PageText pageTxt = new PageText("search", "ADMIN".equals(session.getAttribute("typeKey")));
String cgLink = request.getContextPath() + "/care/caregiverList.jsp";
%>
<%@ include file="/inc/top.jsp" %>

<style>
main{width:1000px;margin:0 auto;padding:30px 0 80px}
.sbar{display:flex;gap:10px;margin-bottom:26px}
.sbar input{flex:1;height:50px;border:1px solid #cfe3de;border-radius:var(--r-pill);padding:0 22px;font-size:16px;background:#fff}
.sbar button{height:50px;padding:0 28px}
.sec{margin-bottom:30px}
.sec-h{display:flex;align-items:baseline;margin-bottom:12px}
.sec-h h2{margin:0;font-size:18px;letter-spacing:-.03em}
.sec-h h2 small{font-size:13px;color:var(--sub);font-weight:400;margin-left:6px}
.sec-h a{margin-left:auto;font-size:13px;color:var(--mint-dark);text-decoration:none}
.tagbox{background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);padding:18px 22px}
.tagrow{display:flex;align-items:center;gap:12px;padding:10px 0;border-bottom:1px solid #f0f4f3}
.tagrow:last-child{border-bottom:0}
.tagrow .nm{font-weight:700;color:var(--mint-dark);min-width:140px}
.tagrow .nm small{font-weight:400;color:#9ba7a4;margin-left:4px}
.tagrow .go{margin-left:auto;display:flex;gap:8px}
.list{background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);overflow:hidden}
.row{display:flex;gap:14px;align-items:center;padding:15px 22px;border-bottom:1px solid #f0f4f3;text-decoration:none;color:inherit}
.row:last-child{border-bottom:0}
.row:hover{background:#fbfdfc}
.row .t{flex:1;min-width:0}
.row .t b{display:block;font-size:15px;margin-bottom:4px}
.row .t small{font-size:13px;color:var(--sub)}
.row .n{flex:none;text-align:right;font-size:13px;color:var(--sub)}
.row .n b{display:block;font-size:16px;color:var(--mint-dark)}
.none{padding:26px 22px;color:#9ba7a4;font-size:14px}
.help{background:var(--mint-soft);border-radius:var(--r-md);padding:16px 20px;font-size:14px;color:#2c7d70;line-height:1.8}
.help .go{display:inline-block;margin-top:6px;font-weight:700;color:var(--mint-dark);text-decoration:none}
</style>

<section class="page-head">
  <div class="page-head-inner">
    <h1><%= pageTxt.text("search.head.title") %></h1>
    <p><%= pageTxt.text("search.head.desc") %></p>
  </div>
</section>

<main>
  <form class="sbar" method="get" action="<%=request.getContextPath()%>/totalSearch.jsp">
    <input type="text" name="q" value="<%= qHtml %>" maxlength="50"
           placeholder="예 : 휠체어, 치매 초기, 밤에 잠을 안 주무세요" autofocus>
    <button type="submit" class="btn btn-primary">검색</button>
  </form>

<% if (q.length() == 0) { %>
  <div class="help">
    <%= pageTxt.text("search.guide") %><br>
    <a class="go" href="<%= cgLink %>">돌보미 검색 바로가기 ›</a>
  </div>

<% } else if (nothing) { %>
  <div class="help">
    <%-- {q} 자리에 검색어가 굵게 들어간다. qHtml 은 위에서 특수문자를 바꾼 값이다 --%>
    <%= pageTxt.text("search.nothing", "{q}", "<b>" + qHtml + "</b>") %><br>
    <a class="go" href="<%= cgLink %>">돌보미 검색 바로가기 ›</a>
  </div>

<% } else { %>
  <%-- ═══ 상황 태그 — 케어와 커뮤니티를 잇는다 ═══ --%>
  <div class="sec">
    <div class="sec-h"><h2><%= pageTxt.text("search.tag.title") %><small><%= tags.size() %>개</small></h2></div>
    <div class="tagbox">
<%   if (tags.size() == 0) { %>
      <div style="font-size:14px;color:#9ba7a4"><%= pageTxt.text("search.tag.none") %></div>
<%   }
     for (int i = 0; i < tags.size(); i++) {
         TagBean t = tags.get(i);
         boolean sit = "SITUATION".equals(t.getTagKind()); %>
      <div class="tagrow">
        <span class="nm">#<%= h(t.getTagName()) %><small><%= sit ? "상황" : "물품" %></small></span>
        <span style="font-size:13px;color:var(--sub)">관련 글 <%= t.getUseCount() %>개</span>
        <span class="go">
<%       if (sit) { %>
          <a class="btn btn-ghost btn-sm" href="<%=request.getContextPath()%>/care/requestList.jsp?tag=<%= t.getTagCode() %>">열린 요청서</a>
          <a class="btn btn-ghost btn-sm" href="<%=request.getContextPath()%>/care/caregiverList.jsp?exp=<%= t.getTagCode() %>">경험 있는 돌보미</a>
<%       } %>
          <a class="btn btn-ghost btn-sm" href="<%=request.getContextPath()%>/community/list.jsp?tag=<%= t.getTagCode() %>">관련 글</a>
        </span>
      </div>
<%   } %>
    </div>
  </div>

  <%-- ═══ 용품 ═══ --%>
  <div class="sec">
    <div class="sec-h">
      <h2><%= pageTxt.text("search.item.title") %><small><%= productTotal %>건</small></h2>
<%   if (productTotal > products.size()) { %>
      <a href="<%=request.getContextPath()%>/share/search.jsp?keyword=<%= qUrl %>">용품 찾기에서 더 보기 ›</a>
<%   } %>
    </div>
    <div class="list">
<%   if (products.size() == 0) { %>
      <div class="none"><%= pageTxt.text("search.item.none") %></div>
<%   }
     for (int i = 0; i < products.size(); i++) {
         ProductBean p = products.get(i); %>
      <a class="row" href="<%=request.getContextPath()%>/share/agencyDetail.jsp?agency_no=<%= p.getAgencyNo() %>">
        <span class="t">
          <b><%= h(p.getItemName()) %><%= p.getModelName() == null ? "" : " · " + h(p.getModelName()) %></b>
          <small><%= h(p.getAgencyName()) %> · <%= h(p.getAgencyGu()) %>
            &nbsp;|&nbsp; 월 <%= p.getRentFee() == 0 ? "무료" : String.format("%,d", p.getRentFee()) + "원" %>
            <%= "Y".equals(p.getBenefitYn()) ? " &nbsp;|&nbsp; 장기요양 급여 적용" : "" %></small>
        </span>
        <span class="n"><b><%= p.getAvailableCount() %></b><%= p.getAvailableCount() > 0 ? "대 대여 가능" : "지금은 없음" %></span>
      </a>
<%   } %>
    </div>
  </div>

  <%-- ═══ 커뮤니티 ═══ --%>
  <div class="sec">
    <div class="sec-h">
      <h2><%= pageTxt.text("search.board.title") %><small><%= boardTotal %>건</small></h2>
<%   if (boardTotal > boards.size()) { %>
      <a href="<%=request.getContextPath()%>/community/list.jsp?keyword=<%= qUrl %>">게시글 더 보기 ›</a>
<%   } %>
    </div>
    <div class="list">
<%   if (boards.size() == 0) { %>
      <div class="none"><%= pageTxt.text("search.board.none") %></div>
<%   }
     for (int i = 0; i < boards.size(); i++) {
         BoardBean b = boards.get(i);
         String c = b.getCategory();
         String cName = (catMap.get(c) != null) ? catMap.get(c) : c; %>
      <a class="row" href="<%=request.getContextPath()%>/community/read.jsp?board_no=<%= b.getBoardNo() %>">
        <span class="t">
          <b><%= h(b.getTitle()) %></b>
          <small><%= h(cName) %> · <%= h(b.getWriterName()) %> · <%= b.getRegDate().substring(0, 10) %>
            · 답변 <%= b.getAnswerCount() %> · 댓글 <%= b.getCommentCount() %></small>
        </span>
        <span class="n"><b><%= b.getHelpfulCount() %></b>도움됨</span>
      </a>
<%   } %>
    </div>
  </div>

  <%-- ═══ 돌보미 — 이름으로 찾지 않고 돌보미 검색으로 안내한다 (SCH-06) ═══ --%>
  <div class="sec">
    <div class="sec-h">
      <h2><%= pageTxt.text("search.cg.title") %></h2>
      <a href="<%= cgLink %>">돌보미 검색으로 가기 ›</a>
    </div>
    <div class="help">
      <%= pageTxt.text("search.cg.desc") %>
    </div>
  </div>
<% } %>
</main>

<%@ include file="/inc/bottom.jsp" %>
