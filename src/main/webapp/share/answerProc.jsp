<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="careshare.common.AlarmBean" %>
<%@ page import="careshare.common.AlarmMgr" %>
<%@ page import="careshare.community.AnswerBean" %>
<%@ page import="careshare.community.AnswerMgr" %>
<%@ page import="careshare.community.BoardBean" %>
<%@ page import="careshare.community.BoardMgr" %>
<%@ page import="careshare.community.CommentBean" %>
<%@ page import="careshare.share.AgencyBean" %>
<%@ page import="careshare.share.AgencyMgr" %>

<%
/* 화면 23 · 기관 질문 답변·후기 답글 처리 (MYP-07)
   기관에 등록된 질문에는 답변(answer)을 등록하고,
   기관이 받은 후기에는 답글(comment)을 등록한 뒤 후기·질문 관리 화면으로 돌아간다.
   (참고) community/answerProc.jsp에서 처리하던 기관 질문 답변 기능을 share/answerProc.jsp로 이동 */

request.setCharacterEncoding("UTF-8");

String memberId = (String)session.getAttribute("idKey");
String typeKey = (String)session.getAttribute("typeKey");

/* 기관 로그인 확인 */
if (memberId == null || !"AGENCY".equals(typeKey)) {
    response.sendRedirect(request.getContextPath() + "/member/login.jsp");
    return;
}

String targetNoStr = request.getParameter("target_no");
String content = request.getParameter("content");
String type = request.getParameter("type");

int targetNo = 0;
try {
    targetNo = Integer.parseInt(targetNoStr);
} catch (Exception e) {}

/* 입력값 확인 */
if (targetNo <= 0 || content == null || "".equals(content.trim()) || (!"qna".equals(type) && !"review".equals(type))) {
    response.sendRedirect(request.getContextPath() + "/share/qnaManage.jsp");
    return;
}

/* 로그인한 기관 정보 조회 */
AgencyMgr agencyMgr = new AgencyMgr();
AgencyBean agency = agencyMgr.getAgencyByMemberId(memberId);

if (agency == null) {
    response.sendRedirect(request.getContextPath() + "/share/qnaManage.jsp");
    return;
}

BoardMgr boardMgr = new BoardMgr();

/* 질문 답변 등록 */
if ("qna".equals(type)) {

    BoardBean qna = boardMgr.getAgencyQna(targetNo, agency.getAgencyNo());

    if (qna == null) {
        response.sendRedirect(request.getContextPath() + "/share/qnaManage.jsp?tab=qna");
        return;
    }

    AnswerBean answer = new AnswerBean();
    answer.setBoardNo(targetNo);
    answer.setMemberId(memberId);
    answer.setContent(content.trim());

    new AnswerMgr().insertAnswer(answer);

    /* 질문 작성자에게 알림 */
    AlarmBean alarm = new AlarmBean();
    alarm.setMemberId(qna.getMemberId());
    alarm.setAlarmKind("BOARD");
    alarm.setContent("작성하신 질문에 새 답변이 등록되었습니다.");
    alarm.setLinkUrl("/community/read.jsp?board_no=" + targetNo);

    new AlarmMgr().insertAlarm(alarm);

    response.sendRedirect(request.getContextPath() + "/share/qnaManage.jsp?tab=qna");
    return;
}

/* 후기 답글 등록 */
if ("review".equals(type)) {

    BoardBean review =
        boardMgr.getAgencyReview(targetNo, agency.getAgencyNo());

    if (review == null) {
        response.sendRedirect(request.getContextPath() + "/share/qnaManage.jsp?tab=review");
        return;
    }

    CommentBean comment = new CommentBean();
    comment.setTargetKind("BOARD");
    comment.setTargetNo(targetNo);
    comment.setMemberId(memberId);
    comment.setContent(content.trim());

    boardMgr.insertComment(comment);

    response.sendRedirect(request.getContextPath() + "/share/qnaManage.jsp?tab=review");
    return;
}
%>