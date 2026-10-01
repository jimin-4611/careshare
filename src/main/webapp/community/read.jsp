<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.community.*" %>
<%
/* 화면 19 · 게시글 상세   담당 : 쉐어 ①
   기능 : CMU-05 ~ CMU-08, CMU-10, CMU-15
   테이블 : board, answer, comment, helpful, report, board_tag
   ── 답변(answer)은 질문글에만 달린다. 댓글(comment)은 답변 아래에 들여써서 붙는다.
      수업 ch15 의 계층 구조를 여기서 쓴다(답변 = depth 0, 댓글 = depth 1).
   ── 채택(CMU-08)은 글쓴이만, 한 글에 한 번만 할 수 있다. */
request.setAttribute("menu",  "community");
request.setAttribute("title", "게시글");
int boardNo = 0;
try { boardNo = Integer.parseInt(request.getParameter("board_no")); } catch (Exception e2) {}
BoardMgr mgr = new BoardMgr();
HashMap<String, String> catMap = mgr.getCategoryMap();
/* TODO (쉐어 ①)
   BoardMgr mgr = new BoardMgr();
   mgr.updateHit(boardNo);                              // 조회수 1 올리기
   BoardBean b = mgr.getBoard(boardNo);
   Vector<AnswerBean>  ans  = mgr.listAnswer(boardNo);  // 채택된 답변이 맨 위
   Vector<CommentBean> cmts = mgr.listComment(boardNo);
   boolean isWriter  = b.getMemberId().equals(session.getAttribute("idKey"));
   boolean didHelp   = mgr.didHelpful(boardNo, idKey);  // 같은 사람이 두 번 누를 수 없다 */
%>
<%@ include file="/inc/top.jsp" %>

<style>
main{width:1100px;margin:0 auto;padding:30px 0 80px;display:flex;gap:24px;align-items:flex-start}
.detail-col{flex:1;min-width:0}
.side-col{width:280px;flex:none;position:sticky;top:98px}
.post{background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);padding:28px 30px;margin-bottom:18px;box-shadow:0 5px 18px rgba(35,66,61,.035)}
.post .tgs{display:flex;flex-wrap:wrap;gap:6px;margin-bottom:12px}
.post .tgs a{background:var(--mint-soft);color:var(--mint-dark);border-radius:var(--r-pill);
  padding:5px 12px;font-size:12px;font-weight:700;text-decoration:none}
.post h1{margin:0 0 14px;font-size:24px;letter-spacing:-.04em;line-height:1.45}
.post .meta{display:flex;align-items:center;gap:12px;font-size:13px;color:var(--sub);
  padding-bottom:20px;border-bottom:1px solid var(--line);margin-bottom:22px}
.post .meta .w{display:flex;align-items:center;gap:8px}
.post .meta .av{width:30px;height:30px;border-radius:50%;background:#dcf2ed;color:#237f72;
  display:grid;place-items:center;font-size:12px;font-weight:800}
.post .meta .w b{color:var(--text);font-size:14px}
.post .meta .r2{margin-left:auto;display:flex;gap:12px}
.post .body2{font-size:15px;line-height:1.9;color:#394844}
.post .body2 p{margin:0 0 15px}
.post .img{width:100%;height:220px;border-radius:var(--r-sm);background:#f0f4f3;color:#a8b5b2;
  display:grid;place-items:center;font-size:13px;margin:6px 0 18px}
.post .foot2{display:flex;gap:9px;align-items:center;margin-top:26px;padding-top:20px;
  border-top:1px solid var(--line)}
.help{display:flex;align-items:center;gap:8px;border:1px solid #bfe4dc;background:var(--mint-soft);
  color:var(--mint-dark);border-radius:var(--r-pill);padding:10px 20px;font-size:14px;font-weight:700;
  cursor:pointer;text-decoration:none}
.help.on{background:var(--mint);border-color:var(--mint);color:#fff}
.post .foot2 .rt{margin-left:auto;display:flex;gap:8px}
.ansec{background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);padding:24px 30px;margin-bottom:18px;box-shadow:0 5px 18px rgba(35,66,61,.035)}
.ansec h2{margin:0 0 18px;font-size:17px}
.ansec h2 b{color:var(--mint-dark)}
.a1{border-top:1px solid #eef3f1;padding:20px 0}
.a1:first-of-type{border-top:0;padding-top:0}
.a1.pick{background:var(--mint-soft);border-radius:var(--r-md);padding:20px 22px;border-top:0;
  margin-bottom:6px}
.ah{display:flex;align-items:center;gap:9px;margin-bottom:10px}
.ah .av{width:32px;height:32px;border-radius:50%;background:#dcf2ed;color:#237f72;
  display:grid;place-items:center;font-size:12px;font-weight:800;flex:none}
.ah b{font-size:14px}
.ah .tm{margin-left:auto;font-size:12px;color:#9ba7a4}
.a1 .ac{font-size:14px;line-height:1.85;color:#44544f;margin:0 0 12px}
.a1 .al{display:flex;gap:8px;align-items:center}
.a1 .al a{font-size:13px;color:#8a9694;text-decoration:none}
.a1 .al a:hover{color:var(--mint-dark)}
/* 댓글 — 답변 아래 한 단계 들여쓴다 */
.cm{margin-left:42px;border-left:2px solid #eef3f1;padding:13px 0 13px 16px}
.cm .ch2{display:flex;align-items:center;gap:8px;margin-bottom:6px;font-size:13px}
.cm .ch2 b{font-size:13px}
.cm .ch2 .tm{margin-left:auto;font-size:12px;color:#9ba7a4}
.cm p{margin:0;font-size:14px;color:#55625f;line-height:1.75}
.wf{margin-top:20px;padding-top:20px;border-top:1px solid var(--line)}
.wf textarea{min-height:100px}
.wf .bl{display:flex;justify-content:flex-end;margin-top:10px}
.box{background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);padding:20px 22px;margin-bottom:16px;box-shadow:0 5px 18px rgba(35,66,61,.035)}
.box h3{margin:0 0 13px;font-size:15px}
.rel{display:block;padding:10px 0;border-bottom:1px solid #f4f7f6;text-decoration:none;color:inherit;
  font-size:14px;line-height:1.55}
.rel:last-child{border-bottom:0}
.rel small{display:block;font-size:12px;color:#9ba7a4;margin-top:3px}
.cross{background:var(--mint-soft);border-radius:var(--r-sm);padding:14px 16px;font-size:13px;
  color:#2c7d70;line-height:1.75}
.cross a{display:block;color:var(--mint-dark);font-weight:700;text-decoration:none;margin-top:8px}
</style>

<main>
  <div class="detail-col">
    <div class="post">
      <div class="tgs">
        <a href="<%=request.getContextPath()%>/community/list.jsp?tag=1">치매 초기</a>
        <a href="<%=request.getContextPath()%>/community/list.jsp?tag=6">혼자 계심</a>
      </div>
      <h1>치매 초기 아버지, 처음 한 달에 알아 두면 좋은 것들</h1>
      <div class="meta">
        <span class="w"><span class="av">김</span><b>김○○ 돌보미</b></span>
        <span>2026-09-18</span>
        <span class="r2"><span>조회 1,284</span><span>답변 7</span><span>댓글 14</span></span>
      </div>

      <div class="body2">
        <p>아버지가 치매 초기 판정을 받으시고 한 달을 보냈습니다. 그동안 알게 된 것을 적어 둡니다.
           저와 비슷한 상황이신 분들께 조금이라도 도움이 되면 좋겠습니다.</p>
        <div class="img">본문 사진 자리</div>
        <p>첫째, 같은 말씀을 반복하셔도 바로잡지 않았습니다. 처음에는 "아까 말씀하셨잖아요" 하고
           고쳐 드렸는데, 그러면 아버지가 위축되시더라고요. 그냥 처음 듣는 것처럼 대답해 드리니
           훨씬 편해하셨습니다.</p>
        <p>둘째, 집 안의 물건 자리를 바꾸지 않았습니다. 어질러진 것 같아 정리했더니 다음 날
           온종일 찾으셨습니다.</p>
        <p>셋째, 장기요양등급 신청을 미루지 마세요. 저는 두 달 늦게 해서 그동안 받을 수 있었던
           지원을 못 받았습니다. 부산은 국민건강보험공단 지사에서 신청합니다.</p>
      </div>

      <div class="foot2">
        <a class="help" href="<%=request.getContextPath()%>/community/helpfulProc.jsp?board_no=<%=boardNo%>">
          도움이 됐어요 <b>52</b></a>
        <span class="rt">
          <a class="btn btn-ghost btn-sm" href="<%=request.getContextPath()%>/community/write.jsp?board_no=<%=boardNo%>">고치기</a>
          <a class="btn btn-ghost btn-sm" href="<%=request.getContextPath()%>/community/boardProc.jsp?board_no=<%=boardNo%>&act=del">지우기</a>
          <a class="btn btn-ghost btn-sm" style="color:var(--danger)"
             href="<%=request.getContextPath()%>/community/report.jsp?type=BOARD&no=<%=boardNo%>">신고</a>
        </span>
      </div>
    </div>

    <div class="ansec">
      <h2>답변 <b>7</b></h2>

      <%-- 채택된 답변이 맨 위로 --%>
      <div class="a1 pick">
        <div class="ah">
          <span class="av">최</span><b>최○○ 돌보미</b>
          <span class="badge b-mint">채택된 답변</span>
          <span class="tm">2026-09-18</span>
        </div>
        <p class="ac">셋째 항목에 덧붙입니다. 등급 신청은 공단 지사에 직접 가시지 않아도
          전화나 인터넷으로 되고, 방문 조사 날짜를 잡아 줍니다. 조사 때는 평소보다 나아 보이게
          하시면 등급이 낮게 나올 수 있으니 있는 그대로 보여 드리는 게 좋습니다.</p>
        <div class="al"><a href="#">댓글 3</a><a href="#">신고</a></div>
      </div>

      <div class="a1">
        <div class="ah">
          <span class="av">박</span><b>박○○ 보호자</b>
          <span class="tm">2026-09-19</span>
        </div>
        <p class="ac">저희도 물건 자리 때문에 고생했습니다. 서랍마다 큰 글씨로 이름표를 붙여 두니
          훨씬 나아졌어요.</p>
        <div class="al">
          <a href="#">댓글 2</a>
          <a href="<%=request.getContextPath()%>/community/answerProc.jsp?answer_no=312&act=pick">이 답변 채택</a>
          <a href="#">신고</a>
        </div>

        <%-- 댓글 : 답변 아래 한 단계 들여씀 --%>
        <div class="cm">
          <div class="ch2"><b>김○○ 돌보미</b><span class="tm">2026-09-19</span></div>
          <p>이름표 좋은 방법이네요. 저도 해 봐야겠습니다.</p>
        </div>
        <div class="cm">
          <div class="ch2"><b>한○○</b><span class="tm">2026-09-20</span></div>
          <p>글씨 크기는 어느 정도로 하셨나요?</p>
        </div>
      </div>

      <div class="a1">
        <div class="ah">
          <span class="av">정</span><b>정○○ 돌보미</b>
          <span class="tm">2026-09-20</span>
        </div>
        <p class="ac">말씀 반복하실 때 대답을 조금씩 다르게 해 드리면 대화가 이어지기도 합니다.
          똑같이만 대답하면 아버님도 뭔가 이상하다고 느끼시더라고요.</p>
        <div class="al"><a href="#">댓글 0</a><a href="#">신고</a></div>
      </div>

      <form class="wf" method="post" action="<%=request.getContextPath()%>/community/answerProc.jsp">
        <input type="hidden" name="board_no" value="<%=boardNo%>">
        <textarea name="content" placeholder="답변을 적어 주세요. 채택되면 신뢰 점수가 올라갑니다."></textarea>
        <div class="bl"><button type="submit" class="btn btn-primary">답변 등록</button></div>
      </form>
    </div>
  </div>

  <div class="side-col">
    <div class="box">
      <h3>이 상황의 다른 글</h3>
      <a class="rel" href="#">같은 말씀을 계속 하실 때 어떻게 받아 드리나요
	  <small><%=catMap.get("STORY")%> · 도움됨 23</small></a>
		<a class="rel" href="#">치매 초기에 병원을 어디로 가야 하나요
	  <small><%=catMap.get("QNA")%> · 답변 5</small></a>
		<a class="rel" href="#">약을 자꾸 안 드시려고 할 때
	  <small><%=catMap.get("QNA")%> · 답변 9</small></a>
    </div>

    <div class="box">
      <h3>이 상황과 이어지는 곳</h3>
      <div class="cross">
        같은 상황 태그로 케어와 쉐어를 함께 보실 수 있습니다.
        <a href="<%=request.getContextPath()%>/care/caregiverList.jsp?exp=1">치매 초기 돌봄 경험이 있는 돌보미 보기</a>
        <a href="<%=request.getContextPath()%>/care/requestList.jsp?tag=1">같은 상황의 열린 요청서 보기</a>
        <a href="<%=request.getContextPath()%>/share/search.jsp?tag=1">이 상황에 쓰는 복지용구 보기</a>
      </div>
    </div>

    <div class="box">
      <h3>목록으로</h3>
      <a class="btn btn-ghost" style="width:100%"
         href="<%=request.getContextPath()%>/community/list.jsp">글 목록</a>
      <a class="btn btn-primary" style="width:100%;margin-top:8px"
         href="<%=request.getContextPath()%>/community/write.jsp">글 쓰기</a>
    </div>
  </div>
</main>

<%@ include file="/inc/bottom.jsp" %>
