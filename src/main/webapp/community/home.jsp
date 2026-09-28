<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.community.*" %>
<%
/* 화면 17 · 커뮤니티 홈   담당 : 케어 ① (팀장)
   기능 : BRD-01, TAG-01 / 테이블 : board, board_tag, tag, answer
   ── 커뮤니티가 케어와 쉐어를 잇는 자리다. 상황 태그를 누르면 같은 태그의
      열린 요청서(케어)와 관련 물품(쉐어)으로 넘어갈 수 있다. */
request.setAttribute("menu",  "community");
request.setAttribute("title", "커뮤니티");
/* TODO (케어 ①)
   BoardMgr mgr = new BoardMgr();
   Vector<BoardBean> hot    = mgr.listHot(5);        // 도움됐어요 많은 순
   Vector<BoardBean> recent = mgr.listRecent(8);
   Vector<BoardBean> noAns  = mgr.listNoAnswer(5);   // 답변 기다리는 질문 */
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
    <h1>커뮤니티</h1>
    <p>돌봄을 겪은 분들의 이야기가 모입니다. 궁금한 것을 물어보시고, 겪어 보신 것을 나눠 주세요.</p>
  </div>
</section>

<main>
  <div class="cat">
    <a class="cc" href="<%=request.getContextPath()%>/community/list.jsp?cat=QUESTION">
      <h3>질문</h3><p>돌봄이나 복지용구에 대해<br>궁금한 것을 물어보세요</p><div class="n">글 142</div></a>
    <a class="cc" href="<%=request.getContextPath()%>/community/list.jsp?cat=STORY">
      <h3>겪은 이야기</h3><p>돌봄을 하면서 알게 된 것을<br>나눠 주세요</p><div class="n">글 87</div></a>
    <a class="cc" href="<%=request.getContextPath()%>/community/list.jsp?cat=INFO">
      <h3>정보</h3><p>제도, 지원금, 기관 정보를<br>모아 둡니다</p><div class="n">글 34</div></a>
    <a class="cc" href="<%=request.getContextPath()%>/community/list.jsp?cat=REVIEW">
      <h3>물품 후기</h3><p>복지용구를 실제로 써 보신<br>이야기입니다</p><div class="n">글 51</div></a>
  </div>

  <div class="two">
    <div class="mcol">
      <div class="sec">
        <div class="sec-h">
          <h2>도움이 됐던 글</h2>
          <a href="<%=request.getContextPath()%>/community/list.jsp?sort=helpful">더 보기</a>
        </div>
        <div class="plist">
          <%-- TODO : for (BoardBean b : hot) { ... } --%>
          <a class="p" href="<%=request.getContextPath()%>/community/read.jsp?board_no=214">
            <span class="t">
              <b>치매 초기 아버지, 처음 한 달에 알아 두면 좋은 것들</b>
              <span class="tg"><span>치매 초기</span><span>혼자 계심</span></span>
              <small>겪은 이야기 · 김○○ · 2026-09-18 · 댓글 14</small>
            </span>
            <span class="n2"><b>52</b><small>도움됨</small></span>
          </a>
          <a class="p" href="<%=request.getContextPath()%>/community/read.jsp?board_no=198">
            <span class="t">
              <b>전동 침대 처음 빌릴 때 확인할 것 다섯 가지</b>
              <span class="tg"><span>와상 상태</span><span>거동 불편</span></span>
              <small>물품 후기 · 박○○ · 2026-09-14 · 댓글 9</small>
            </span>
            <span class="n2"><b>41</b><small>도움됨</small></span>
          </a>
          <a class="p" href="<%=request.getContextPath()%>/community/read.jsp?board_no=187">
            <span class="t">
              <b>장기요양등급 신청, 부산에서 어디로 가야 하나요</b>
              <span class="tg"><span>거동 불편</span></span>
              <small>정보 · 최○○ · 2026-09-09 · 댓글 22</small>
            </span>
            <span class="n2"><b>38</b><small>도움됨</small></span>
          </a>
        </div>
      </div>

      <div class="sec">
        <div class="sec-h">
          <h2>답변을 기다리는 질문</h2>
          <a href="<%=request.getContextPath()%>/community/list.jsp?cat=QUESTION&ans=N">더 보기</a>
        </div>
        <div class="plist">
          <a class="p" href="<%=request.getContextPath()%>/community/read.jsp?board_no=229">
            <span class="t">
              <b>퇴원하시고 집에서 재활을 하는데 방문 재활이 되나요?</b>
              <span class="tg"><span>퇴원 후 회복기</span><span>재활 중</span></span>
              <small>질문 · 한○○ · 2시간 전</small>
            </span>
            <span class="n2"><b>0</b><small>답변</small></span>
          </a>
          <a class="p" href="<%=request.getContextPath()%>/community/read.jsp?board_no=227">
            <span class="t">
              <b>야간에만 돌봐 주실 분을 구할 수 있을까요</b>
              <span class="tg"><span>와상 상태</span></span>
              <small>질문 · 조○○ · 어제</small>
            </span>
            <span class="n2"><b>0</b><small>답변</small></span>
          </a>
        </div>
      </div>
    </div>

    <div class="scol">
      <div class="box">
        <h3>글쓰기</h3>
        <a class="btn btn-primary" style="width:100%"
           href="<%=request.getContextPath()%>/community/write.jsp">글 쓰기</a>
        <p style="font-size:12px;color:#9ba7a4;line-height:1.7;margin:11px 0 0">
          질문에 답해서 채택되면 신뢰 점수가 올라가고, 돌보미 추천 점수에도 반영됩니다.
        </p>
      </div>

      <div class="box">
        <h3>상황으로 찾기</h3>
        <div class="tg2">
          <a href="<%=request.getContextPath()%>/community/list.jsp?tag=1">치매 초기 <small>38</small></a>
          <a href="<%=request.getContextPath()%>/community/list.jsp?tag=2">거동 불편 <small>54</small></a>
          <a href="<%=request.getContextPath()%>/community/list.jsp?tag=3">퇴원 후 회복기 <small>27</small></a>
          <a href="<%=request.getContextPath()%>/community/list.jsp?tag=4">재활 중 <small>19</small></a>
          <a href="<%=request.getContextPath()%>/community/list.jsp?tag=5">와상 상태 <small>15</small></a>
          <a href="<%=request.getContextPath()%>/community/list.jsp?tag=6">혼자 계심 <small>41</small></a>
        </div>
        <div class="link-note">
          태그를 누르시면 같은 상황의 <b>열린 요청서</b>와 <b>관련 복지용구</b>도 함께 보실 수 있습니다.
        </div>
      </div>

      <div class="box">
        <h3>이번 주 답변을 많이 하신 분</h3>
        <a class="rk" href="#"><i class="top">1</i><span>김○○ 돌보미</span><b>12</b></a>
        <a class="rk" href="#"><i class="top">2</i><span>해운대복지용구센터</span><b>9</b></a>
        <a class="rk" href="#"><i class="top">3</i><span>최○○ 돌보미</span><b>7</b></a>
        <a class="rk" href="#"><i>4</i><span>박○○ 보호자</span><b>5</b></a>
        <a class="rk" href="#"><i>5</i><span>정○○ 돌보미</span><b>4</b></a>
      </div>
    </div>
  </div>
</main>

<%@ include file="/inc/bottom.jsp" %>
