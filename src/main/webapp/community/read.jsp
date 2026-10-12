<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.community.*" %>
<%@ page import="careshare.common.MemberBean" %>
<%@ page import="careshare.common.MemberMgr" %>
<%@ page import="careshare.common.UploadFileBean" %>
<%@ page import="careshare.share.AgencyBean" %>
<%@ page import="careshare.share.AgencyMgr" %>
<%@ page import="careshare.common.PageText" %>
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
/* 화면 19 · 댓글 UI. 질문의 부모 댓글은 answer, 그 답글과 일반 게시판 댓글은 comment를 재사용한다. */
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

/* 관리자 문구 수정 탭이 이 화면을 띄울 때(stxView=1)는 조회수를 올리지 않는다 (10월 8일 추가) */
if (!(adminViewer && "1".equals(request.getParameter("stxView")))) {
	mgr.increaseHit(boardNo);
	board.setHit(board.getHit() + 1);
}

HashMap<String, String> catMap = mgr.getCategoryMap();
String categoryName = catMap.get(board.getCategory());
if (categoryName == null) categoryName = "";

String statusName = "일반";
if ("OPEN".equals(board.getStatus())) statusName = "댓글 기다리는 중";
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

/* 질문 게시판은 기존 answer와 기존 BOARD 댓글을 화면에서만 하나의 댓글 목록으로 합친다.
   신규 질문 댓글은 answer로 저장하므로 채택 대상은 AnswerBean 항목으로 한정한다. */
Vector<Object> questionCommentList = new Vector<Object>();
if ("QNA".equals(board.getCategory())) {
	for (int i = 0; i < answerList.size(); i++) questionCommentList.add(answerList.get(i));
	for (int i = 0; i < boardCommentList.size(); i++) questionCommentList.add(boardCommentList.get(i));
	Collections.sort(questionCommentList, new Comparator<Object>() {
		public int compare(Object left, Object right) {
			boolean leftPicked = left instanceof AnswerBean && "Y".equals(((AnswerBean)left).getPickYn());
			boolean rightPicked = right instanceof AnswerBean && "Y".equals(((AnswerBean)right).getPickYn());
			if (leftPicked != rightPicked) return leftPicked ? -1 : 1;
			String leftDate = left instanceof AnswerBean
					? ((AnswerBean)left).getRegDate() : ((CommentBean)left).getRegDate();
			String rightDate = right instanceof AnswerBean
					? ((AnswerBean)right).getRegDate() : ((CommentBean)right).getRegDate();
			int dateCompare = leftDate.compareTo(rightDate);
			if (dateCompare != 0) return dateCompare;
			int leftNo = left instanceof AnswerBean
					? ((AnswerBean)left).getAnswerNo() : ((CommentBean)left).getCommentNo();
			int rightNo = right instanceof AnswerBean
					? ((AnswerBean)right).getAnswerNo() : ((CommentBean)right).getCommentNo();
			return leftNo - rightNo;
		}
	});
}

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
boolean canWriteQuestionComment = session.getAttribute("idKey") != null
		&& ("USER".equals(session.getAttribute("typeKey"))
				|| "CAREGIVER".equals(session.getAttribute("typeKey"))
				|| "AGENCY".equals(session.getAttribute("typeKey")))
		&& !"HIDDEN".equals(board.getStatus());
String commentLoginUrl = request.getContextPath() + "/member/login.jsp?url="
		+ java.net.URLEncoder.encode("/community/read.jsp?board_no=" + boardNo,
				java.nio.charset.StandardCharsets.UTF_8);

boolean canPick = session.getAttribute("idKey") != null
		&& board.getMemberId().equals(session.getAttribute("idKey"))
		&& "QNA".equals(board.getCategory())
		&& board.getPickAnswerNo() == 0
		&& !"SOLVED".equals(board.getStatus())
		&& !"HIDDEN".equals(board.getStatus());

PageText pageTxt = new PageText(
"community/read",
"ADMIN".equals(session.getAttribute("typeKey"))
);
%>

<%@ include file="/inc/top.jsp" %>

<style>
  .read-role-blue{background:#eef6fb;color:#4d7da5}
  /* 화면 19 전용: 공통 CSS의 색상과 둥글기를 재사용한다. */
  #readComments [hidden]{display:none!important}
  #readComments .card-head{margin-bottom:12px}
  .comment-list{margin-top:8px}
  .comment-item{padding:12px 0;border-bottom:1px solid var(--line)}
  .comment-item:last-child{border-bottom:0}
  .comment-item.is-picked{padding:12px;background:var(--mint-soft);border-radius:var(--r-sm)}
  .comment-meta{display:flex;align-items:center;gap:7px;flex-wrap:wrap}
  .comment-author{font-size:14px;color:var(--text)}
  .comment-actions{display:flex;align-items:center;gap:8px;margin-left:auto}
  .comment-action-btn,.answer-action-link{
    display:inline-flex;align-items:center;justify-content:center;gap:5px;
    min-height:32px;padding:4px 6px;border:0;border-radius:var(--r-sm);
    background:transparent;box-shadow:none;color:var(--sub);font-size:12px;font-weight:700;cursor:pointer}
  .comment-action-btn:hover,.answer-action-link:hover,
  .comment-action-btn.is-pick,.answer-action-link.is-active{color:var(--mint-dark)}
  .comment-action-btn:focus-visible,.answer-action-link:focus-visible,
  #readComments .btn:focus-visible,#replyDialog .btn:focus-visible,
  #readComments textarea:focus-visible,#replyDialog textarea:focus-visible{
    outline:2px solid var(--mint-dark);outline-offset:2px}
  .answer-action-link svg,.comment-action-btn svg{width:16px;height:16px;flex:none}
  span.answer-action-link{cursor:default}
  .comment-body{margin-top:5px;white-space:pre-wrap;overflow-wrap:anywhere;line-height:1.6}
  .comment-footer{display:flex;align-items:center;flex-wrap:wrap;gap:8px;margin-top:4px;color:var(--sub);font-size:12px}
  .comment-replies{margin:6px 0 0 18px;padding-left:12px;border-left:2px solid var(--line)}
  .comment-reply{padding:8px 0;border-bottom:1px solid var(--line)}
  .comment-reply:last-child{border-bottom:0}
  .comment-compose{margin:0 0 8px}
  .comment-compose .field{margin-bottom:6px}
  .comment-compose textarea{display:block;padding:9px 12px;border-radius:var(--r-sm)}
  .comment-compose .submit-bar{justify-content:flex-end;margin-top:6px}
  .comment-compose .submit-bar .btn{flex:none;height:34px;box-shadow:none;border-radius:var(--r-sm)}
  .answer-action-form{display:flex;align-items:center;margin:0}
  #replyDialog{width:440px;max-height:80vh;overflow:auto;color:var(--text)}
  #replyDialog:not([open]){display:none}
  #replyDialog .card-head{margin-bottom:10px}
  #replyDialog .card-head button{margin-left:auto}
  #replyContext{margin:0 0 12px;color:var(--sub);font-size:13px;overflow-wrap:anywhere}
</style>

<section class="page-head">
  <div class="page-head-inner">
    <div class="crumb">커뮤니티 &nbsp;›&nbsp; <b><%=h(categoryName)%></b></div>
  <h1><%= pageTxt.text("community.read.head.title") %></h1>
  </div>
</section>

<main class="wrap" style="display:flex;gap:24px;align-items:flex-start;">
  <div class="detail-col" style="display:grid;gap:18px;">
  <article class="card">
    <div class="card-head">
      <h2><%= pageTxt.text("community.read.board.title") %></h2>
      <% if ("HIDDEN".equals(board.getStatus())) { %>
        <strong class="badge b-yellow" style="margin-left:auto;"><%= pageTxt.text("community.read.hidden.notice") %></strong>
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
    <%-- 게시글 도움됐어요 등록 연결: 댓글 답변 버튼과 같은 표시 구조를 사용한다. --%>
    <form class="answer-action-form" method="post" action="<%=request.getContextPath()%>/community/helpfulProc.jsp">
      <input type="hidden" name="target_kind" value="BOARD">
      <input type="hidden" name="target_no" value="<%=boardNo%>">
      <input type="hidden" name="board_no" value="<%=boardNo%>">
      <% if (board.getMemberId().equals(helpfulMemberId) || boardHelpful) { %>
        <span class="answer-action-link<%=boardHelpful ? " is-active" : ""%>" <%=boardHelpful ? "aria-label=\"도움됐어요를 눌렀습니다\"" : ""%>>
          <svg viewBox="0 0 16 16" aria-hidden="true" focusable="false"><path d="M6.5 7.5v5.7h-2a1 1 0 0 1-1-1v-3.7a1 1 0 0 1 1-1h2Zm0 5.7h4.2a1.8 1.8 0 0 0 1.75-1.38l.72-3A1.8 1.8 0 0 0 11.42 7H9.5l.45-2.1A1.55 1.55 0 0 0 8.43 3L6.5 7.5v5.7Z" fill="none" stroke="currentColor" stroke-width="1.3" stroke-linecap="round" stroke-linejoin="round"/></svg><span>도움됐어요 <%=boardHelpfulCount%></span>
        </span>
      <% } else { %>
        <button type="submit" class="answer-action-link"><svg viewBox="0 0 16 16" aria-hidden="true" focusable="false"><path d="M6.5 7.5v5.7h-2a1 1 0 0 1-1-1v-3.7a1 1 0 0 1 1-1h2Zm0 5.7h4.2a1.8 1.8 0 0 0 1.75-1.38l.72-3A1.8 1.8 0 0 0 11.42 7H9.5l.45-2.1A1.55 1.55 0 0 0 8.43 3L6.5 7.5v5.7Z" fill="none" stroke="currentColor" stroke-width="1.3" stroke-linecap="round" stroke-linejoin="round"/></svg><span>도움됐어요 <%=boardHelpfulCount%></span></button>
      <% } %>
    </form>
  </article>

  <%
  boolean questionBoard = "QNA".equals(board.getCategory());
  Vector<Object> displayComments = new Vector<Object>();
  if (questionBoard) displayComments.addAll(questionCommentList);
  else displayComments.addAll(boardCommentList);
  int ordinaryCommentCount = 0;
  %>
  <section class="card" id="readComments" data-board-no="<%=boardNo%>">
    <div class="card-head">
      <h2><%=pageTxt.text("community.read.comment.title")%></h2>
      <span><%=displayComments.size()%>개</span>
    </div>
    <% if (questionBoard ? canWriteQuestionComment : canWriteComment) { %>
      <form class="comment-compose" method="post"
            action="<%=request.getContextPath()%>/community/<%=questionBoard ? "answerProc.jsp" : "commentProc.jsp"%>">
        <input type="hidden" name="board_no" value="<%=boardNo%>">
        <% if (!questionBoard) { %>
          <input type="hidden" name="target_kind" value="BOARD">
          <input type="hidden" name="target_no" value="<%=boardNo%>">
        <% } %>
        <div class="field">
          <textarea id="boardCommentContent" name="content" rows="2" maxlength="500" placeholder="댓글을 적어 주세요." required></textarea>
        </div>
        <div class="submit-bar"><button type="submit" class="btn btn-primary btn-sm">댓글 등록</button></div>
      </form>
    <% } else if (memberId == null) { %>
      <div class="notice-line"><%=pageTxt.text("community.read.comment.login.before")%>
        <a class="btn btn-ghost btn-sm" href="<%=h(commentLoginUrl)%>">로그인</a><%=pageTxt.text("community.read.comment.login.after")%></div>
    <% } %>

    <div class="comment-list" id="readCommentList">
    <% for (Object entry : displayComments) {
         AnswerBean answer = entry instanceof AnswerBean ? (AnswerBean)entry : null;
         CommentBean comment = entry instanceof CommentBean ? (CommentBean)entry : null;
         String entryMemberId = answer != null ? answer.getMemberId() : comment.getMemberId();
         String entryContent = answer != null ? answer.getContent() : comment.getContent();
         String entryDate = answer != null ? answer.getRegDate() : comment.getRegDate();
         String entryId = answer != null ? "answer-" + answer.getAnswerNo() : "comment-" + comment.getCommentNo();
         if (!commentMemberMap.containsKey(entryMemberId)) {
             commentMemberMap.put(entryMemberId, memberMgr.getMember(entryMemberId));
         }
         MemberBean entryMember = commentMemberMap.get(entryMemberId);
         String entryWriter = writerName(answerMgr, entryMember);
         String entryRole = writerRoleName(entryMember == null ? null : entryMember.getMemberType());
         String entryRoleClass = writerRoleClass(entryMember == null ? null : entryMember.getMemberType());
         boolean entryOwner = memberId != null && memberId.equals(entryMemberId);
         boolean entryPicked = questionBoard && answer != null && "Y".equals(answer.getPickYn());
         if (!entryPicked) ordinaryCommentCount++;
         Vector<CommentBean> replies = answer != null
             ? mgr.getCommentList("ANSWER", answer.getAnswerNo()) : new Vector<CommentBean>();
    %>
      <article class="comment-item<%=entryPicked ? " is-picked" : ""%>" id="<%=entryId%>"
               data-ordinary="<%=!entryPicked%>" data-reply-count="<%=replies.size()%>"
               <%=!entryPicked && ordinaryCommentCount > 5 ? "hidden" : ""%>>
        <div class="comment-meta">
          <b class="comment-author"><%=h(entryWriter)%></b>
          <% if (entryPicked) { %><span class="badge b-mint">채택</span><% } %>
          <% if (entryRole.length() > 0) { %><span class="badge <%=entryRoleClass%>"><%=h(entryRole)%></span><% } %>
          <div class="comment-actions">
            <% if (answer != null && canPick && !entryOwner && !entryPicked) { %>
              <form class="answer-action-form" method="post" action="<%=request.getContextPath()%>/community/answerProc.jsp">
                <input type="hidden" name="act" value="pick">
                <input type="hidden" name="board_no" value="<%=boardNo%>">
                <input type="hidden" name="answer_no" value="<%=answer.getAnswerNo()%>">
                <button type="submit" class="comment-action-btn is-pick">채택하기</button>
              </form>
            <% } %>
            <% if (comment != null && entryOwner) { %>
              <form class="answer-action-form" method="post" action="<%=request.getContextPath()%>/community/commentProc.jsp"
                    onsubmit="return confirm('댓글을 삭제하시겠습니까?');">
                <input type="hidden" name="act" value="delete">
                <input type="hidden" name="comment_no" value="<%=comment.getCommentNo()%>">
                <input type="hidden" name="board_no" value="<%=boardNo%>">
                <button type="submit" class="comment-action-btn">삭제</button>
              </form>
            <% } %>
          </div>
        </div>
        <div class="comment-body"><%=h(entryContent)%></div>
        <div class="comment-footer">
          <span><%=h(entryDate)%></span>
          <% if (answer != null) {
               int helpfulCount = mgr.getHelpfulCount("ANSWER", answer.getAnswerNo());
               boolean entryHelpful = memberId != null && mgr.isHelpful("ANSWER", answer.getAnswerNo(), memberId);
               if (entryOwner || entryHelpful) { %>
            <span class="answer-action-link<%=entryHelpful ? " is-active" : ""%>" <%=entryHelpful ? "aria-label=\"도움됐어요를 눌렀습니다\"" : ""%>>
              <svg viewBox="0 0 16 16" aria-hidden="true" focusable="false"><path d="M6.5 7.5v5.7h-2a1 1 0 0 1-1-1v-3.7a1 1 0 0 1 1-1h2Zm0 5.7h4.2a1.8 1.8 0 0 0 1.75-1.38l.72-3A1.8 1.8 0 0 0 11.42 7H9.5l.45-2.1A1.55 1.55 0 0 0 8.43 3L6.5 7.5v5.7Z" fill="none" stroke="currentColor" stroke-width="1.3" stroke-linecap="round" stroke-linejoin="round"/></svg><span>도움됐어요 <%=helpfulCount%></span>
            </span>
            <% } else { %>
            <form class="answer-action-form" method="post" action="<%=request.getContextPath()%>/community/helpfulProc.jsp">
              <input type="hidden" name="target_kind" value="ANSWER">
              <input type="hidden" name="target_no" value="<%=answer.getAnswerNo()%>">
              <input type="hidden" name="board_no" value="<%=boardNo%>">
              <button type="submit" class="answer-action-link"><svg viewBox="0 0 16 16" aria-hidden="true" focusable="false"><path d="M6.5 7.5v5.7h-2a1 1 0 0 1-1-1v-3.7a1 1 0 0 1 1-1h2Zm0 5.7h4.2a1.8 1.8 0 0 0 1.75-1.38l.72-3A1.8 1.8 0 0 0 11.42 7H9.5l.45-2.1A1.55 1.55 0 0 0 8.43 3L6.5 7.5v5.7Z" fill="none" stroke="currentColor" stroke-width="1.3" stroke-linecap="round" stroke-linejoin="round"/></svg><span>도움됐어요 <%=helpfulCount%></span></button>
            </form>
            <% } %>
            <% if (canWriteComment) { %>
              <button type="button" class="answer-action-link" data-reply-target="<%=answer.getAnswerNo()%>"
                      aria-haspopup="dialog" aria-controls="replyDialog"><svg viewBox="0 0 16 16" aria-hidden="true" focusable="false"><path d="M4 3h8a2 2 0 0 1 2 2v5a2 2 0 0 1-2 2H7l-4 2v-2a2 2 0 0 1-1-2V5a2 2 0 0 1 2-2Z" fill="none" stroke="currentColor" stroke-width="1.3" stroke-linejoin="round"/></svg><span>답글 달기</span></button>
            <% } else if (memberId == null) { %>
              <a class="answer-action-link" href="<%=h(commentLoginUrl)%>"><svg viewBox="0 0 16 16" aria-hidden="true" focusable="false"><path d="M4 3h8a2 2 0 0 1 2 2v5a2 2 0 0 1-2 2H7l-4 2v-2a2 2 0 0 1-1-2V5a2 2 0 0 1 2-2Z" fill="none" stroke="currentColor" stroke-width="1.3" stroke-linejoin="round"/></svg><span>답글 달기</span></a>
            <% } %>
          <% } %>
        </div>
        <% if (!replies.isEmpty()) { %>
          <div class="comment-replies" id="replies-<%=answer.getAnswerNo()%>">
          <% for (int j = 0; j < replies.size(); j++) {
               CommentBean reply = replies.get(j);
               if (!commentMemberMap.containsKey(reply.getMemberId())) {
                   commentMemberMap.put(reply.getMemberId(), memberMgr.getMember(reply.getMemberId()));
               }
               MemberBean replyMember = commentMemberMap.get(reply.getMemberId());
               String replyRole = writerRoleName(replyMember == null ? null : replyMember.getMemberType());
          %>
            <div class="comment-reply" <%=j > 0 ? "data-extra-reply hidden" : ""%>>
              <div class="comment-meta">
                <b class="comment-author"><%=h(writerName(answerMgr, replyMember))%></b>
                <% if (replyRole.length() > 0) { %>
                  <span class="badge <%=writerRoleClass(replyMember.getMemberType())%>"><%=h(replyRole)%></span>
                <% } %>
                <% if (memberId != null && memberId.equals(reply.getMemberId())) { %>
                  <form class="comment-actions" method="post" action="<%=request.getContextPath()%>/community/commentProc.jsp"
                        onsubmit="return confirm('댓글을 삭제하시겠습니까?');">
                    <input type="hidden" name="act" value="delete">
                    <input type="hidden" name="comment_no" value="<%=reply.getCommentNo()%>">
                    <input type="hidden" name="board_no" value="<%=boardNo%>">
                    <button type="submit" class="comment-action-btn">삭제</button>
                  </form>
                <% } %>
              </div>
              <div class="comment-body"><%=h(reply.getContent())%></div>
              <div class="comment-footer"><span><%=h(reply.getRegDate())%></span></div>
            </div>
          <% } %>
          </div>
          <% if (replies.size() > 1) { %>
            <button type="button" class="answer-action-link" data-replies-toggle
                    aria-controls="replies-<%=answer.getAnswerNo()%>" aria-expanded="false"
                    data-remaining="<%=replies.size() - 1%>">답글 <%=replies.size() - 1%>개 더보기</button>
          <% } %>
        <% } %>
      </article>
    <% } %>
    </div>
    <button type="button" class="answer-action-link" id="moreComments" aria-controls="readCommentList"
            <%=ordinaryCommentCount <= 5 ? "hidden" : ""%>>댓글 더보기</button>
    <span id="commentDisplayStatus" class="hint" role="status" aria-live="polite"></span>
  </section>

  </div>

  <aside class="side-col" style="width:280px;">
    <section class="act-card">
    <h3><%= pageTxt.text("community.read.info.title") %></h3>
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


<% if (questionBoard && canWriteComment) { %>
<dialog id="replyDialog" class="card" aria-labelledby="replyTitle" aria-describedby="replyContext">
  <div class="card-head">
    <h2 id="replyTitle">답글 작성</h2>
    <button type="button" class="comment-action-btn" data-close-reply aria-label="닫기">
      <svg viewBox="0 0 16 16" aria-hidden="true" focusable="false"><path d="m4 4 8 8M12 4l-8 8" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round"/></svg>
    </button>
  </div>
  <p id="replyContext"></p>
  <form id="replyForm" class="comment-compose" method="post" action="<%=request.getContextPath()%>/community/commentProc.jsp">
    <input type="hidden" name="target_kind" value="ANSWER">
    <input type="hidden" name="target_no" id="replyTarget">
    <input type="hidden" name="board_no" value="<%=boardNo%>">
    <div class="field">
      <label for="replyContent">답글</label>
      <textarea id="replyContent" name="content" rows="4" maxlength="500" placeholder="답글을 적어 주세요." required></textarea>
    </div>
    <div class="submit-bar">
      <button type="button" class="btn btn-ghost btn-sm" data-close-reply>취소</button>
      <button type="submit" class="btn btn-primary btn-sm">등록</button>
    </div>
  </form>
</dialog>
<% } %>

<script>
(function() {
  var section = document.getElementById("readComments");
  var ordinary = Array.from(section.querySelectorAll('[data-ordinary="true"]'));
  var more = document.getElementById("moreComments");
  var status = document.getElementById("commentDisplayStatus");
  var visibleCount = Math.min(5, ordinary.length);
  function showComments(count) {
    visibleCount = Math.min(count, ordinary.length);
    ordinary.forEach(function(item, index) { item.hidden = index >= visibleCount; });
    more.hidden = visibleCount >= ordinary.length;
  }
  more.addEventListener("click", function() {
    var firstNew = ordinary[visibleCount];
    showComments(visibleCount + 5);
    status.textContent = "일반 댓글 " + ordinary.length + "개 중 " + visibleCount + "개 표시";
    if (firstNew) {
      firstNew.tabIndex = -1;
      firstNew.focus({preventScroll: true});
    }
  });
  function expandReplies(button, expanded) {
    var area = document.getElementById(button.getAttribute("aria-controls"));
    area.querySelectorAll("[data-extra-reply]").forEach(function(reply) { reply.hidden = !expanded; });
    button.setAttribute("aria-expanded", String(expanded));
    button.textContent = expanded ? "답글 접기" : "답글 " + button.dataset.remaining + "개 더보기";
  }
  section.querySelectorAll("[data-replies-toggle]").forEach(function(button) {
    button.addEventListener("click", function() {
      expandReplies(button, button.getAttribute("aria-expanded") !== "true");
    });
  });

  var dialog = document.getElementById("replyDialog");
  var replyForm = document.getElementById("replyForm");
  var replyContent = document.getElementById("replyContent");
  var replyTrigger = null;
  var storageKey = "read-reply-" + section.dataset.boardNo;
  if (dialog) {
    section.querySelectorAll("[data-reply-target]").forEach(function(button) {
      button.addEventListener("click", function() {
        replyTrigger = button;
        replyForm.reset();
        var parent = button.closest(".comment-item");
        document.getElementById("replyTarget").value = button.dataset.replyTarget;
        document.getElementById("replyContext").textContent =
          parent.querySelector(".comment-author").textContent + " · " +
          parent.querySelector(".comment-body").textContent.trim().slice(0, 100);
        dialog.showModal();
        replyContent.focus();
      });
    });
    dialog.querySelectorAll("[data-close-reply]").forEach(function(button) {
      button.addEventListener("click", function() { dialog.close(); });
    });
    // ESC는 dialog의 기본 cancel 동작을 사용한다. 닫을 때 초안과 검증 메시지를 지운다.
    dialog.addEventListener("close", function() {
      replyForm.reset();
      replyContent.setCustomValidity("");
      if (replyTrigger) replyTrigger.focus();
    });
    replyForm.addEventListener("submit", function() {
      if (!replyContent.value.trim()) return;
      var parent = replyTrigger.closest(".comment-item");
      // 기존 POST/redirect로 목록을 다시 읽은 뒤, 등록한 부모 위치를 복원한다.
      try {
        sessionStorage.setItem(storageKey, JSON.stringify({
          parent: parent.id, count: Number(parent.dataset.replyCount), visible: visibleCount
        }));
      } catch (e) { /* 저장소가 차단되어도 기존 폼 등록은 계속한다. */ }
    });
  }

  document.querySelectorAll("#readComments form, #replyForm").forEach(function(form) {
    var input = form.querySelector("textarea");
    if (input) {
      input.addEventListener("input", function() { input.setCustomValidity(""); });
    }
    form.addEventListener("submit", function(event) {
      if (event.defaultPrevented) return;
      if (input && !input.value.trim()) {
        event.preventDefault();
        input.setCustomValidity("내용을 입력해 주세요.");
        input.reportValidity();
        return;
      }
      if (form.dataset.submitting === "true") {
        event.preventDefault();
        return;
      }
      form.dataset.submitting = "true";
      form.querySelectorAll('button[type="submit"]').forEach(function(button) { button.disabled = true; });
    });
  });
  window.addEventListener("pageshow", function() {
    document.querySelectorAll('form[data-submitting="true"]').forEach(function(form) {
      delete form.dataset.submitting;
      form.querySelectorAll('button[type="submit"]').forEach(function(button) { button.disabled = false; });
    });
  });

  try {
    var saved = JSON.parse(sessionStorage.getItem(storageKey));
    sessionStorage.removeItem(storageKey);
    if (saved && /^answer-\d+$/.test(saved.parent)) {
      var parent = document.getElementById(saved.parent);
      if (parent) {
        var index = ordinary.indexOf(parent);
        showComments(Math.max(5, Number(saved.visible) || 5, Math.ceil((index + 1) / 5) * 5));
        if (Number(parent.dataset.replyCount) > saved.count) {
          var toggle = parent.querySelector("[data-replies-toggle]");
          if (toggle) expandReplies(toggle, true);
        }
        parent.scrollIntoView({block: "center"});
      }
    }
  } catch (e) { /* 복원 정보가 없으면 기본 5개/답글 1개 표시를 유지한다. */ }
})();
</script>

<%@ include file="/inc/bottom.jsp" %>
