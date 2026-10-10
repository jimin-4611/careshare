<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.time.LocalDate" %>
<%@ page import="careshare.care.CareLinkBean" %>
<%@ page import="careshare.care.ChatMgr" %>
<%@ page import="careshare.care.MatchMgr" %>
<%@ page import="careshare.common.MemberMgr" %>
<%
/* ════════════════════════════════════════════════════════════════
   작은 화면 처리 · 제안 보내기 / 제안 수정      담당 : 케어 ②
   기능 : MAT-07
   테이블 : care_link, chat_message, alarm
   ── 승인된 돌보미만 보낸다. 요청서당 1회, 하루 10건, 제한 등급 불가, 모집 중이고 제안 받기가 켜진 요청서만
      (확인은 MatchMgr.checkOffer 가 한다). 화면에서 한 검사를 여기서 한 번 더 한다.
   ── mode=edit 이면 이미 보낸 제안을 고친다 (MatchMgr.updateOffer). 요청서는 바뀌지 않는다.
   ── 처리를 마치면 대화방으로 돌아간다.
   ── 처리 파일이라 화면을 내보내지 않는다. 결과는 sendRedirect 로 알린다.
   ════════════════════════════════════════════════════════════════ */

request.setCharacterEncoding("UTF-8");
String ctx = request.getContextPath();

String memberId = (String) session.getAttribute("idKey");
if (memberId == null) {
	response.sendRedirect(ctx + "/member/login.jsp");
	return;
}
if (!"CAREGIVER".equals((String) session.getAttribute("typeKey"))) {
	response.sendRedirect(ctx + "/care/home.jsp");
	return;
}
String[] ap = new MemberMgr().getApprove(memberId, "CAREGIVER");
if (!"APPROVED".equals(ap[0])) {
	response.sendRedirect(ctx + "/index.jsp?approve=" + ap[0]);
	return;
}

int requestNo = 0;
int linkNo = 0;
try { requestNo = Integer.parseInt(request.getParameter("request_no")); } catch (Exception e) {}
try { linkNo = Integer.parseInt(request.getParameter("link_no")); } catch (Exception e) {}
boolean edit = "edit".equals(request.getParameter("mode"));

MatchMgr mgr = new MatchMgr();
if (edit) {
	if (linkNo == 0 || !mgr.checkOfferEdit(linkNo, memberId)) {                // 내가 보낸, 아직 수락되지 않은 제안만
		response.sendRedirect(ctx + (linkNo > 0 ? "/care/chat.jsp?link_no=" + linkNo : "/care/chatList.jsp"));
		return;
	}
	CareLinkBean cur = mgr.getLink(linkNo);
	requestNo = cur.getRequestNo();
}
if (requestNo == 0) {
	response.sendRedirect(ctx + "/care/requestList.jsp");
	return;
}
String back = ctx + "/care/offer.jsp?"
    + (edit ? "link_no=" + linkNo + "&mode=edit" : "request_no=" + requestNo + (linkNo > 0 ? "&link_no=" + linkNo : ""))
    + "&err=";

// 가능한 기간 — 시작일은 오늘 이후, 종료일은 필수이고 시작일보다 빠르면 안 된다
String offerStart = request.getParameter("offer_start");
String offerEnd   = request.getParameter("offer_end");
// 하루 돌봄 요청서에는 종료일을 시작일과 같게 고정한다 (화면에서 고치지 못하게 막아도 요청을 고쳐 보낼 수 있다)
careshare.care.CareRequestBean reqForDay = new careshare.care.RequestMgr().getRequest(requestNo);
if (reqForDay != null && "ONEDAY".equals(reqForDay.getCareType())) offerEnd = offerStart;
try {
	LocalDate sd = LocalDate.parse(offerStart);
	LocalDate ed = LocalDate.parse(offerEnd);
	if (sd.isBefore(LocalDate.now()) || ed.isBefore(sd)) throw new Exception();
	offerStart = sd.toString();
	offerEnd = ed.toString();
} catch (Exception e) {
	response.sendRedirect(back + "date");
	return;
}

// 시간당 금액 — 0 이면 협의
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
	String before = MatchMgr.offerVersion(mgr.getLink(linkNo));
	mgr.updateOffer(linkNo, memberId, offerStart, offerEnd, offerPay, offerMsg);
	// Mgr 는 실패해도 예외를 밖으로 던지지 않으므로 제안 시각(버전)이 바뀌었는지 읽어서 본다
	CareLinkBean after = mgr.getLink(linkNo);
	if (after == null || before.equals(MatchMgr.offerVersion(after))) {
		response.sendRedirect(back + "save");
		return;
	}
	response.sendRedirect(ctx + "/care/chat.jsp?link_no=" + linkNo + "&msg=offerEdited");
	return;
}

// 보낼 수 있는지 한 번 더 (요청서 상태·한도는 그 사이에 바뀔 수 있다)
if (mgr.checkOffer(requestNo, memberId) != 0) {
	response.sendRedirect(ctx + "/care/offer.jsp?request_no=" + requestNo + (linkNo > 0 ? "&link_no=" + linkNo : ""));   // 화면이 보낼 수 없는 이유를 보여 준다
	return;
}

mgr.insertOffer(requestNo, memberId, offerStart, offerEnd, offerPay, offerMsg);

// Mgr 는 실패해도 예외를 밖으로 던지지 않으므로 정말 제안됨이 됐는지 읽어서 본다
int newLink = new ChatMgr().getLinkNo(requestNo, memberId);
CareLinkBean saved = (newLink == 0) ? null : mgr.getLink(newLink);
if (saved == null || !"OFFERED".equals(saved.getStatus())) {
	response.sendRedirect(back + "save");
	return;
}

response.sendRedirect(ctx + "/care/chat.jsp?link_no=" + newLink + "&msg=offered");
%>
