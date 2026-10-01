<%@page import="careshare.share.AgencyBean"%>
<%@page import="careshare.share.AgencyMgr"%>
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

// 기관 질문 관리 화면에서 등록한 답변인지 확인
String from = request.getParameter("from");
boolean agencyAnswer = "agency".equals(from) && "AGENCY".equals(typeKey);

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
	if (pickedAnswer == null || !"N".equals(pickedAnswer.getPickYn())) {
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

//빈 답변이면 이전 화면으로 이동
if (content == null || "".equals(content.trim())) {
	if (agencyAnswer) {
		response.sendRedirect(request.getContextPath() + "/share/qnaManage.jsp?tab=qna");
	} else {
		response.sendRedirect(request.getContextPath() + "/community/read.jsp?board_no=" + boardNo);
	}
	return;
}

// 기관 답변은 해당 기관에 등록된 질문인지 확인
BoardBean board = null;

if (agencyAnswer) {
    AgencyMgr agencyMgr = new AgencyMgr();
    AgencyBean agency = agencyMgr.getAgencyByMemberId(idKey);

    if (agency == null) {
        response.sendRedirect(request.getContextPath() + "/share/qnaManage.jsp?tab=qna");
        return;
    }

    // 현재 기관에 등록된 질문만 조회
    board = boardMgr.getAgencyQna(boardNo, agency.getAgencyNo());
} else {
    board = boardMgr.getBoard(boardNo, idKey);
}

if (board == null || !"QNA".equals(board.getCategory()) || "HIDDEN".equals(board.getStatus())) {
    if (agencyAnswer) {
        response.sendRedirect(request.getContextPath() + "/share/qnaManage.jsp?tab=qna");
    } else {
        response.sendRedirect(request.getContextPath() + "/community/list.jsp");
    }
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
alarm.setContent("작성하신 질문에 새 답변이 등록되었습니다.");
alarm.setLinkUrl("/community/read.jsp?board_no=" + boardNo);
new AlarmMgr().insertAlarm(alarm);

//기관 답변이면 질문 관리 화면, 일반 답변이면 게시글 상세 화면으로 이동
if (agencyAnswer) {
	response.sendRedirect(request.getContextPath() + "/share/qnaManage.jsp?tab=qna");
} else {
	response.sendRedirect(request.getContextPath() + "/community/read.jsp?board_no=" + boardNo);
}
%>
