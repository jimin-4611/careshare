<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="careshare.care.CareLinkBean" %>
<%@ page import="careshare.care.ChatMgr" %>
<%@ page import="careshare.care.MatchMgr" %>
<%
/* ════════════════════════════════════════════════════════════════
   작은 화면 처리 · 돌봄 요청 보내기      담당 : 케어 ②
   기능 : MAT-08
   테이블 : care_link, chat_message, alarm
   ── 모집 중인 내 요청서로, 구직 중인 공고의 돌보미에게만 보낸다 (MatchMgr.checkRequestSend 가 확인한다).
      회원 유형은 따지지 않는다 — 돌보미도 보호자처럼 요청서를 쓸 수 있다. 자기 자신에게는 못 보낸다.
   ── 처리 파일이라 화면을 내보내지 않는다. 결과는 sendRedirect 로 알린다.
   ════════════════════════════════════════════════════════════════ */

request.setCharacterEncoding("UTF-8");
String ctx = request.getContextPath();

String memberId = (String) session.getAttribute("idKey");
if (memberId == null) {
	response.sendRedirect(ctx + "/member/login.jsp");
	return;
}

String cgvId = request.getParameter("id");
if (cgvId == null || !cgvId.matches("[A-Za-z0-9_]+")) {
	response.sendRedirect(ctx + "/care/caregiverList.jsp");
	return;
}
String back = ctx + "/care/requestSend.jsp?id=" + cgvId + "&err=";

int requestNo = 0, postNo = 0, editLink = 0;
try { requestNo = Integer.parseInt(request.getParameter("request_no")); } catch (Exception e) {}
try { postNo    = Integer.parseInt(request.getParameter("post_no")); } catch (Exception e) {}
try { editLink  = Integer.parseInt(request.getParameter("link_no")); } catch (Exception e) {}
boolean edit = "edit".equals(request.getParameter("mode"));      // 이미 보낸 돌봄 요청의 금액·메시지 고치기
if (edit) back = ctx + "/care/requestSend.jsp?id=" + cgvId + "&link_no=" + editLink + "&mode=edit&err=";
if (!edit && requestNo == 0) {
	response.sendRedirect(back + "req");
	return;
}

int offerPay = -1;
try { offerPay = Integer.parseInt(request.getParameter("offer_pay").trim()); } catch (Exception e) {}
if (offerPay < 0 || offerPay > 1000000 || offerPay % 10 != 0) {         // 요청서·공고와 같이 10원 단위
	response.sendRedirect(back + "pay");
	return;
}

String offerMsg = request.getParameter("offer_msg");
offerMsg = (offerMsg == null) ? "" : offerMsg.trim();
if (offerMsg.length() > 500) {
	response.sendRedirect(back + "msg");
	return;
}

if (edit) {
	MatchMgr emgr = new MatchMgr();
	if (editLink == 0 || !emgr.checkRequestEdit(editLink, memberId)) {      // 내가 보낸, 아직 수락되지 않은 돌봄 요청만
		response.sendRedirect(ctx + (editLink > 0 ? "/care/chat.jsp?link_no=" + editLink : "/care/chatList.jsp"));
		return;
	}
	String before = MatchMgr.offerVersion(emgr.getLink(editLink));
	emgr.updateRequestSend(editLink, memberId, offerPay, offerMsg);
	// Mgr 는 실패해도 예외를 밖으로 던지지 않으므로 제안 시각(버전)이 바뀌었는지 읽어서 본다
	CareLinkBean after = emgr.getLink(editLink);
	if (after == null || before.equals(MatchMgr.offerVersion(after))) {
		response.sendRedirect(back + "save");
		return;
	}
	response.sendRedirect(ctx + "/care/chat.jsp?link_no=" + editLink + "&msg=requestEdited");
	return;
}

// 보낼 수 있는지 확인 — 0 가능 / 1 받을 수 없는 돌보미·구직 공고 없음 / 2 내 모집 중 요청서 아님 / 3 이미 요청·끝난 사이 / 4 한도
MatchMgr mgr = new MatchMgr();
int ck = mgr.checkRequestSend(requestNo, postNo, cgvId, memberId);
if (ck != 0) {
	response.sendRedirect(back + (ck == 1 ? "post" : ck == 2 ? "req" : ck == 3 ? "dup" : "full"));
	return;
}

mgr.insertRequestSend(requestNo, cgvId, memberId, offerPay, offerMsg);

// Mgr 는 실패해도 예외를 밖으로 던지지 않으므로 정말 제안됨이 됐는지 읽어서 본다
int linkNo = new ChatMgr().getLinkNo(requestNo, cgvId);
CareLinkBean saved = (linkNo == 0) ? null : mgr.getLink(linkNo);
if (saved == null || !"OFFERED".equals(saved.getStatus())) {
	response.sendRedirect(back + "save");
	return;
}

response.sendRedirect(ctx + "/care/chat.jsp?link_no=" + linkNo + "&msg=requested");
%>
