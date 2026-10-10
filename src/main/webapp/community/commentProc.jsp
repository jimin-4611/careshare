<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="careshare.community.AnswerBean" %>
<%@ page import="careshare.community.AnswerMgr" %>
<%@ page import="careshare.community.BoardBean" %>
<%@ page import="careshare.community.BoardMgr" %>
<%@ page import="careshare.community.CommentBean" %>
<%@ page import="careshare.common.AlarmBean" %>
<%@ page import="careshare.common.AlarmMgr" %>
<%@ page import="java.net.URLEncoder" %>
<%
// 게시글·답변 댓글 등록·삭제 처리 (10월 2일 추가)
request.setCharacterEncoding("UTF-8");

String act = request.getParameter("act");
int boardNo = 0;
try { boardNo = Integer.parseInt(request.getParameter("board_no")); } catch (Exception e2) {}

if (boardNo <= 0 || (act != null && !"delete".equals(act))) {
	response.sendRedirect(request.getContextPath() + "/community/list.jsp");
	return;
}

String commentMemberId = (String)session.getAttribute("idKey");
String commentType = (String)session.getAttribute("typeKey");
if (commentMemberId == null) {
	String loginUrl = "/community/read.jsp?board_no=" + boardNo;
	response.sendRedirect(request.getContextPath() + "/member/login.jsp?url="
			+ URLEncoder.encode(loginUrl, "UTF-8"));
	return;
}

if (!"USER".equals(commentType) && !"CAREGIVER".equals(commentType)
		&& !"AGENCY".equals(commentType) && !"ADMIN".equals(commentType)) {
	response.sendRedirect(request.getContextPath() + "/community/list.jsp");
	return;
}

if ("delete".equals(act)) {
	// 본인 댓글만 삭제 처리 (10월 2일 추가)
	int commentNo = 0;
	try { commentNo = Integer.parseInt(request.getParameter("comment_no")); } catch (Exception e2) {}
	if (commentNo > 0) {
		new BoardMgr().deleteComment(commentNo, commentMemberId);
	}
	response.sendRedirect(request.getContextPath() + "/community/read.jsp?board_no=" + boardNo);
	return;
}

String targetKind = request.getParameter("target_kind");
int targetNo = 0;
try { targetNo = Integer.parseInt(request.getParameter("target_no")); } catch (Exception e2) {}
if ((!"BOARD".equals(targetKind) && !"ANSWER".equals(targetKind)) || targetNo <= 0) {
	response.sendRedirect(request.getContextPath() + "/community/list.jsp");
	return;
}

BoardMgr boardMgr = new BoardMgr();
if ("BOARD".equals(targetKind)) {
	BoardBean board = boardMgr.getBoard(targetNo, commentMemberId);
	if (board == null) {
		response.sendRedirect(request.getContextPath() + "/community/list.jsp");
		return;
	}
	boardNo = board.getBoardNo();
} else {
	AnswerBean answer = new AnswerMgr().getAnswer(targetNo);
	if (answer == null) {
		response.sendRedirect(request.getContextPath() + "/community/list.jsp");
		return;
	}
	BoardBean board = boardMgr.getBoard(answer.getBoardNo(), commentMemberId);
	if (board == null) {
		response.sendRedirect(request.getContextPath() + "/community/list.jsp");
		return;
	}
	boardNo = answer.getBoardNo();
}

String content = request.getParameter("content");
if (content == null || "".equals(content.trim()) || content.trim().length() > 500) {
	response.sendRedirect(request.getContextPath() + "/community/read.jsp?board_no=" + boardNo);
	return;
}

/* 질문 게시판의 신규 입력은 화면 경로와 무관하게 answer로 저장한다.
   기존 comment 테이블의 질문 댓글은 그대로 보존하고, 이 분기에서는 새 행만 만든다. */
if ("BOARD".equals(targetKind)) {
	BoardBean question = boardMgr.getBoard(boardNo, commentMemberId);
	if (question != null && "QNA".equals(question.getCategory())) {
		if (!"USER".equals(commentType) && !"CAREGIVER".equals(commentType)
				&& !"AGENCY".equals(commentType)) {
			response.sendRedirect(request.getContextPath() + "/community/list.jsp");
			return;
		}
		if ("HIDDEN".equals(question.getStatus())) {
			response.sendRedirect(request.getContextPath() + "/community/read.jsp?board_no=" + boardNo);
			return;
		}
		AnswerBean answer = new AnswerBean();
		answer.setBoardNo(boardNo);
		answer.setMemberId(commentMemberId);
		answer.setContent(content.trim());
		new AnswerMgr().insertAnswer(answer);

		AlarmBean alarm = new AlarmBean();
		alarm.setMemberId(question.getMemberId());
		alarm.setAlarmKind("BOARD");
		alarm.setContent("작성하신 질문에 새 댓글이 등록되었습니다.");
		alarm.setLinkUrl("/community/read.jsp?board_no=" + boardNo);
		new AlarmMgr().insertAlarm(alarm);

		response.sendRedirect(request.getContextPath() + "/community/read.jsp?board_no=" + boardNo);
		return;
	}
}

CommentBean comment = new CommentBean();
comment.setTargetKind(targetKind);
comment.setTargetNo(targetNo);
comment.setMemberId(commentMemberId);
comment.setContent(content.trim());
boardMgr.insertComment(comment);

response.sendRedirect(request.getContextPath() + "/community/read.jsp?board_no=" + boardNo);
%>
