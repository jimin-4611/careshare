<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="careshare.community.AnswerBean" %>
<%@ page import="careshare.community.AnswerMgr" %>
<%@ page import="careshare.community.BoardBean" %>
<%@ page import="careshare.community.BoardMgr" %>
<%@ page import="java.net.URLEncoder" %>
<%
// 게시글·답변 도움됐어요 등록 처리 (10월 2일 추가)
request.setCharacterEncoding("UTF-8");

String targetKind = request.getParameter("target_kind");
int targetNo = 0;
int boardNo = 0;
try { targetNo = Integer.parseInt(request.getParameter("target_no")); } catch (Exception e2) {}
try { boardNo = Integer.parseInt(request.getParameter("board_no")); } catch (Exception e2) {}

if ((!"BOARD".equals(targetKind) && !"ANSWER".equals(targetKind)) || targetNo <= 0 || boardNo <= 0) {
	response.sendRedirect(request.getContextPath() + "/community/list.jsp");
	return;
}

String idKey = (String)session.getAttribute("idKey");
if (idKey == null) {
	String loginUrl = "/community/read.jsp?board_no=" + boardNo;
	response.sendRedirect(request.getContextPath() + "/member/login.jsp?url="
			+ URLEncoder.encode(loginUrl, "UTF-8"));
	return;
}

BoardMgr boardMgr = new BoardMgr();
if ("BOARD".equals(targetKind)) {
	BoardBean board = boardMgr.getBoard(targetNo, idKey);
	if (board == null) {
		response.sendRedirect(request.getContextPath() + "/community/list.jsp");
		return;
	}
	boardNo = board.getBoardNo();
	// 게시글 작성자의 자기 글 도움됐어요 등록 차단 (10월 2일 추가)
	if (idKey.equals(board.getMemberId())) {
		response.sendRedirect(request.getContextPath() + "/community/read.jsp?board_no=" + boardNo);
		return;
	}
} else {
	AnswerBean answer = new AnswerMgr().getAnswer(targetNo);
	if (answer == null) {
		response.sendRedirect(request.getContextPath() + "/community/list.jsp");
		return;
	}
	if (idKey.equals(answer.getMemberId())) {
		response.sendRedirect(request.getContextPath() + "/community/read.jsp?board_no=" + answer.getBoardNo());
		return;
	}
	BoardBean board = boardMgr.getBoard(answer.getBoardNo(), idKey);
	if (board == null) {
		response.sendRedirect(request.getContextPath() + "/community/list.jsp");
		return;
	}
	boardNo = answer.getBoardNo();
	/* 자기 답변에도 도움됐어요를 누를 수 없다 (게시글과 같은 규칙, 10월 8일 추가) */
	if (idKey.equals(answer.getMemberId())) {
		response.sendRedirect(request.getContextPath() + "/community/read.jsp?board_no=" + boardNo);
		return;
	}
}

if (!boardMgr.isHelpful(targetKind, targetNo, idKey)) {
	boardMgr.insertHelpful(targetKind, targetNo, idKey);
}

response.sendRedirect(request.getContextPath() + "/community/read.jsp?board_no=" + boardNo);
%>
