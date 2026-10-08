<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.community.*" %>
<%@ page import="careshare.common.MemberBean" %>
<%@ page import="careshare.common.MemberMgr" %>
<%@ page import="careshare.common.UploadFileBean" %>
<%@ page import="careshare.share.AgencyBean" %>
<%@ page import="careshare.share.AgencyMgr" %>
<%!
	static String h(String v) {
		if (v == null) return "";
		return v.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")
				.replace("\"", "&quot;").replace("'", "&#39;");
	}
	static String writerRoleName(String memberType) {
		if ("USER".equals(memberType)) return "보호자";
		if ("CAREGIVER".equals(memberType)) return "돌보미";
		if ("AGENCY".equals(memberType)) return "기관";
		if ("ADMIN".equals(memberType)) return "관리자";
		return "";
	}
	static String writerRoleClass(String memberType) {
		if ("USER".equals(memberType)) return "b-mint";
		if ("CAREGIVER".equals(memberType)) return "b-yellow";
		if ("AGENCY".equals(memberType)) return "read-role-blue";
		if ("ADMIN".equals(memberType)) return "b-danger";
		return "b-gray";
	}
	static String writerName(AnswerMgr answerMgr, MemberBean member) {
		if (member == null) return "탈퇴한 회원";
		if ("ADMIN".equals(member.getMemberType())) return "관리자";
		if ("WITHDRAWN".equals(member.getStatus())) return "탈퇴한 회원";
		if ("AGENCY".equals(member.getMemberType())) return member.getName() == null ? "" : member.getName();
		return answerMgr.maskName(member.getName());
	}
%>
<%
/* 화면 19 · 게시글 상세
   답변 조회·등록·채택, 댓글 조회, 도움됐어요 조회·등록까지 연결했다 
   댓글 등록·삭제는 담당자 협의 뒤 연결한다. */
request.setAttribute("menu", "community");
request.setAttribute("title", "게시글 상세");
int boardNo = 0;
try { boardNo = Integer.parseInt(request.getParameter("board_no")); } catch (Exception e2) {}
String memberId = (String)session.getAttribute("idKey");
boolean adminViewer = "ADMIN".equals(session.getAttribute("typeKey"));

BoardMgr mgr = new BoardMgr();
BoardBean board = null;
if (boardNo > 0) {
	board = mgr.getBoard(boardNo, memberId, adminViewer);
}
/* 숨김 처리된 글은 관리자와 작성자 본인만 본다. 작성자는 마이페이지 내 글 목록에서 들어온다 (10월 8일 수정) */
if (board == null || ("HIDDEN".equals(board.getStatus()) && !adminViewer && !board.getMemberId().equals(memberId))) {
	response.sendRedirect(request.getContextPath() + "/community/list.jsp");
	return;
}

int hiddenBoardPage = 1;
try { hiddenBoardPage = Integer.parseInt(request.getParameter("hiddenBoardPage")); } catch (Exception e3) {}
if (hiddenBoardPage < 1) hiddenBoardPage = 1;
String adminReturnUrl = request.getContextPath()
		+ "/admin/index.jsp?tab=report&reportTab=hidden&hiddenBoardPage=" + hiddenBoardPage;

mgr.increaseHit(boardNo);
board.setHit(board.getHit() + 1);

HashMap<String, String> catMap = mgr.getCategoryMap();
String categoryName = catMap.get(board.getCategory());
if (categoryName == null) categoryName = "";

String statusName = "일반";
if ("OPEN".equals(board.getStatus())) statusName = "답변 기다리는 중";
else if ("SOLVED".equals(board.getStatus())) statusName = "해결됨";
else if ("PINNED".equals(board.getStatus())) statusName = "공지";
else if ("HIDDEN".equals(board.getStatus())) statusName = "비공개";

AgencyBean agency = null;
if ("QNA".equals(board.getCategory()) && board.getAgencyNo() > 0) {
	agency = new AgencyMgr().getAgency(board.getAgencyNo());
}

AnswerMgr answerMgr = new AnswerMgr();
MemberMgr memberMgr = new MemberMgr();
MemberBean boardMember = memberMgr.getMember(board.getMemberId());
String boardWriterName = writerName(answerMgr, boardMember);
String boardWriterRoleName = writerRoleName(boardMember == null ? null : boardMember.getMemberType());
String boardWriterRoleClass = writerRoleClass(boardMember == null ? null : boardMember.getMemberType());
HashMap<String, MemberBean> commentMemberMap = new HashMap<String, MemberBean>();
Vector<AnswerBean> answerList = new Vector<AnswerBean>();
if ("QNA".equals(board.getCategory())) {
	answerList = answerMgr.getAnswerList(boardNo);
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

// 댓글 작성 가능 회원 유형과 로그인 복귀 주소 확인 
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

<style>
  .read-role-blue{background:#eef6fb;color:#4d7da5}
</style>

<section class="page-head">
  <div class="page-head-inner">
    <div class="crumb">커뮤니티 &nbsp;›&nbsp; <b><%=h(categoryName)%></b></div>
    <h1>게시글 상세</h1>
  </div>
</section>

<main class="wrap" style="display:flex;gap:24px;align-items:flex-start;">
  <div class="detail-col" style="display:grid;gap:18px;">
  <article class="card">
    <div class="card-head">
      <h2>게시글</h2>
      <% if ("HIDDEN".equals(board.getStatus())) { %>
        <strong class="badge b-yellow" style="margin-left:auto;">관리자에 의해 비공개 처리된 글입니다</strong>
      <% } %>
      <span><%=h(board.getRegDate())%></span>
    </div>
    <p>
      <span class="badge b-mint"><%=h(categoryName)%></span>
      <span class="badge b-gray"><%=statusName%></span>
      <% if (agency != null) { %>
        <span class="badge b-yellow"><%=h(agency.getAgencyName())%>기관에 한 질문</span>
      <% } %>
    </p>
    <h2><%=h(board.getTitle())%></h2>
    <p class="sh"><%=h(boardWriterName)%>
      <% if (boardWriterRoleName.length() > 0) { %>
        <span class="badge <%=boardWriterRoleClass%>"><%=h(boardWriterRoleName)%></span>
      <% } %>
      · <%=h(board.getGu())%> · <%=h(board.getRegDate())%> · 조회 <%=board.getHit()%></p>

    <% if (board.getTagNames() != null && board.getTagNames().length() > 0) { %>
      <p>
      <% StringTokenizer tags = new StringTokenizer(board.getTagNames(), ",");
         while (tags.hasMoreTokens()) { %>
        <span class="badge b-gray"><%=h(tags.nextToken())%></span>
      <% } %>
      </p>
    <% } %>

    <div style="white-space:pre-wrap;"><%=h(board.getContent())%></div>
    <%-- 게시글 첨부 이미지 출력 --%>
    <% if (hasBoardFile) { %>
      <div class="field">
        <% for (int i = 0; i < boardFileList.size(); i++) {
             UploadFileBean boardFile = boardFileList.get(i);
             if (boardFile != null && boardFile.getFileNo() > 0) { %>
          <%-- 게시글 첨부 이미지 표시 크기 조정  --%>
          <img src="<%=request.getContextPath()%>/community/boardImage.jsp?file_no=<%=boardFile.getFileNo()%>" alt="게시글 첨부 이미지" style="display:block;max-width:100%;max-height:480px;width:auto;height:auto;">
        <%   }
           } %>
      </div>
    <% } %>
    <%-- 게시글 도움됐어요 등록 연결 --%>
    <form method="post" action="<%=request.getContextPath()%>/community/helpfulProc.jsp">
      <input type="hidden" name="target_kind" value="BOARD">
      <input type="hidden" name="target_no" value="<%=boardNo%>">
      <input type="hidden" name="board_no" value="<%=boardNo%>">
      <span class="badge b-gray">도움됐어요 <%=boardHelpfulCount%></span>
      <% if (helpfulMemberId == null) { %>
        <button type="submit" class="btn btn-ghost btn-sm">로그인 후 이용</button>
      <% } else if (board.getMemberId().equals(helpfulMemberId)) { %>
        <%-- 작성자 본인에게는 게시글 도움됐어요 버튼 미표시  --%>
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
         CommentBean comment = boardCommentList.get(i);
         MemberBean commentMember = commentMemberMap.get(comment.getMemberId());
         if (!commentMemberMap.containsKey(comment.getMemberId())) {
             commentMember = memberMgr.getMember(comment.getMemberId());
             commentMemberMap.put(comment.getMemberId(), commentMember);
         }
         String commentWriterName = writerName(answerMgr, commentMember);
         String commentWriterRoleName = writerRoleName(commentMember == null ? null : commentMember.getMemberType());
         String commentWriterRoleClass = writerRoleClass(commentMember == null ? null : commentMember.getMemberType()); %>
      <div class="field">
        <p><b><%=h(commentWriterName)%></b>
        <% if (commentWriterRoleName.length() > 0) { %>
          <span class="badge <%=commentWriterRoleClass%>"><%=h(commentWriterRoleName)%></span>
        <% } %>
        <span class="badge b-mint"><%=h(comment.getRegDate())%></span></p>
        <div style="white-space:pre-wrap;"><%=h(comment.getContent())%></div>
        <% if (helpfulMemberId != null && comment.getMemberId().equals(helpfulMemberId)) { %>
          <%-- 본인 게시글 댓글에만 삭제 버튼 표시 --%>
          <form method="post" action="<%=request.getContextPath()%>/community/commentProc.jsp">
            <input type="hidden" name="act" value="delete">
            <input type="hidden" name="comment_no" value="<%=comment.getCommentNo()%>">
            <input type="hidden" name="board_no" value="<%=boardNo%>">
            <button type="submit" class="btn btn-ghost btn-sm" onclick="return confirm('댓글을 삭제하시겠습니까?');">삭제</button>
          </form>
        <% } %>
      </div>
    <% } %>
    <%-- 게시글 댓글 등록 폼--%>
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
      <%-- 비로그인 댓글 작성 안내와 로그인 연결  --%>
      <div class="notice-line">댓글을 작성하려면 <a class="btn btn-ghost btn-sm" href="<%=h(commentLoginUrl)%>">로그인</a>해 주세요.</div>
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
           String answerWriterName = "ADMIN".equals(answer.getWriterType()) ? "관리자" : answer.getWriterName();
           String writerTypeName = writerRoleName(answer.getWriterType());
           String writerTypeClass = writerRoleClass(answer.getWriterType());
      %>
        <div class="field">
          <p>
            <b><%=h(answerWriterName)%></b>
            <% if (writerTypeName.length() > 0) { %>
              <span class="badge <%=writerTypeClass%>"><%=h(writerTypeName)%></span>
            <% } %>
            <span class="badge b-mint"><%=h(answer.getRegDate())%></span>
			<% if ("Y".equals(answer.getPickYn())) { %>
			  <span class="badge b-yellow">채택된 답변</span>
			<% } %>
          </p>
          <div style="white-space:pre-wrap;"><%=h(answer.getContent())%></div>
		  <% int answerHelpfulCount = mgr.getHelpfulCount("ANSWER", answer.getAnswerNo());
		     boolean answerHelpful = helpfulMemberId != null
					 && mgr.isHelpful("ANSWER", answer.getAnswerNo(), helpfulMemberId); %>
					 
		  <%-- 답변 도움됐어요와 채택 버튼 한 줄 정렬  --%>
		  <div class="submit-bar">
		    <form method="post" action="<%=request.getContextPath()%>/community/helpfulProc.jsp">
		      <input type="hidden" name="target_kind" value="ANSWER">
		      <input type="hidden" name="target_no" value="<%=answer.getAnswerNo()%>">
		      <input type="hidden" name="board_no" value="<%=boardNo%>">
		      <span class="badge b-gray">도움됐어요 <%=answerHelpfulCount%></span>
		      <% if (helpfulMemberId == null) { %>
		        <button type="submit" class="btn btn-ghost btn-sm">로그인 후 이용</button>
		      <% } else if (answer.getMemberId().equals(helpfulMemberId)) { %>
		        <%-- 자기 답변에는 도움됐어요 버튼을 보이지 않는다 (10월 8일) --%>
		      <% } else if (answerHelpful) { %>
		        <span class="badge b-yellow">도움됐어요를 눌렀습니다</span>
		      <% } else { %>
		        <button type="submit" class="btn btn-ghost btn-sm">도움됐어요</button>
		      <% } %>
		    </form>

		    <% if (canPick && !answer.getMemberId().equals(memberId)) { %>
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
		       CommentBean comment = answerCommentList.get(j);
		       MemberBean commentMember = commentMemberMap.get(comment.getMemberId());
		       if (!commentMemberMap.containsKey(comment.getMemberId())) {
		           commentMember = memberMgr.getMember(comment.getMemberId());
		           commentMemberMap.put(comment.getMemberId(), commentMember);
		       }
		       String commentWriterName = writerName(answerMgr, commentMember);
	       String commentWriterRoleName = writerRoleName(commentMember == null ? null : commentMember.getMemberType());
	       String commentWriterRoleClass = writerRoleClass(commentMember == null ? null : commentMember.getMemberType()); %>
		    <div class="field" style="margin-left:32px;">
		      <p><b><%=h(commentWriterName)%></b>
		      <% if (commentWriterRoleName.length() > 0) { %>
	        <span class="badge <%=commentWriterRoleClass%>"><%=h(commentWriterRoleName)%></span>
		      <% } %>
		      <span class="badge b-mint"><%=h(comment.getRegDate())%></span></p>
		      <div style="white-space:pre-wrap;"><%=h(comment.getContent())%></div>
		      <% if (helpfulMemberId != null && comment.getMemberId().equals(helpfulMemberId)) { %>
		        <%-- 본인 답변 댓글에만 삭제 버튼 표시--%>
		        <form method="post" action="<%=request.getContextPath()%>/community/commentProc.jsp">
		          <input type="hidden" name="act" value="delete">
		          <input type="hidden" name="comment_no" value="<%=comment.getCommentNo()%>">
		          <input type="hidden" name="board_no" value="<%=boardNo%>">
		          <button type="submit" class="btn btn-ghost btn-sm" onclick="return confirm('댓글을 삭제하시겠습니까?');">삭제</button>
		        </form>
		      <% } %>
		    </div>
		  <% } %>
		  <%-- 답변 댓글 등록 폼 --%>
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
		    <%-- 비로그인 답변 댓글 작성 안내와 로그인 연결 --%>
		    <div class="notice-line">댓글을 작성하려면 <a class="btn btn-ghost btn-sm" href="<%=h(commentLoginUrl)%>">로그인</a>해 주세요.</div>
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
      <p class="sh"><%=h(boardWriterName)%>
        <% if (boardWriterRoleName.length() > 0) { %>
          <span class="badge <%=boardWriterRoleClass%>"><%=h(boardWriterRoleName)%></span>
        <% } %>
        · <%=h(board.getGu())%></p>
      <p>
        <span class="badge b-mint"><%=h(categoryName)%></span>
        <span class="badge b-gray"><%=statusName%></span>
      </p>
      <% if (agency != null) { %>
        <p><span class="badge b-yellow"><%=h(agency.getAgencyName())%>기관에 한 질문</span></p>
      <% } %>
      <% if (adminViewer && "HIDDEN".equals(board.getStatus())) { %>
        <a class="btn btn-ghost btn-sm" href="<%=adminReturnUrl%>">관리자 페이지로 돌아가기</a>
      <% } %>
      <a class="btn btn-ghost btn-sm" href="<%=request.getContextPath()%>/community/list.jsp">목록으로</a>
      <% if (helpfulMemberId != null && board.getMemberId().equals(helpfulMemberId)) { %>
        <%-- 게시글 작성자 본인에게만 기존 수정·삭제 기능으로 연결  --%>
        <a class="btn btn-ghost btn-sm" href="<%=request.getContextPath()%>/community/write.jsp?board_no=<%=boardNo%>">수정</a>
        <form method="post" enctype="multipart/form-data" action="<%=request.getContextPath()%>/community/boardProc.jsp">
          <input type="hidden" name="act" value="delete">
          <input type="hidden" name="board_no" value="<%=boardNo%>">
          <button type="submit" class="btn btn-ghost btn-sm" onclick="return confirm('글을 삭제하시겠습니까?');">삭제</button>
        </form>
      <% } %>
      <% if (helpfulMemberId == null || !board.getMemberId().equals(helpfulMemberId)) { %>
        <%-- 게시글 작성자 본인을 제외하고 기존 신고 화면으로 이동하는 링크 --%>
        <a class="btn btn-ghost btn-sm" href="<%=request.getContextPath()%>/community/report.jsp?type=BOARD&no=<%=boardNo%>">신고하기</a>
      <% } %>
    </section>
  </aside>
</main>

<%@ include file="/inc/bottom.jsp" %>
