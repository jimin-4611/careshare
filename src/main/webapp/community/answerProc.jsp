<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="careshare.common.AlarmBean" %>
<%@ page import="careshare.common.AlarmMgr" %>
<%@ page import="careshare.community.AnswerBean" %>
<%@ page import="careshare.community.AnswerMgr" %>
<%@ page import="careshare.community.BoardBean" %>
<%@ page import="careshare.community.BoardMgr" %>
<%
/* 화면 19 · 답변 등록·채택 처리 (CMU-06, CMU-08)
   화면 없이 검증·저장·알림 생성 뒤 게시글 상세로 돌려보낸다. */
if (session.getAttribute("idKey") == null) {
	response.sendRedirect(request.getContextPath() + "/member/login.jsp");
	return;
}

String idKey = (String)session.getAttribute("idKey");
String typeKey = (String)session.getAttribute("typeKey");
String act = request.getParameter("act");
int boardNo = 0;
try { boardNo = Integer.parseInt(request.getParameter("board_no")); } catch (Exception e2) {}

if (boardNo <= 0) {
	response.sendRedirect(request.getContextPath() + "/community/list.jsp");
	return;
}

BoardMgr boardMgr = new BoardMgr();

/* 답변 채택 (CMU-08) */
if ("pick".equals(act)) {
	int answerNo = 0;
	try { answerNo = Integer.parseInt(request.getParameter("answer_no")); } catch (Exception e2) {}

	BoardBean board = boardMgr.getBoard(boardNo, idKey);
	if (answerNo <= 0 || board == null || !"QNA".equals(board.getCategory())
			|| !idKey.equals(board.getMemberId()) || "SOLVED".equals(board.getStatus())
			|| "HIDDEN".equals(board.getStatus()) || board.getPickAnswerNo() > 0) {
		response.sendRedirect(request.getContextPath() + "/community/list.jsp");
		return;
	}

	AnswerMgr answerMgr = new AnswerMgr();
	AnswerBean pickedAnswer = answerMgr.getAnswer(answerNo, boardNo);
	/* 자기 답변은 채택할 수 없다. 자기 질문에 자기가 답하고 채택해서 돌보미 채택 수를 올리는 일을 막는다 (10월 8일 추가) */
	if (pickedAnswer == null || !"N".equals(pickedAnswer.getPickYn()) || idKey.equals(pickedAnswer.getMemberId())) {
		response.sendRedirect(request.getContextPath() + "/community/read.jsp?board_no=" + boardNo);
		return;
	}
	if (idKey.equals(pickedAnswer.getMemberId())) {
		response.sendRedirect(request.getContextPath() + "/community/read.jsp?board_no=" + boardNo);
		return;
	}

	answerMgr.pickAnswer(boardNo, answerNo, idKey);

	/* 트랜잭션이 실제로 이 답변을 채택했을 때만 답변 작성자에게 알린다. */
	BoardBean pickedBoard = boardMgr.getBoard(boardNo, idKey);
	if (pickedBoard != null && pickedBoard.getPickAnswerNo() == answerNo
			&& "SOLVED".equals(pickedBoard.getStatus())) {
		AlarmBean alarm = new AlarmBean();
		alarm.setMemberId(pickedAnswer.getMemberId());
		alarm.setAlarmKind("BOARD");
		alarm.setContent("작성하신 답변이 채택되었습니다.");
		alarm.setLinkUrl("/community/read.jsp?board_no=" + boardNo);
		new AlarmMgr().insertAlarm(alarm);
	}

	response.sendRedirect(request.getContextPath() + "/community/read.jsp?board_no=" + boardNo);
	return;
}

if (!"USER".equals(typeKey) && !"CAREGIVER".equals(typeKey) && !"AGENCY".equals(typeKey)) {
	response.sendRedirect(request.getContextPath() + "/community/list.jsp");
	return;
}

String content = request.getParameter("content");
if (content == null || "".equals(content.trim())) {
	response.sendRedirect(request.getContextPath() + "/community/read.jsp?board_no=" + boardNo);
	return;
}

BoardBean board = boardMgr.getBoard(boardNo, idKey);
if (board == null || !"QNA".equals(board.getCategory()) || "HIDDEN".equals(board.getStatus())) {
	response.sendRedirect(request.getContextPath() + "/community/list.jsp");
	return;
}

AnswerBean answer = new AnswerBean();
answer.setBoardNo(boardNo);
answer.setMemberId(idKey);
answer.setContent(content.trim());
new AnswerMgr().insertAnswer(answer);

AlarmBean alarm = new AlarmBean();
alarm.setMemberId(board.getMemberId());
alarm.setAlarmKind("BOARD");
alarm.setContent("작성하신 질문에 새 댓글이 등록되었습니다.");
alarm.setLinkUrl("/community/read.jsp?board_no=" + boardNo);
new AlarmMgr().insertAlarm(alarm);

response.sendRedirect(request.getContextPath() + "/community/read.jsp?board_no=" + boardNo);
%>
