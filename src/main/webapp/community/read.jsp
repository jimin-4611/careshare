<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.community.*" %>
<%@ page import="careshare.share.AgencyBean" %>
<%@ page import="careshare.share.AgencyMgr" %>
<%
/* 화면 19 · 게시글 상세
   답변 조회·등록·채택, 댓글 조회, 도움됐어요 조회까지 연결했다.
   댓글 등록·삭제, 도움됐어요 등록, 신고·수정/삭제는 담당자 협의 뒤 연결한다. */
request.setAttribute("menu", "community");
request.setAttribute("title", "게시글 상세");
int boardNo = 0;
try { boardNo = Integer.parseInt(request.getParameter("board_no")); } catch (Exception e2) {}

BoardMgr mgr = new BoardMgr();
BoardBean board = null;
if (boardNo > 0) {
	board = mgr.getBoard(boardNo, (String)session.getAttribute("idKey"));
}
if (board == null) {
	response.sendRedirect(request.getContextPath() + "/community/list.jsp");
	return;
}

HashMap<String, String> catMap = mgr.getCategoryMap();
String categoryName = catMap.get(board.getCategory());
if (categoryName == null) categoryName = "";

String statusName = "일반";
if ("OPEN".equals(board.getStatus())) statusName = "답변 기다리는 중";
else if ("SOLVED".equals(board.getStatus())) statusName = "해결됨";
else if ("PINNED".equals(board.getStatus())) statusName = "고정글";
else if ("HIDDEN".equals(board.getStatus())) statusName = "비공개";

AgencyBean agency = null;
if ("QNA".equals(board.getCategory()) && board.getAgencyNo() > 0) {
	agency = new AgencyMgr().getAgency(board.getAgencyNo());
}

Vector<AnswerBean> answerList = new Vector<AnswerBean>();
if ("QNA".equals(board.getCategory())) {
	answerList = new AnswerMgr().getAnswerList(boardNo);
}

Vector<CommentBean> boardCommentList = mgr.getCommentList("BOARD", boardNo);

String helpfulMemberId = (String)session.getAttribute("idKey");
int boardHelpfulCount = mgr.getHelpfulCount("BOARD", boardNo);
boolean boardHelpful = helpfulMemberId != null && mgr.isHelpful("BOARD", boardNo, helpfulMemberId);
String helpfulLoginUrl = request.getContextPath() + "/member/login.jsp?url="
		+ java.net.URLEncoder.encode("/community/read.jsp?board_no=" + boardNo,
				java.nio.charset.StandardCharsets.UTF_8);

boolean canPick = session.getAttribute("idKey") != null
		&& board.getMemberId().equals(session.getAttribute("idKey"))
		&& "QNA".equals(board.getCategory())
		&& board.getPickAnswerNo() == 0
		&& !"SOLVED".equals(board.getStatus())
		&& !"HIDDEN".equals(board.getStatus());
%>
<%@ include file="/inc/top.jsp" %>

<section class="page-head">
  <div class="page-head-inner">
    <div class="crumb">커뮤니티 &nbsp;›&nbsp; <b><%=categoryName%></b></div>
    <h1>게시글 상세</h1>
  </div>
</section>

<main class="wrap" style="display:flex;gap:24px;align-items:flex-start;">
  <div class="detail-col" style="display:grid;gap:18px;">
  <% if ("HIDDEN".equals(board.getStatus())) { %>
    <div class="notice-line">신고 처리로 비공개 전환된 글입니다. 작성자 본인에게만 보입니다.</div>
  <% } %>

  <article class="card">
    <div class="card-head">
      <h2>게시글</h2>
      <span><%=board.getRegDate()%></span>
    </div>
    <p>
      <span class="badge b-mint"><%=categoryName%></span>
      <span class="badge b-gray"><%=statusName%></span>
      <% if (agency != null) { %>
        <span class="badge b-yellow"><%=agency.getAgencyName()%>기관에 한 질문</span>
      <% } %>
    </p>
    <h2><%=board.getTitle()%></h2>
    <p class="sh"><%=board.getWriterName()%> · <%=board.getGu()%> · <%=board.getRegDate()%> · 조회 <%=board.getHit()%></p>

    <% if (board.getTagNames() != null && board.getTagNames().length() > 0) { %>
      <p>
      <% StringTokenizer tags = new StringTokenizer(board.getTagNames(), ",");
         while (tags.hasMoreTokens()) { %>
        <span class="badge b-gray"><%=tags.nextToken()%></span>
      <% } %>
      </p>
    <% } %>

    <% if ("REVIEW".equals(board.getCategory())) { %>
      <p><span class="badge b-yellow">만족도 <%=board.getSatisfaction()%>점</span></p>
    <% } %>

    <div style="white-space:pre-wrap;"><%=board.getContent()%></div>
    <p>
      <span class="badge b-gray">도움됐어요 <%=boardHelpfulCount%></span>
      <% if (helpfulMemberId == null) { %>
        <a class="btn btn-ghost btn-sm" href="<%=helpfulLoginUrl%>">로그인 후 이용</a>
      <% } else if (boardHelpful) { %>
        <span class="badge b-yellow">도움됐어요를 눌렀습니다</span>
      <% } else { %>
        <span class="badge b-mint">아직 도움됐어요를 누르지 않았습니다</span>
      <% } %>
    </p>
  </article>

  <section class="card">
    <div class="card-head">
      <h2>댓글</h2>
      <span><%=boardCommentList.size()%>개</span>
    </div>
    <% for (int i = 0; i < boardCommentList.size(); i++) {
         CommentBean comment = boardCommentList.get(i); %>
      <div class="field">
        <p><b><%=comment.getMemberId()%></b> <span class="badge b-mint"><%=comment.getRegDate()%></span></p>
        <div style="white-space:pre-wrap;"><%=comment.getContent()%></div>
      </div>
    <% } %>
  </section>

  <% if ("QNA".equals(board.getCategory())) { %>
    <section class="card">
      <div class="card-head">
        <h2>답변</h2>
        <span><%=answerList.size()%>개</span>
      </div>

      <% for (int i = 0; i < answerList.size(); i++) {
           AnswerBean answer = answerList.get(i);
           String writerTypeName = "이용자";
           if ("CAREGIVER".equals(answer.getWriterType())) writerTypeName = "돌보미";
           else if ("AGENCY".equals(answer.getWriterType())) writerTypeName = "기관";
      %>
        <div class="field">
          <p>
            <b><%=answer.getWriterName()%></b>
            <span class="badge b-gray"><%=writerTypeName%></span>
            <span class="badge b-mint"><%=answer.getRegDate()%></span>
			<% if ("Y".equals(answer.getPickYn())) { %>
			  <span class="badge b-yellow">채택된 답변</span>
			<% } %>
          </p>
          <div style="white-space:pre-wrap;"><%=answer.getContent()%></div>
		  <% int answerHelpfulCount = mgr.getHelpfulCount("ANSWER", answer.getAnswerNo());
		     boolean answerHelpful = helpfulMemberId != null
					 && mgr.isHelpful("ANSWER", answer.getAnswerNo(), helpfulMemberId); %>
		  <p>
		    <span class="badge b-gray">도움됐어요 <%=answerHelpfulCount%></span>
		    <% if (helpfulMemberId == null) { %>
		      <span class="badge b-mint">로그인 후 이용</span>
		    <% } else if (answerHelpful) { %>
		      <span class="badge b-yellow">도움됐어요를 눌렀습니다</span>
		    <% } else { %>
		      <span class="badge b-mint">아직 도움됐어요를 누르지 않았습니다</span>
		    <% } %>
		  </p>

		  <% Vector<CommentBean> answerCommentList = mgr.getCommentList("ANSWER", answer.getAnswerNo()); %>
		  <% for (int j = 0; j < answerCommentList.size(); j++) {
		       CommentBean comment = answerCommentList.get(j); %>
		    <div class="field" style="margin-left:32px;">
		      <p><b><%=comment.getMemberId()%></b> <span class="badge b-mint"><%=comment.getRegDate()%></span></p>
		      <div style="white-space:pre-wrap;"><%=comment.getContent()%></div>
		    </div>
		  <% } %>

		  <% if (canPick) { %>
		    <form method="post" action="<%=request.getContextPath()%>/community/answerProc.jsp">
		      <input type="hidden" name="act" value="pick">
		      <input type="hidden" name="board_no" value="<%=boardNo%>">
		      <input type="hidden" name="answer_no" value="<%=answer.getAnswerNo()%>">
		      <button type="submit" class="btn btn-ghost btn-sm">이 답변 채택</button>
		    </form>
		  <% } %>
        </div>
      <% } %>

      <% if (session.getAttribute("idKey") != null
             && ("USER".equals(session.getAttribute("typeKey"))
                 || "CAREGIVER".equals(session.getAttribute("typeKey"))
                 || "AGENCY".equals(session.getAttribute("typeKey")))
             && !"HIDDEN".equals(board.getStatus())) { %>
        <form method="post" action="<%=request.getContextPath()%>/community/answerProc.jsp">
          <input type="hidden" name="board_no" value="<%=boardNo%>">
          <div class="field">
            <label for="answerContent">답변</label>
            <textarea id="answerContent" name="content" placeholder="답변을 적어 주세요." required></textarea>
          </div>
          <button type="submit" class="btn btn-primary btn-sm">답변 등록</button>
        </form>
      <% } else if (session.getAttribute("idKey") == null && !"HIDDEN".equals(board.getStatus())) { %>
        <div class="notice-line">답변을 작성하려면 로그인해 주세요.</div>
      <% } %>
    </section>
  <% } %>

  </div>

  <aside class="side-col" style="width:280px;">
    <section class="act-card">
      <h3>게시글 정보</h3>
      <p class="sh"><%=board.getWriterName()%> · <%=board.getGu()%></p>
      <p>
        <span class="badge b-mint"><%=categoryName%></span>
        <span class="badge b-gray"><%=statusName%></span>
      </p>
      <% if (agency != null) { %>
        <p><span class="badge b-yellow"><%=agency.getAgencyName()%>기관에 한 질문</span></p>
      <% } %>
      <a class="btn btn-ghost btn-sm" href="<%=request.getContextPath()%>/community/list.jsp">목록으로</a>
    </section>
  </aside>
</main>

<%@ include file="/inc/bottom.jsp" %>
