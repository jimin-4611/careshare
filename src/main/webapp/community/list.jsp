<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.community.*" %>
<%
/* 화면 18 · 게시글 목록   담당 : 케어 ②
   기능 : CMU-02, CMU-03, CMU-11, CMU-12 / 테이블 : board, board_tag, tag, answer, helpful
   ── 수업 ch15 계층형 게시판의 목록과 같은 구조(번호·제목·글쓴이·날짜·조회).
      다만 답글 들여쓰기는 상세 화면(19)의 answer 에서 한다. */
request.setAttribute("menu",  "community");
request.setAttribute("title", "게시글 목록");

String cat  = request.getParameter("cat");
String tag  = request.getParameter("tag");
String sort = request.getParameter("sort");
if (sort == null) sort = "new";
int nowPage = 1;
try { nowPage = Integer.parseInt(request.getParameter("nowPage")); } catch (Exception e2) {}

/* TODO (케어 ②)
   BoardMgr mgr = new BoardMgr();
   Vector<BoardBean> list = mgr.listBoard(cat, tag, sort, keyword, nowPage);
   int total = mgr.countBoard(cat, tag, keyword);
   // 목록 쿼리에서 답변 수와 도움됐어요 수를 함께 가져온다(화면에서 다시 세지 않는다) */
%>
<%@ include file="/inc/top.jsp" %>

<style>
main{width:1100px;margin:0 auto;padding:30px 0 80px}
.tg2{display:flex;flex-wrap:wrap;gap:7px;margin-bottom:18px}
.tg2 a{border:1px solid #dce9e5;background:#fff;border-radius:var(--r-pill);padding:8px 15px;
  font-size:13px;color:#5b6b68;text-decoration:none}
.tg2 a.on{background:var(--mint-soft);border-color:var(--mint);color:var(--mint-dark);font-weight:700}
.bar2{display:flex;align-items:center;gap:12px;margin-bottom:14px}
.bar2 .cnt{font-size:14px;color:var(--sub)}
.bar2 .cnt b{color:var(--text);font-weight:800}
.bar2 .tabs{margin-left:auto}
.bar2 .srch{display:flex;gap:8px}
.bar2 .srch select{height:40px;width:96px}
.bar2 .srch input{height:40px;width:190px;border:1px solid #dce9e5;border-radius:var(--r-sm);
  padding:0 13px;font-size:14px;outline:0}
.tb{background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);overflow:hidden;box-shadow:0 5px 18px rgba(35,66,61,.035)}
table.list .c{text-align:center;color:var(--sub);font-size:13px}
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
      <b><%= "QUESTION".equals(cat) ? "질문"
           : "STORY".equals(cat)    ? "겪은 이야기"
           : "INFO".equals(cat)     ? "정보"
           : "REVIEW".equals(cat)   ? "물품 후기" : "전체 글" %></b></div>
    <h1>게시글 목록</h1>
    <p>같은 상황을 겪은 분들의 글을 찾아보세요.</p>
  </div>
</section>

<main>
  <div class="tg2">
    <a class="<%= tag==null?"on":"" %>" href="?cat=<%= cat==null?"":cat %>">전체</a>
    <a class="<%= "1".equals(tag)?"on":"" %>" href="?tag=1">치매 초기</a>
    <a class="<%= "2".equals(tag)?"on":"" %>" href="?tag=2">거동 불편</a>
    <a class="<%= "3".equals(tag)?"on":"" %>" href="?tag=3">퇴원 후 회복기</a>
    <a class="<%= "4".equals(tag)?"on":"" %>" href="?tag=4">재활 중</a>
    <a class="<%= "5".equals(tag)?"on":"" %>" href="?tag=5">와상 상태</a>
    <a class="<%= "6".equals(tag)?"on":"" %>" href="?tag=6">혼자 계심</a>
  </div>

  <div class="bar2">
    <span class="cnt">모두 <b>142</b>건</span>
    <div class="tabs">
      <a class="<%= "new".equals(sort)?"on":"" %>"     href="?sort=new">최신 순</a>
      <a class="<%= "helpful".equals(sort)?"on":"" %>" href="?sort=helpful">도움됨 순</a>
      <a class="<%= "hit".equals(sort)?"on":"" %>"     href="?sort=hit">조회 순</a>
      <a class="<%= "noans".equals(sort)?"on":"" %>"   href="?sort=noans">답변 없는 글</a>
    </div>
    <form class="srch" method="get">
      <select name="field">
        <option value="title">제목</option>
        <option value="content">내용</option>
        <option value="writer">글쓴이</option>
      </select>
      <input type="text" name="keyword" placeholder="검색어">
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
      <%-- TODO : for (BoardBean b : list) { ... } --%>
      <tr>
        <td class="c">229</td>
        <td class="ti">
          <span class="tgs"><span>퇴원 후 회복기</span><span>재활 중</span></span>
          <a href="<%=request.getContextPath()%>/community/read.jsp?board_no=229">퇴원하시고 집에서 재활을 하는데 방문 재활이 되나요?</a>
          <span class="cat2">질문 · 답변 기다리는 중</span>
        </td>
        <td class="c">한○○</td>
        <td class="c">09-23</td>
        <td class="c">14</td>
        <td class="c">0</td>
      </tr>
      <tr>
        <td class="c">228</td>
        <td class="ti">
          <span class="tgs"><span>치매 초기</span></span>
          <a href="<%=request.getContextPath()%>/community/read.jsp?board_no=228">같은 말씀을 계속 하실 때 어떻게 받아 드리나요</a>
          <span class="ans">[7]</span>
          <span class="cat2">겪은 이야기</span>
        </td>
        <td class="c">김○○ 돌보미</td>
        <td class="c">09-22</td>
        <td class="c">186</td>
        <td class="c">23</td>
      </tr>
      <tr>
        <td class="c">227</td>
        <td class="ti">
          <span class="tgs"><span>와상 상태</span></span>
          <a href="<%=request.getContextPath()%>/community/read.jsp?board_no=227">야간에만 돌봐 주실 분을 구할 수 있을까요</a>
          <span class="cat2">질문 · 답변 기다리는 중</span>
        </td>
        <td class="c">조○○</td>
        <td class="c">09-22</td>
        <td class="c">47</td>
        <td class="c">1</td>
      </tr>
      <tr>
        <td class="c">226</td>
        <td class="ti">
          <span class="tgs"><span>거동 불편</span></span>
          <a href="<%=request.getContextPath()%>/community/read.jsp?board_no=226">휠체어 빌릴 때 폭을 꼭 재 보세요 (현관에 안 들어갔습니다)</a>
          <span class="ans">[12]</span>
          <span class="cat2">물품 후기</span>
        </td>
        <td class="c">박○○</td>
        <td class="c">09-21</td>
        <td class="c">412</td>
        <td class="c">35</td>
      </tr>
      <tr>
        <td class="c">225</td>
        <td class="ti">
          <a href="<%=request.getContextPath()%>/community/read.jsp?board_no=225">부산시 노인맞춤돌봄서비스 신청 방법 정리</a>
          <span class="ans">[5]</span>
          <span class="cat2">정보</span>
        </td>
        <td class="c">최○○ 돌보미</td>
        <td class="c">09-20</td>
        <td class="c">298</td>
        <td class="c">29</td>
      </tr>
      </tbody>
    </table>
  </div>

  <div class="wb">
    <a class="btn btn-primary" href="<%=request.getContextPath()%>/community/write.jsp?cat=<%= cat==null?"":cat %>">글 쓰기</a>
  </div>

  <div class="pager">
    <a href="?nowPage=<%= nowPage>1?nowPage-1:1 %>">이전</a>
    <a class="on" href="?nowPage=1">1</a><a href="?nowPage=2">2</a><a href="?nowPage=3">3</a>
    <a href="?nowPage=<%= nowPage+1 %>">다음</a>
  </div>
</main>

<%@ include file="/inc/bottom.jsp" %>
