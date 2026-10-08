<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="careshare.care.CaregiverBean" %>
<%@ page import="careshare.care.CaregiverMgr" %>
<%@ page import="careshare.care.ChatMgr" %>
<%@ page import="careshare.care.MatchMgr" %>
<%
/* ════════════════════════════════════════════════════════════════
   화면 6-2 처리 · 문의하기(연결 만들기)      담당 : 케어 ②
   기능 : MAT-06
   테이블 : care_link, chat_message
   ── 요청서와 돌보미 한 쌍의 연결은 하나만 생긴다. 이미 있으면 그 대화방으로 보낸다.
   ── 한 요청서의 진행 중 연결은 최대 5개(신뢰 등급이 주의이면 3개)다.
   ── 돌보미가 보호자에게 먼저 문의하는 길도 여기다 (mode=cgv&request_no=요청서번호, 요청 목록의 "문의하기").
      ChatMgr.checkCaregiverInquiry 가 승인·활동 중인 돌보미인지, 제안 받기가 켜진 모집 중 요청서인지, 연결 한도를 넘지 않았는지 본다.
      문의에는 하루 한도가 없다. 연결을 만들면 보호자에게 알림이 가고, 보호자가 대화방에서 답하면 이어진다.
   ── 돌보미는 보호자의 상위라 돌보미도 문의할 수 있다. 회원 유형은 보지 않고,
      "본인의 모집 중 요청서인가"(checkInquiry)가 진짜 방어다. 자기 자신에게는 문의하지 못한다.
   ════════════════════════════════════════════════════════════════ */

request.setCharacterEncoding("UTF-8");
String ctx = request.getContextPath();

String memberId = (String) session.getAttribute("idKey");
if (memberId == null) {
	/* 이 파일은 폼(POST)으로 받은 값으로 일하므로 로그인 뒤에는 돌보미 프로필로 돌아간다 (MEM-04).
	   아이디는 글자·숫자·밑줄일 때만 붙인다 */
	String bid = request.getParameter("id");
	String bno = request.getParameter("request_no");           // 고른 요청서도 그대로 이어지게 한다 (숫자만)
	String back = "/care/home.jsp";
	if (bid != null && bid.matches("[A-Za-z0-9_]+")) {
		back = "/care/caregiverProfile.jsp?id=" + bid + ((bno != null && bno.matches("[0-9]+")) ? "&request_no=" + bno : "");
	}
	response.sendRedirect(ctx + "/member/login.jsp?url=" + java.net.URLEncoder.encode(back, "UTF-8"));
	return;
}

/* 돌보미 → 보호자 문의 : 요청 목록의 "문의하기" 가 mode=cgv 로 보낸다. 결과 이유는 요청 목록으로 돌려 보내 토스트로 알린다 (inq=코드) */
if ("cgv".equals(request.getParameter("mode"))) {
	int rno = 0;
	try { rno = Integer.parseInt(request.getParameter("request_no")); } catch (Exception e) {}
	String listUrl = ctx + "/care/requestList.jsp";
	if (rno == 0 || !"CAREGIVER".equals((String) session.getAttribute("typeKey"))) {
		response.sendRedirect(listUrl + "?inq=4");
		return;
	}
	ChatMgr cm = new ChatMgr();
	int ck = cm.checkCaregiverInquiry(rno, memberId);          // 0 가능 / 1 문의 받을 수 없는 요청서 / 2 이미 연결 있음 / 4 자격 없음 / 5 한도
	if (ck == 2) {                                              // 이미 이어진 사이면 그 대화방으로 간다
		int ex = cm.getLinkNo(rno, memberId);
		if (ex != 0 && cm.isMember(ex, memberId)) { response.sendRedirect(ctx + "/care/chat.jsp?link_no=" + ex); return; }
	}
	if (ck != 0) {
		response.sendRedirect(listUrl + "?inq=" + ck);
		return;
	}
	cm.insertLink(rno, memberId, "CAREGIVER");                  // (요청서, 돌보미) 한 쌍은 한 줄만 생긴다 — 두 번 눌러도 하나다
	int ln = cm.getLinkNo(rno, memberId);
	if (ln == 0) {
		response.sendRedirect(listUrl + "?inq=3");
		return;
	}
	careshare.care.CareRequestBean rq = new careshare.care.RequestMgr().getRequest(rno);
	if (rq != null) {                                           // 보호자에게 알린다 (첫 글이 없어도 알 수 있게)
		careshare.common.AlarmBean al = new careshare.common.AlarmBean();
		al.setMemberId(rq.getMemberId());
		al.setAlarmKind("MATCH");
		al.setContent("내 요청서(#" + rno + ")에 돌보미가 문의했습니다. 대화방에서 확인해 주세요.");
		al.setLinkUrl("/care/chat.jsp?link_no=" + ln);
		new careshare.common.AlarmMgr().insertAlarm(al);
	}
	response.sendRedirect(ctx + "/care/chat.jsp?link_no=" + ln);
	return;
}

String cgvId = request.getParameter("id");
int requestNo = 0;
try { requestNo = Integer.parseInt(request.getParameter("request_no")); } catch (Exception e) {}
if (cgvId == null || "".equals(cgvId) || requestNo == 0) {
	response.sendRedirect(ctx + "/care/home.jsp");
	return;
}
String profile = ctx + "/care/caregiverProfile.jsp?id=" + java.net.URLEncoder.encode(cgvId, "UTF-8");

if (cgvId.equals(memberId)) {                                // 자기 프로필에 자기가 문의하는 것 방지
	response.sendRedirect(ctx + "/care/caregiverMypage.jsp");
	return;
}

// 문의를 받을 수 있는 돌보미인지 — 승인되고 활동 중이며, 탈퇴·정지·제한 등급이 아니어야 한다
CaregiverMgr cMgr = new CaregiverMgr();
if (!cMgr.isInquirable(cgvId)) {
	response.sendRedirect(profile + "&err=ask4");
	return;
}

ChatMgr mgr = new ChatMgr();
String content = request.getParameter("content");
content = (content == null) ? "" : content.trim();

// 이미 이어진 사이면 새로 만들지 않고 그 대화방으로 간다
int linkNo = mgr.getLinkNo(requestNo, cgvId);
if (linkNo != 0) {
	/* 대화방이 이미 있으면 그 방의 당사자(요청서를 쓴 보호자·그 돌보미)만 들어올 수 있다.
	   이걸 안 보면 아무 회원이나 주소를 만들어 남의 대화방에 메시지를 넣을 수 있다 */
	if (!mgr.isMember(linkNo, memberId)) {
		response.sendRedirect(ctx + "/care/chatList.jsp");
		return;
	}
	if (content.length() > 0) {
		String bad = mgr.checkSend(linkNo, memberId, content);     // 종료된 대화 · 500자 · 안내 글머리 흉내 · 확정 전 연락처
		if (bad != null) {
			response.sendRedirect(ctx + "/care/chat.jsp?link_no=" + linkNo + "&err=" + bad);
			return;
		}
	}
} else {
	int ck = mgr.checkInquiry(requestNo, memberId);          // 0 가능 / 1 내 요청서 아님·모집 중 아님 / 2 한도 초과
	if (ck != 0) {
		response.sendRedirect(profile + "&err=ask" + ck);
		return;
	}
	/* 새 대화방의 첫 글도 같은 검사를 한다. 대화방을 만들기 전에 봐서, 막힌 글 때문에 빈 대화방이 남지 않게 한다 */
	if (content.length() > 0) {
		String bad = ChatMgr.checkText(content, false);            // 새 대화방은 아직 확정 전이다
		if (bad != null) {
			response.sendRedirect(profile + "&err=text" + bad);
			return;
		}
	}
	mgr.insertLink(requestNo, cgvId, "USER");
	linkNo = mgr.getLinkNo(requestNo, cgvId);
	if (linkNo == 0) {                                       // 저장이 안 됐다
		response.sendRedirect(profile + "&err=ask3");
		return;
	}
}

// 처음 남길 말이 있으면 첫 메시지로 저장한다
if (content.length() > 0) {
	mgr.insertMessage(linkNo, memberId, content);
}

response.sendRedirect(ctx + "/care/chat.jsp?link_no=" + linkNo);
%>
