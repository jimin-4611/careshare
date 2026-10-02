<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.community.*" %>
<%@ page import="careshare.common.UploadFileBean" %>
<%@ page import="careshare.share.AgencyBean" %>
<%@ page import="careshare.share.AgencyMgr" %>
<%
/* 화면 19 · 게시글 상세
   답변 조회·등록·채택, 댓글 조회, 도움됐어요 조회·등록까지 연결했다 (10월 2일 추가).
   댓글 등록·삭제는 담당자 협의 뒤 연결한다. */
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

// 게시글 첨부 이미지 목록 조회와 출력 여부 확인 (10월 2일 추가)
Vector<UploadFileBean> boardFileList = mgr.getBoardFiles(boardNo);
boolean hasBoardFile = false;
if (boardFileList != null) {
	for (int i = 0; i < boardFileList.size(); i++) {
		UploadFileBean boardFile = boardFileList.get(i);
		if (boardFile != null && boardFile.getFileNo() > 0) {
			hasBoardFile = true;
			break;
		}
	}
}

String helpfulMemberId = (String)session.getAttribute("idKey");
int boardHelpfulCount = mgr.getHelpfulCount("BOARD", boardNo);
boolean boardHelpful = helpfulMemberId != null && mgr.isHelpful("BOARD", boardNo, helpfulMemberId);

// 댓글 작성 가능 회원 유형과 로그인 복귀 주소 확인 (10월 2일 추가)
boolean canWriteComment = session.getAttribute("idKey") != null
		&& ("USER".equals(session.getAttribute("typeKey"))
				|| "CAREGIVER".equals(session.getAttribute("typeKey"))
				|| "AGENCY".equals(session.getAttribute("typeKey"))
				|| "ADMIN".equals(session.getAttribute("typeKey")));
String commentLoginUrl = request.getContextPath() + "/member/login.jsp?url="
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

    <div style="white-space:pre-wrap;"><%=board.getContent()%></div>
    <%-- 게시글 첨부 이미지 출력 (10월 2일 추가) --%>
    <% if (hasBoardFile) { %>
      <div class="field">
        <% for (int i = 0; i < boardFileList.size(); i++) {
             UploadFileBean boardFile = boardFileList.get(i);
             if (boardFile != null && boardFile.getFileNo() > 0) { %>
          <%-- 게시글 첨부 이미지 표시 크기 조정 (10월 2일 추가) --%>
          <img src="<%=request.getContextPath()%>/community/boardImage.jsp?file_no=<%=boardFile.getFileNo()%>" alt="게시글 첨부 이미지" style="display:block;max-width:100%;max-height:480px;width:auto;height:auto;">
        <%   }
           } %>
      </div>
    <% } %>
    <%-- 게시글 도움됐어요 등록 연결 (10월 2일 추가) --%>
    <form method="post" action="<%=request.getContextPath()%>/community/helpfulProc.jsp">
      <input type="hidden" name="target_kind" value="BOARD">
      <input type="hidden" name="target_no" value="<%=boardNo%>">
      <input type="hidden" name="board_no" value="<%=boardNo%>">
      <span class="badge b-gray">도움됐어요 <%=boardHelpfulCount%></span>
      <% if (helpfulMemberId == null) { %>
        <button type="submit" class="btn btn-ghost btn-sm">로그인 후 이용</button>
      <% } else if (board.getMemberId().equals(helpfulMemberId)) { %>
        <%-- 작성자 본인에게는 게시글 도움됐어요 버튼 미표시 (10월 2일 추가) --%>
      <% } else if (boardHelpful) { %>
        <span class="badge b-yellow">도움됐어요를 눌렀습니다</span>
      <% } else { %>
        <button type="submit" class="btn btn-ghost btn-sm">도움됐어요</button>
      <% } %>
    </form>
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
        <% if (helpfulMemberId != null && comment.getMemberId().equals(helpfulMemberId)) { %>
          <%-- 본인 게시글 댓글에만 삭제 버튼 표시 (10월 2일 추가) --%>
          <form method="post" action="<%=request.getContextPath()%>/community/commentProc.jsp">
            <input type="hidden" name="act" value="delete">
            <input type="hidden" name="comment_no" value="<%=comment.getCommentNo()%>">
            <input type="hidden" name="board_no" value="<%=boardNo%>">
            <button type="submit" class="btn btn-ghost btn-sm" onclick="return confirm('댓글을 삭제하시겠습니까?');">삭제</button>
          </form>
        <% } %>
      </div>
    <% } %>
    <%-- 게시글 댓글 등록 폼 (10월 2일 추가) --%>
    <% if (canWriteComment) { %>
      <form method="post" action="<%=request.getContextPath()%>/community/commentProc.jsp">
        <input type="hidden" name="target_kind" value="BOARD">
        <input type="hidden" name="target_no" value="<%=boardNo%>">
        <input type="hidden" name="board_no" value="<%=boardNo%>">
        <div class="field">
          <label for="boardCommentContent">댓글</label>
          <textarea id="boardCommentContent" name="content" maxlength="500" placeholder="댓글을 적어 주세요." required></textarea>
        </div>
        <button type="submit" class="btn btn-primary btn-sm">댓글 등록</button>
      </form>
    <% } else if (session.getAttribute("idKey") == null) { %>
      <%-- 비로그인 댓글 작성 안내와 로그인 연결 (10월 2일 추가) --%>
      <div class="notice-line">댓글을 작성하려면 <a class="btn btn-ghost btn-sm" href="<%=commentLoginUrl%>">로그인</a>해 주세요.</div>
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
		  <%-- 답변 도움됐어요와 채택 버튼 한 줄 정렬 (10월 2일 추가) --%>
		  <div class="submit-bar">
		    <form method="post" action="<%=request.getContextPath()%>/community/helpfulProc.jsp">
		      <input type="hidden" name="target_kind" value="ANSWER">
		      <input type="hidden" name="target_no" value="<%=answer.getAnswerNo()%>">
		      <input type="hidden" name="board_no" value="<%=boardNo%>">
		      <span class="badge b-gray">도움됐어요 <%=answerHelpfulCount%></span>
		      <% if (helpfulMemberId == null) { %>
		        <button type="submit" class="btn btn-ghost btn-sm">로그인 후 이용</button>
		      <% } else if (answerHelpful) { %>
		        <span class="badge b-yellow">도움됐어요를 눌렀습니다</span>
		      <% } else { %>
		        <button type="submit" class="btn btn-ghost btn-sm">도움됐어요</button>
		      <% } %>
		    </form>

		    <% if (canPick) { %>
		      <form method="post" action="<%=request.getContextPath()%>/community/answerProc.jsp">
		        <input type="hidden" name="act" value="pick">
		        <input type="hidden" name="board_no" value="<%=boardNo%>">
		        <input type="hidden" name="answer_no" value="<%=answer.getAnswerNo()%>">
		        <button type="submit" class="btn btn-ghost btn-sm">이 답변 채택</button>
		      </form>
		    <% } %>
		  </div>

		  <% Vector<CommentBean> answerCommentList = mgr.getCommentList("ANSWER", answer.getAnswerNo()); %>
		  <% for (int j = 0; j < answerCommentList.size(); j++) {
		       CommentBean comment = answerCommentList.get(j); %>
		    <div class="field" style="margin-left:32px;">
		      <p><b><%=comment.getMemberId()%></b> <span class="badge b-mint"><%=comment.getRegDate()%></span></p>
		      <div style="white-space:pre-wrap;"><%=comment.getContent()%></div>
		      <% if (helpfulMemberId != null && comment.getMemberId().equals(helpfulMemberId)) { %>
		        <%-- 본인 답변 댓글에만 삭제 버튼 표시 (10월 2일 추가) --%>
		        <form method="post" action="<%=request.getContextPath()%>/community/commentProc.jsp">
		          <input type="hidden" name="act" value="delete">
		          <input type="hidden" name="comment_no" value="<%=comment.getCommentNo()%>">
		          <input type="hidden" name="board_no" value="<%=boardNo%>">
		          <button type="submit" class="btn btn-ghost btn-sm" onclick="return confirm('댓글을 삭제하시겠습니까?');">삭제</button>
		        </form>
		      <% } %>
		    </div>
		  <% } %>
		  <%-- 답변 댓글 등록 폼 (10월 2일 추가) --%>
		  <% if (canWriteComment) { %>
		    <form method="post" action="<%=request.getContextPath()%>/community/commentProc.jsp">
		      <input type="hidden" name="target_kind" value="ANSWER">
		      <input type="hidden" name="target_no" value="<%=answer.getAnswerNo()%>">
		      <input type="hidden" name="board_no" value="<%=boardNo%>">
		      <div class="field">
		        <label for="answerCommentContent_<%=answer.getAnswerNo()%>">댓글</label>
		        <textarea id="answerCommentContent_<%=answer.getAnswerNo()%>" name="content" maxlength="500" placeholder="댓글을 적어 주세요." required></textarea>
		      </div>
		      <button type="submit" class="btn btn-primary btn-sm">댓글 등록</button>
		    </form>
		  <% } else if (session.getAttribute("idKey") == null) { %>
		    <%-- 비로그인 답변 댓글 작성 안내와 로그인 연결 (10월 2일 추가) --%>
		    <div class="notice-line">댓글을 작성하려면 <a class="btn btn-ghost btn-sm" href="<%=commentLoginUrl%>">로그인</a>해 주세요.</div>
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
      <% if (helpfulMemberId != null && board.getMemberId().equals(helpfulMemberId)) { %>
        <%-- 게시글 작성자 본인에게만 기존 수정·삭제 기능으로 연결 (10월 2일 추가) --%>
        <a class="btn btn-ghost btn-sm" href="<%=request.getContextPath()%>/community/write.jsp?board_no=<%=boardNo%>">수정</a>
        <form method="post" enctype="multipart/form-data" action="<%=request.getContextPath()%>/community/boardProc.jsp">
          <input type="hidden" name="act" value="delete">
          <input type="hidden" name="board_no" value="<%=boardNo%>">
          <button type="submit" class="btn btn-ghost btn-sm" onclick="return confirm('글을 삭제하시겠습니까?');">삭제</button>
        </form>
      <% } %>
      <% if (helpfulMemberId == null || !board.getMemberId().equals(helpfulMemberId)) { %>
        <%-- 게시글 작성자 본인을 제외하고 기존 신고 화면으로 이동하는 링크 (10월 2일 추가) --%>
        <a class="btn btn-ghost btn-sm" href="<%=request.getContextPath()%>/community/report.jsp?type=BOARD&no=<%=boardNo%>">신고하기</a>
      <% } %>
    </section>
  </aside>
</main>

<%@ include file="/inc/bottom.jsp" %>
