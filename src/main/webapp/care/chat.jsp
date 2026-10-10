<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.care.*" %>
<%@ page import="careshare.common.*" %>
<%!
	static String h(String v) {
		if (v == null) return "";
		return v.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;");
	}
	/* 자바스크립트 문자열에 넣을 값 */
	static String js(String v) {
		if (v == null) return "";
		/* 스크립트 안에 문자열로 넣을 값 — "</script>" 를 넣어 스크립트를 끊지 못하게 <, >, & 도 유니코드 기호로 바꾼다 */
		return v.replace("\\", "\\\\").replace("'", "\\'").replace("\"", "\\\"").replace("\n", "\\n").replace("\r", "")
		        .replace("<", "\\u003c").replace(">", "\\u003e").replace("&", "\\u0026")
		        .replace(String.valueOf((char) 0x2028), "\\u2028").replace(String.valueOf((char) 0x2029), "\\u2029");
	}
	/* 제안·요청 안내 메시지를 { 제목, 본문 } 으로 나눈다. 안내 메시지가 아니면 null.
	   "[제안] 수정됨 · 기간 · 금액" 은 제목 "제안 수정됨", 본문 "기간 · 금액" 이 된다 */
	static String[] markNote(String c) {
		if (c == null) return null;
		String kind;
		if (c.startsWith("[제안]")) kind = "제안";
		else if (c.startsWith("[돌봄 요청]")) kind = "돌봄 요청";
		else return null;
		String body = c.substring(c.indexOf(']') + 1).trim();
		if (body.startsWith("수정됨")) {
			kind += " 수정됨";
			body = body.substring(3).trim();
			if (body.startsWith("·")) body = body.substring(1).trim();
		}
		return new String[] { kind, body };
	}
	/* 말풍선 안쪽. 첨부가 있으면 그림(미리보기, 누르면 크게) 또는 파일 카드(누르면 내려받기), 없으면 글 */
	static String bubHtml(ChatMessageBean m, String ctx) {
		if (m.getFileNo() <= 0) return h(m.getContent());
		String url = ctx + "/care/chatFile?file_no=" + m.getFileNo();
		if (m.isImage()) return "<a href=\"" + url + "\" target=\"_blank\" rel=\"noopener\"><img class=\"fimg\" src=\"" + url + "\" alt=\"" + h(m.getFileName()) + "\"></a>";
		return "<a class=\"fcard\" href=\"" + url + "&dl=1\"><span class=\"fic\">\uD83D\uDCCE</span><span class=\"ftx\"><b>" + h(m.getFileName()) + "</b><small>" + fileSize(m.getFileSize()) + "</small></span></a>";
	}
	static String fileSize(int b) {
		return b >= 1048576 ? String.format("%.1fMB", b / 1048576.0) : b >= 1024 ? (b / 1024) + "KB" : b + "B";
	}
	static String dayLabel(String d) {            // 2026-09-29 → 2026년 9월 29일
		try {
			String[] p = d.split("-");
			return Integer.parseInt(p[0]) + "년 " + Integer.parseInt(p[1]) + "월 " + Integer.parseInt(p[2]) + "일";
		} catch (Exception e) { return d; }
	}
%>
<%
/* ════════════════════════════════════════════════════════════════
   화면 7 · 대화방      담당 : 케어 ②
   기능 : MAT-06, MAT-09, MAT-10, MAT-16
   테이블 : care_link, chat_message
   ── 연결 1개 = 요청서 1개 + 돌보미 1명. 문의로 시작하든 제안으로 시작하든 같은 행을 쓴다.
   ── 보호자와 돌보미만 들어온다. 대화방 목록은 "매칭 대화방"(chatList.jsp) 에서 본다.
   ── 메시지는 새로고침 없이 보내고(chatSend.jsp) 1.5초마다 새 메시지와 읽음 표시를 확인한다(chatPoll.jsp).
   ── 상대 이름은 확정되기 전(취소된 뒤 포함)에는 가려서 보이고, 종료된 대화에는 메시지를 보낼 수 없다.
   ════════════════════════════════════════════════════════════════ */

request.setAttribute("menu",  "chat");
request.setAttribute("title", "대화방");

String myId = (String) session.getAttribute("idKey");
if (myId == null) {
	response.sendRedirect(request.getContextPath() + "/member/login.jsp");
	return;
}
int linkNo = 0;
try { linkNo = Integer.parseInt(request.getParameter("link_no")); } catch (Exception e2) {}

ChatMgr mgr = new ChatMgr();
MatchMgr mm = new MatchMgr();
CareLinkBean link = mgr.getLink(linkNo, myId);
if (link == null || !mgr.isMember(linkNo, myId)) {
	response.sendRedirect(request.getContextPath() + "/care/chatList.jsp");
	return;
}

// 상대가 보낸 메시지를 읽음 처리하고 대화 불러오기
mgr.readAll(linkNo, myId);
Vector<ChatMessageBean> msgs = mgr.listMessage(linkNo);
Vector<Integer> unreadMine = mgr.listUnreadMine(linkNo, myId);       // 내가 보낸 것 중 상대가 아직 안 읽은 것

// 본인 역할(이 연결에서) · 상대 이름 · 상태
boolean isCaregiver = myId.equals(link.getCaregiverId());
boolean reviewed = link.getRating() > 0;
boolean ended = MatchMgr.isEnded(link.getStatus(), link.getRequestStatus(), reviewed);
boolean disclosed = MatchMgr.isDisclosed(link.getStatus(), link.getRequestStatus());
String partnerName = link.getCaregiverName();                          // 확정 전이면 이미 가려져 있다
String partnerLabel = (partnerName == null ? "" : partnerName) + (isCaregiver ? " 보호자" : " 돌보미");
String partnerInitial = (partnerName != null && partnerName.length() > 0) ? partnerName.substring(0, 1) : "상";
String statusLabel = MatchMgr.statusLabel(link.getStatus(), link.getRequestStatus(), reviewed);
String listUrl = request.getContextPath() + "/care/chatList.jsp?role=" + (isCaregiver ? "CARE" : "GUARD");

// 제안 관련 (OFFERED 일 때만)
boolean offered = "OFFERED".equals(link.getStatus()) && !ended;
boolean iAmReceiver = false, caregiverSent = true;
if (offered) {
	iAmReceiver = mm.isOfferReceiver(linkNo, myId);
	caregiverSent = link.getCaregiverId().equals(mm.getOfferer(linkNo));
}
String kindWord = caregiverSent ? "제안" : "돌봄 요청";
String ver = MatchMgr.offerVersion(link);

// 돌보미의 "제안 보내기" 버튼 — 문의 중인 연결에서만, 제안 규칙(요청서당 1회·하루 10건·연결 한도 등)을 통과할 때만
int offerChk = -1;
if (isCaregiver && "CHAT".equals(link.getStatus()) && !ended) offerChk = mm.checkOffer(link.getRequestNo(), myId);
String offerWhy = null;                      // 제안을 보낼 수 없는 이유의 문구 이름 (문구는 DB 에 있다)
if      (offerChk == 1) offerWhy = "care.chat.why.closed";
else if (offerChk == 2) offerWhy = "care.chat.why.done";
else if (offerChk == 3) offerWhy = "care.chat.why.limit";
else if (offerChk == 4) offerWhy = "care.chat.why.status";
else if (offerChk == 5) offerWhy = "care.chat.why.full";
boolean canEditOffer = offered && !iAmReceiver && caregiverSent && isCaregiver;     // 보낸 돌보미만 고칠 수 있다
boolean canEditRequest = offered && !iAmReceiver && !caregiverSent && !isCaregiver; // 돌봄 요청은 보낸 보호자만 고칠 수 있다

// 신고 (CMU-15) — 매칭 상세와 같은 규칙이다. 신고 대상은 이 연결의 돌보미라서 요청서를 쓴 보호자 쪽만 할 수 있다
boolean canReport = !isCaregiver;
boolean reported = canReport && new careshare.community.ReportMgr().isReported("LINK", linkNo, myId);

String ctx = request.getContextPath();
%>
<% PageText pageTxt = new PageText("care/chat", "ADMIN".equals(session.getAttribute("typeKey"))); %>
<%@ include file="/inc/top.jsp" %>
<% boolean chatEmbed = "1".equals(request.getParameter("embed")); %>   <%-- 1 이면 다른 화면 위의 겹창(iframe)으로 열린 것 : 머리말·꼬리말을 숨기고 창에 꽉 채운다 --%>

<style>
main{width:900px;margin:0 auto;padding:26px 0 60px}
<%= chatEmbed ? "html,body{background:#fff;overflow:hidden}header,footer{display:none!important}.page{min-width:0}main{width:auto;padding:0}"
  + ".room-main{height:100vh!important;border:0!important;border-radius:0!important;box-shadow:none!important}.rm-head .back,.rm-head .av,.rm-head b{display:none!important}"
  + ".rm-head{flex-wrap:wrap;padding:10px 12px;gap:8px}.rm-head .st{flex-wrap:wrap;gap:6px}.rm-sub{padding:9px 12px;font-size:12px}.msgs{padding:12px}.msg{max-width:84%}"
  + ".pin{margin:0 10px 6px;padding:8px 10px;gap:8px;flex-wrap:wrap}.tools{padding:8px 10px 0}.warn-line{padding:4px 12px 0}.typing{padding:0 12px}.send{padding:8px 10px 10px;gap:6px}.send .cnt{min-width:52px}"
  + "div[style*='width:900px']{width:auto!important;margin:10px 16px 0!important}" : "" %>
.room-main{background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);
  display:flex;flex-direction:column;height:680px;box-shadow:0 5px 18px rgba(35,66,61,.035)}
.rm-head{padding:14px 20px;border-bottom:1px solid var(--line);display:flex;align-items:center;gap:11px}
.rm-head .back{flex:none}
.rm-head .av{width:36px;height:36px;border-radius:50%;background:#dcf2ed;color:#237f72;display:grid;place-items:center;font-weight:800;font-size:13px;flex:none}
.rm-head b{font-size:16px}
.rm-head .st{margin-left:auto;display:flex;gap:8px;align-items:center}
.rm-sub{padding:11px 20px;background:var(--bg);font-size:13px;color:var(--sub);border-bottom:1px solid var(--line)}
.rm-sub b{color:var(--text)}
.msgs{flex:1;overflow-y:auto;overscroll-behavior:contain;padding:20px;display:flex;flex-direction:column;gap:12px}
.msg{max-width:72%;display:flex;align-items:flex-end;gap:6px}
.msg .bub{padding:11px 15px;border-radius:16px;font-size:14px;line-height:1.65;white-space:pre-wrap;word-break:break-word}
.msg .bub .fimg{display:block;max-width:100%;max-height:220px;border-radius:10px;background:#fff}
.msg .bub:has(.fimg){padding:5px}
.msg .bub .fcard{display:flex;align-items:center;gap:10px;color:inherit;text-decoration:none;min-width:150px}
.msg .bub .fcard .fic{font-size:22px;line-height:1}
.msg .bub .fcard .ftx{display:flex;flex-direction:column;min-width:0}
.msg .bub .fcard .ftx b{font-size:13.5px;word-break:break-all;text-decoration:underline}
.msg .bub .fcard .ftx small{font-size:11.5px;opacity:.75}
.send .attach{flex:none;width:46px;height:46px;padding:0;display:grid;place-items:center}
.msg .meta{display:flex;flex-direction:column;align-items:flex-end;gap:1px;flex:none}
.msg .tm{font-size:11px;color:#9ba7a4}
.msg .rd{font-size:11px;font-weight:800;color:var(--mint-dark);line-height:1}
.msg.me{align-self:flex-end}
.msg.me .bub{background:var(--mint);color:#fff;border-bottom-right-radius:5px}
.msg.you{align-self:flex-start}
.msg.you .meta{align-items:flex-start}
.msg.you .bub{background:#f0f4f3;color:var(--text);border-bottom-left-radius:5px}
.sys{align-self:center;font-size:12px;color:#8a9694;background:var(--bg);padding:7px 14px;border-radius:var(--r-pill)}
.note{align-self:stretch;margin:6px 0}
.note .ln{display:flex;align-items:center;gap:10px;color:var(--mint-dark);font-size:12px;font-weight:700}
.note .ln:before,.note .ln:after{content:"";flex:1;height:1px;background:#9fd6cb}
.note .tx{text-align:center;padding:9px 12px;color:#44544f;font-size:13px;line-height:1.65;white-space:pre-wrap;word-break:break-word}
.note .end{height:1px;background:#9fd6cb}
.pin{flex:none;margin:0 16px 8px;border:1px solid #bfe4dc;background:var(--mint-soft);border-radius:12px;padding:10px 14px;display:flex;align-items:center;gap:14px}
.pin .l{flex:1;min-width:0}
.pin h4{margin:0 0 3px;font-size:13px;color:var(--mint-dark);display:flex;gap:8px;align-items:baseline;flex-wrap:wrap}
.pin h4 span{font-size:12px;font-weight:400}
.pin .d{font-size:13px}
.pin .d b{font-weight:700}
.pin .m{font-size:12px;color:#5b6b68;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;margin-top:2px}
.pin .ob{flex:none;display:flex;flex-direction:column;gap:6px}
.tools{padding:10px 16px 0;display:flex;align-items:center;gap:10px}
.tools small{font-size:12px;color:#9ba7a4}
.send{padding:12px 16px 14px;display:flex;gap:10px}
.send input{flex:1;height:46px;border:1px solid #dce9e5;border-radius:var(--r-sm);padding:0 14px;outline:0}
.send input:focus{border-color:var(--mint)}
.send .btn{height:46px}
.send .cnt{flex:none;align-self:center;min-width:64px;text-align:right;font-size:12px;color:#9ba7a4;font-variant-numeric:tabular-nums}
.send .cnt.full{color:var(--danger);font-weight:700}
.warn-line{font-size:12px;color:#b5613a;padding:6px 20px 0}
.typing{height:20px;padding:0 20px;font-size:12px;color:var(--sub);display:flex;align-items:center;gap:7px;visibility:hidden}
.typing.on{visibility:visible}
.typing .dots span{display:inline-block;width:5px;height:5px;margin-right:2px;border-radius:50%;background:var(--mint);animation:tpBlink 1.2s infinite both}
.typing .dots span:nth-child(2){animation-delay:.2s}
.typing .dots span:nth-child(3){animation-delay:.4s}
@keyframes tpBlink{0%,80%,100%{opacity:.25}40%{opacity:1}}
.modal-dim{position:fixed;top:0;left:0;width:100%;height:100%;background:rgba(0,0,0,0.5);display:none;place-items:center;z-index:999}
.modal-box{background:#fff;border-radius:var(--r-md);width:400px;padding:26px 26px 22px;box-shadow:0 10px 25px rgba(0,0,0,0.15)}
.modal-box h3{margin:0 0 10px;font-size:17px}
.modal-box p{margin:0 0 20px;font-size:14px;color:var(--sub);line-height:1.6}
.modal-box .yn{display:flex;justify-content:flex-end;gap:8px}
</style>

<%
   /* 처리 파일(matchProc · chatProc · offerProc)이 돌려보낸 결과 안내 */
   String flash = request.getParameter("msg");
   String ferr  = request.getParameter("err");
   String flashTx = null;
   boolean flashBad = false;
   if      ("rejected".equals(flash))    flashTx = "거절했습니다.";
   else if ("ended".equals(flash))       flashTx = "대화를 종료했습니다. 수락 전이라 신뢰 등급에는 영향이 없습니다.";
   else if ("offered".equals(flash))     flashTx = "제안을 보냈습니다. 보호자가 수락하면 매칭이 확정됩니다.";
   else if ("offerEdited".equals(flash)) flashTx = "제안을 수정했습니다. 보호자에게 바뀐 내용이 보입니다.";
   else if ("requestEdited".equals(flash)) flashTx = "돌봄 요청을 수정했습니다. 돌보미에게 바뀐 내용이 보입니다.";
   else if ("requested".equals(flash))   flashTx = "돌봄 요청을 보냈습니다. 돌보미가 수락하면 매칭이 확정됩니다.";
   else if ("accept".equals(ferr))       { flashTx = "수락하지 못했습니다. 받은 쪽만, 제안 중인 건만 수락할 수 있습니다."; flashBad = true; }
   else if ("cgv".equals(ferr))          { flashTx = "매칭을 확정할 돌보미가 지금 쉬는 중이거나 승인·이용 상태가 정상이 아니라 수락할 수 없습니다. 돌보미가 활동 중이 된 뒤에 다시 수락해 주세요."; flashBad = true; }
   else if ("changed".equals(ferr))      { flashTx = "그 사이 제안이 수정되었습니다. 바뀐 내용을 확인한 뒤 다시 수락해 주세요."; flashBad = true; }
   else if ("end".equals(ferr))          { flashTx = "종료하지 못했습니다. 이미 수락되었거나 종료된 대화일 수 있습니다. 수락된 뒤에는 매칭 상세에서 취소할 수 있습니다."; flashBad = true; }
   else if ("reject".equals(ferr))       { flashTx = "거절하지 못했습니다. 받은 쪽만, 제안 중인 건만 거절할 수 있습니다."; flashBad = true; }
   else if ("ended".equals(ferr))        { flashTx = "종료된 대화에는 메시지를 보낼 수 없습니다."; flashBad = true; }
   else if ("long".equals(ferr))         { flashTx = "메시지는 500자까지 보낼 수 있습니다."; flashBad = true; }
   else if ("marker".equals(ferr))       { flashTx = "\"[제안]\" 이나 \"[돌봄 요청]\" 으로 시작하는 메시지는 보낼 수 없습니다."; flashBad = true; }
   else if ("contact".equals(ferr))      { flashTx = "매칭 확정 전에는 연락처나 개인 연락 수단을 보낼 수 없습니다."; flashBad = true; }
   if (flashTx != null) {
%>
<div style="width:900px;margin:20px auto 0">
  <div class="notice-line" style="margin-bottom:0<%= flashBad ? ";background:#fff;border:1px solid var(--danger);color:var(--danger)" : "" %>"><%=flashTx%></div>
</div>
<% } %>

<main>
  <div class="room-main">
    <div class="rm-head">
      <a class="btn btn-ghost btn-sm back" href="<%=listUrl%>">‹ 대화방 목록</a>
<%  if (!isCaregiver) { /* 보호자가 보는 상대는 돌보미라 프로필로 갈 수 있다 (돌보미가 보는 보호자는 프로필이 없다) */ %>
      <a href="<%=ctx%>/care/caregiverProfile.jsp?id=<%=h(link.getCaregiverId())%>" title="돌보미 프로필 보기" style="display:contents;color:inherit;text-decoration:none">
        <span class="av"><%=h(partnerInitial)%></span>
        <b><%=h(partnerLabel)%></b>
      </a>
<%  } else { %>
      <span class="av"><%=h(partnerInitial)%></span>
      <b><%=h(partnerLabel)%></b>
<%  } %>
      <span class="st">
        <span class="badge <%= ended ? "b-gray" : "ACCEPTED".equals(link.getStatus()) ? "b-mint" : "b-yellow" %>"><%=statusLabel%></span>
<%    if (canReport) {
        if (reported) { %>
        <button type="button" class="btn btn-ghost btn-sm" disabled>신고 완료</button>
<%      } else { %>
        <a class="btn btn-ghost btn-sm" href="<%=ctx%>/community/report.jsp?type=LINK&no=<%=linkNo%>">신고</a>
<%      }
    } %>
        <a class="btn btn-ghost btn-sm" href="<%=ctx%>/care/matchDetail.jsp?link_no=<%=linkNo%>">상세 보기</a>
      </span>
    </div>

    <div class="rm-sub">
      <%= disclosed ? pageTxt.text("care.chat.sub.open") : pageTxt.text("care.chat.sub.closed") %>
    </div>

    <div class="msgs" id="msgs">
<%
  String lastDate = "";
  for (ChatMessageBean m : msgs) {
      boolean isMe = m.getSenderId().equals(myId);
      String reg = m.getRegDate();                       // 예 : 2026-09-29 10:43:26.0
      String curDate = (reg != null && reg.length() >= 10) ? reg.substring(0, 10) : "";
      if (!"".equals(curDate) && !curDate.equals(lastDate)) {      // 날짜가 바뀌면 구분선
          lastDate = curDate;
%>
      <div class="sys" data-date="<%=curDate%>"><%=dayLabel(curDate)%></div>
<%    }
      String timeStr = (reg != null && reg.length() >= 16) ? reg.substring(11, 16) : "";
      boolean unreadOne = isMe && unreadMine.contains(Integer.valueOf(m.getMsgNo()));
      String[] note = markNote(m.getContent());
      if (note != null) {                                  // 제안·요청 안내는 말풍선이 아니라 위아래 구분선으로 보여 준다
%>
      <div class="note" data-no="<%=m.getMsgNo()%>">
        <div class="ln"><%=h(note[0])%> · <%= isMe ? "나" : h(partnerLabel) %> · <%=timeStr%></div>
        <div class="tx"><%=h(note[1])%></div>
        <div class="end"></div>
      </div>
<%    continue;
      }
%>
      <div class="msg <%=isMe ? "me" : "you"%>" data-no="<%=m.getMsgNo()%>">
<%    if (isMe) { %>
        <span class="meta"><% if (unreadOne) { %><span class="rd">1</span><% } %><span class="tm"><%=timeStr%></span></span>
        <div class="bub"><%=bubHtml(m, ctx)%></div>
<%    } else { %>
        <div class="bub"><%=bubHtml(m, ctx)%></div>
        <span class="meta"><span class="tm"><%=timeStr%></span></span>
<%    } %>
      </div>
<%  } %>

    </div>

<%-- 지금 오간 제안은 입력창 바로 위에 고정한다. 항상 가장 최근 제안만 보여 준다 --%>
<%  if (offered) { %>
    <div class="pin">
      <div class="l">
        <h4><%= iAmReceiver ? (caregiverSent ? pageTxt.text("care.chat.pin.recv.offer") : pageTxt.text("care.chat.pin.recv.request"))
                            : (caregiverSent ? pageTxt.text("care.chat.pin.send.offer") : pageTxt.text("care.chat.pin.send.request")) %>
          <% if (!iAmReceiver) { %><span><%= pageTxt.text("care.chat.pin.waiting") %></span><% } %></h4>
        <div class="d"><b><%=link.getOfferStart()%><%= link.getOfferEnd() == null ? " 부터" : " ~ " + link.getOfferEnd() %></b>
          · 시간당 <b><%= link.getOfferPay() > 0 ? String.format("%,d", link.getOfferPay()) + "원" : "금액 협의" %></b></div>
<%    if (link.getOfferMsg() != null && !"".equals(link.getOfferMsg())) { %>
        <div class="m" title="<%=h(link.getOfferMsg())%>"><%=h(link.getOfferMsg().replace("\n", " "))%></div>
<%    } %>
      </div>
<%    if (iAmReceiver) { %>
      <div class="ob">
        <button type="button" class="btn btn-primary btn-sm" onclick="askYn('accept')">수락하기</button>
        <button type="button" class="btn btn-ghost btn-sm" onclick="askYn('reject')">거절</button>
      </div>
<%    } else { %>
      <div class="ob">
<%      if (canEditOffer) { %>
        <a class="btn btn-ghost btn-sm" href="<%=ctx%>/care/offer.jsp?link_no=<%=linkNo%>&mode=edit">제안 수정</a>
<%      } %>
<%      if (canEditRequest) { %>
        <a class="btn btn-ghost btn-sm" href="<%=ctx%>/care/requestSend.jsp?id=<%=h(link.getCaregiverId())%>&link_no=<%=linkNo%>&mode=edit">요청 수정</a>
<%      } %>
        <button type="button" class="btn btn-ghost btn-sm" onclick="askYn('withdraw')"><%= caregiverSent ? "제안 철회" : "요청 철회" %></button>
      </div>
<%    } %>
    </div>
<%  } %>

<%  if (offerChk >= 0) { %>
    <div class="tools">
<%    if (offerChk == 0) { %>
      <a class="btn btn-primary btn-sm" href="<%=ctx%>/care/offer.jsp?request_no=<%=link.getRequestNo()%>&link_no=<%=linkNo%>">제안 보내기</a>
      <small><%= pageTxt.text("care.chat.tools.offer") %></small>
<%    } else { %>
      <button type="button" class="btn btn-ghost btn-sm" disabled>제안 보내기</button>
      <small><%= pageTxt.text(offerWhy) %></small>
<%    } %>
    </div>
<%  } %>

<%  if ("CHAT".equals(link.getStatus()) && !ended) { %>
    <div class="tools">
      <button type="button" class="btn btn-ghost btn-sm" onclick="askYn('end')">문의 종료</button>
      <small>수락 전에는 언제든 끝낼 수 있고, 신뢰 등급에는 영향이 없습니다.</small>
    </div>
<%  } %>

<%  if (ended) { %>
    <div class="warn-line" style="color:var(--sub);font-weight:700;"><%= pageTxt.text("care.chat.warn.ended") %></div>
<%  } else if (!disclosed) { %>
    <div class="warn-line"><%= pageTxt.text("care.chat.warn.contact") %></div>
<%  } %>

<%  if (!ended) { %>
    <div class="typing" id="typing" aria-live="polite"><span class="dots"><span></span><span></span><span></span></span><span id="typingText"></span></div>
<%  } %>
    <form class="send" id="chatForm" method="post" action="<%=ctx%>/care/chatProc.jsp">
      <input type="hidden" name="link_no" value="<%=linkNo%>">
<%  if (!ended) { %>
      <button type="button" class="btn btn-ghost attach" id="attachBtn" title="파일 첨부 (그림·PDF·문서, 5MB까지)" aria-label="파일 첨부">
        <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21.4 11.1l-8.5 8.5a5.5 5.5 0 0 1-7.8-7.8l8.5-8.5a3.7 3.7 0 0 1 5.2 5.2l-8.5 8.5a1.8 1.8 0 0 1-2.6-2.6l7.8-7.8"/></svg>
      </button>
      <input type="file" id="chatFile" hidden accept=".jpg,.jpeg,.png,.gif,.webp,.pdf,.doc,.docx,.hwp,.hwpx,.xls,.xlsx,.ppt,.pptx,.txt">
<%  } %>
      <input type="text" name="content" id="chatInput" placeholder="<%= ended ? "종료된 대화입니다" : "메시지를 입력하세요" %>" autocomplete="off" <%= ended ? "disabled" : "" %>>
      <span class="cnt" id="chatCnt" aria-live="polite"><%= ended ? "" : "0 / " + careshare.care.ChatMgr.MAX_LEN %></span>
      <button type="submit" id="sendBtn" class="btn btn-primary" <%= ended ? "disabled" : "" %>>보내기</button>
    </form>
  </div>
</main>

<%-- 수락·거절 확인 팝업 : 하단에 예 / 아니오 --%>
<div class="modal-dim" id="ynModal">
  <div class="modal-box">
    <h3 id="ynTitle"></h3>
    <p id="ynText"></p>
    <div class="yn">
      <button type="button" class="btn btn-ghost" onclick="closeYn()">아니오</button>
      <button type="button" class="btn btn-primary" onclick="doYn()">예</button>
    </div>
  </div>
</div>
<form id="actForm" method="post" action="<%=ctx%>/care/matchProc.jsp" style="display:none">
  <input type="hidden" name="link_no" value="<%=linkNo%>">
  <input type="hidden" name="ver" value="<%=h(ver)%>">
  <input type="hidden" name="act" id="actVal" value="">
</form>

<script>
var BASE = '<%=js(ctx)%>';
var LINK = <%=linkNo%>;
var ME = '<%=js(myId)%>';
var PARTNER = '<%=js(partnerLabel)%>';
var ENDED = <%=ended%>;
var DISCLOSED = <%=disclosed%>;
var KIND = '<%=js(kindWord)%>';
var RECV = <%=iAmReceiver%>;              // 이 연결에서 제안·요청을 받은 쪽인지
var STATE = '<%=js(link.getStatus() + "|" + link.getRequestStatus() + "|" + ver)%>';
var lastMsgNo = <%= msgs.size() > 0 ? msgs.get(msgs.size() - 1).getMsgNo() : 0 %>;
var lastDate = '<%=lastDate%>';
var box = document.getElementById('msgs');
var input = document.getElementById('chatInput');
var form = document.getElementById('chatForm');
var cnt = document.getElementById('chatCnt');
var MAX_LEN = <%= careshare.care.ChatMgr.MAX_LEN %>;

/* 글자 수 — 한글·영문·이모지 모두 한 글자, 줄바꿈 한 번도 한 글자 (서버 ChatMgr.textLength 와 같다) */
function charLen(s) { return Array.from(s.replace(/\r\n/g, '\n')).length; }
/* 한도를 넘는 글(붙여넣기 포함)은 500자에서 자르고, 입력창 옆에 글자 수를 보여 준다 */
function updateCount() {
  if (!input || !cnt) return;
  var chars = Array.from(input.value);
  if (chars.length > MAX_LEN) { chars.length = MAX_LEN; input.value = chars.join(''); }
  var n = chars.length;
  cnt.textContent = n + ' / ' + MAX_LEN;
  cnt.className = 'cnt' + (n >= MAX_LEN ? ' full' : '');
}
if (input && cnt) { input.addEventListener('input', updateCount); updateCount(); }

/* "입력 중" — 내가 글을 치면 2초마다 서버에 알리고(내용은 보내지 않는다), 상대가 치고 있으면 입력칸 위에 보여 준다 */
var typeAt = 0, typeOn = false;
var tpEl = document.getElementById('typing'), tpTx = document.getElementById('typingText');
if (tpTx) tpTx.textContent = PARTNER + '님이 입력 중';
function setTyping(on) { if (tpEl) tpEl.classList.toggle('on', on); }
function pingTyping(stop) {
  fetch(BASE + '/care/chatTyping.jsp', { method: 'POST', credentials: 'same-origin',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded;charset=UTF-8' },
    body: 'link_no=' + LINK + (stop ? '&act=stop' : '') }).catch(function() {});
}
if (input && !ENDED) {
  input.addEventListener('input', function() {
    var has = input.value.trim().length > 0, now = Date.now();
    if (has && now - typeAt > 2000) { typeAt = now; typeOn = true; pingTyping(false); }
    else if (!has && typeOn) { typeOn = false; typeAt = 0; pingTyping(true); }          // 입력칸을 비우면 바로 끝낸다
  });
}

/* 대화는 항상 맨 아래(최신)를 보여 준다. 이 칸만 스크롤하고 화면 전체는 움직이지 않는다 */
function toBottom() { box.scrollTop = box.scrollHeight; }
toBottom();
/* 처음 열 때 맨 아래를 지킨다 — 그림이 늦게 불러와져 길이가 늘어나도, 화면이 다 그려진 뒤에도 다시 맨 아래로 내린다.
   사용자가 직접 스크롤하기 시작하면 더 건드리지 않는다 (겹창을 접었다 펼 때는 바깥 화면이 toBottom() 을 다시 부른다) */
var userScrolled = false;
['wheel', 'touchstart', 'keydown', 'mousedown'].forEach(function(ev) { box.addEventListener(ev, function() { userScrolled = true; }, { passive: true }); });
window.addEventListener('load', function() { if (!userScrolled) toBottom(); });
box.addEventListener('load', function(e) { if (!userScrolled && e.target && e.target.tagName === 'IMG') toBottom(); }, true);

function dayLabel(d) {
  var p = d.split('-');
  return parseInt(p[0], 10) + '년 ' + parseInt(p[1], 10) + '월 ' + parseInt(p[2], 10) + '일';
}

/* "[제안] 수정됨 · 기간 · 금액" → { 제목: '제안 수정됨', 본문: '기간 · 금액' }. 안내 메시지가 아니면 null (서버의 markNote 와 같다) */
function markNote(c) {
  var kind;
  if (c.indexOf('[제안]') === 0) kind = '제안';
  else if (c.indexOf('[돌봄 요청]') === 0) kind = '돌봄 요청';
  else return null;
  var body = c.substring(c.indexOf(']') + 1).trim();
  if (body.indexOf('수정됨') === 0) {
    kind += ' 수정됨';
    body = body.substring(3).trim();
    if (body.indexOf('·') === 0) body = body.substring(1).trim();
  }
  return { kind: kind, body: body };
}

/* 말풍선 안쪽 — 첨부가 있으면 그림 또는 파일 카드, 없으면 글. 내용은 textContent 로만 넣는다 */
var IMG_EXT = /\.(jpe?g|png|gif|webp)$/i;
function fmtSize(b) { return b >= 1048576 ? (b / 1048576).toFixed(1) + 'MB' : b >= 1024 ? Math.floor(b / 1024) + 'KB' : b + 'B'; }
function fillBub(bub, m) {
  if (!(m.file_no > 0)) { bub.textContent = m.content; return; }
  var url = BASE + '/care/chatFile?file_no=' + m.file_no;
  var a = document.createElement('a');
  if (IMG_EXT.test(m.file_name || '')) {
    a.href = url; a.target = '_blank'; a.rel = 'noopener';
    var img = document.createElement('img');
    img.className = 'fimg'; img.src = url; img.alt = m.file_name || '';
    img.addEventListener('load', toBottom);
    a.appendChild(img);
    bub.style.padding = '5px';
  } else {
    a.className = 'fcard'; a.href = url + '&dl=1';
    var ic = document.createElement('span'); ic.className = 'fic'; ic.textContent = '\uD83D\uDCCE';
    var tx = document.createElement('span'); tx.className = 'ftx';
    var b = document.createElement('b'); b.textContent = m.file_name || '';
    var sm = document.createElement('small'); sm.textContent = fmtSize(m.file_size || 0);
    tx.appendChild(b); tx.appendChild(sm); a.appendChild(ic); a.appendChild(tx);
  }
  bub.appendChild(a);
}

/* 메시지를 말풍선으로 붙인다(제안·요청 안내는 위아래 구분선). 내용은 textContent 로만 넣어서 HTML 로 해석되지 않는다 */
function addMsg(m, mine, unread) {
  if (box.querySelector('[data-no="' + m.msg_no + '"]')) return;           // 이미 있는 메시지
  if (m.date && m.date !== lastDate) {
    var d = document.createElement('div');
    d.className = 'sys';
    d.setAttribute('data-date', m.date);
    d.textContent = dayLabel(m.date);
    box.appendChild(d);
    lastDate = m.date;
  }
  var note = markNote(m.content || '');
  if (note) {
    var nt = document.createElement('div');
    nt.className = 'note';
    nt.setAttribute('data-no', m.msg_no);
    var ln = document.createElement('div');
    ln.className = 'ln';
    ln.textContent = note.kind + ' · ' + (mine ? '나' : PARTNER) + ' · ' + (m.time || '');
    var tx = document.createElement('div');
    tx.className = 'tx';
    tx.textContent = note.body;
    var end = document.createElement('div');
    end.className = 'end';
    nt.appendChild(ln);
    nt.appendChild(tx);
    nt.appendChild(end);
    box.appendChild(nt);
    if (m.msg_no > lastMsgNo) lastMsgNo = m.msg_no;
    return;
  }
  var row = document.createElement('div');
  row.className = 'msg ' + (mine ? 'me' : 'you');
  row.setAttribute('data-no', m.msg_no);
  var bub = document.createElement('div');
  bub.className = 'bub';
  fillBub(bub, m);
  var meta = document.createElement('span');
  meta.className = 'meta';
  if (mine && unread) {
    var rd = document.createElement('span');
    rd.className = 'rd';
    rd.textContent = '1';
    meta.appendChild(rd);
  }
  var tm = document.createElement('span');
  tm.className = 'tm';
  tm.textContent = m.time || '';
  meta.appendChild(tm);
  if (mine) { row.appendChild(meta); row.appendChild(bub); } else { row.appendChild(bub); row.appendChild(meta); }
  box.appendChild(row);
  if (m.msg_no > lastMsgNo) lastMsgNo = m.msg_no;
}

/* 메시지 보내기 — 화면을 다시 불러오지 않는다 (chatSend.jsp) */
var ERR = {
  type:    '그림·PDF·문서(jpg png gif webp pdf doc docx hwp hwpx xls xlsx ppt pptx txt)만 보낼 수 있습니다.',
  big:     '파일은 5MB까지 보낼 수 있습니다.',
  save:    '파일을 보내지 못했습니다. 잠시 뒤 다시 시도해 주세요.',
  contact: '매칭 확정 전에는 연락처나 개인 연락 수단을 보낼 수 없습니다.',
  ended:   '종료된 대화에는 메시지를 보낼 수 없습니다.',
  marker:  '"[제안]" 이나 "[돌봄 요청]" 으로 시작하는 메시지는 보낼 수 없습니다.',
  long:    '메시지는 500자까지 보낼 수 있습니다.',
  login:   '로그인이 필요합니다.',
  perm:    '이 대화에 참여한 사람만 보낼 수 있습니다.'
};
/* 파일 첨부 — 클립을 누르면 파일을 고르고, 고르는 즉시 올린다 (chatFileSend.jsp). 보낸 파일은 바로 말풍선으로 붙는다 */
var attachBtn = document.getElementById('attachBtn'), fileIn = document.getElementById('chatFile');
if (attachBtn && fileIn && !ENDED) {
  attachBtn.addEventListener('click', function() { fileIn.click(); });
  fileIn.addEventListener('change', function() {
    var f = fileIn.files && fileIn.files[0];
    fileIn.value = '';
    if (!f) return;
    if (!/\.(jpe?g|png|gif|webp|pdf|docx?|hwpx?|xlsx?|pptx?|txt)$/i.test(f.name)) { alert(ERR.type); return; }
    if (f.size > 5 * 1024 * 1024) { alert(ERR.big); return; }
    if (f.size === 0) { alert(ERR.save); return; }
    var fd = new FormData();
    fd.append('link_no', LINK);
    fd.append('file', f);
    attachBtn.disabled = true;
    fetch(BASE + '/care/chatFileSend.jsp', { method: 'POST', credentials: 'same-origin', body: fd })
      .then(function(r) { return r.json(); })
      .then(function(res) {
        if (res.ok) {
          addMsg({ msg_no: res.msg_no, content: '[파일] ' + res.file_name, file_no: res.file_no, file_name: res.file_name, file_size: res.file_size, date: res.date, time: res.time }, true, true);
          toBottom();
        } else {
          alert(ERR[res.err] || ERR.save);
          if (res.err === 'ended') location.reload();
        }
      })
      .catch(function() { alert(ERR.save); })
      .then(function() { attachBtn.disabled = false; });
  });
}

if (form && !ENDED) {
  form.addEventListener('submit', function(e) {
    e.preventDefault();
    var text = input.value.trim();
    if (!text) return;
    if (charLen(text) > MAX_LEN) { alert(ERR.long); return; }
    if (!DISCLOSED) {
      var phone = /(01[016789][-.\s]?\d{3,4}[-.\s]?\d{4})|(\d{7,11})/;      // 010-XXXX-XXXX · 7~11자리 연속 숫자
      if (phone.test(text.replace(/[-\s]/g, ''))) { alert(ERR.contact); return; }
    }
    var btn = document.getElementById('sendBtn');
    btn.disabled = true;
    fetch(BASE + '/care/chatSend.jsp', {
      method: 'POST',
      credentials: 'same-origin',
      headers: { 'Content-Type': 'application/x-www-form-urlencoded;charset=UTF-8' },
      body: 'link_no=' + LINK + '&content=' + encodeURIComponent(text)
    }).then(function(r) { return r.json(); }).then(function(res) {
      if (res.ok) {
        addMsg({ msg_no: res.msg_no, content: text, date: res.date, time: res.time }, true, true);
        input.value = '';
        updateCount();
        typeOn = false; typeAt = 0;                        // 보내면 서버가 "입력 중" 기록을 지운다
        toBottom();
      } else {
        alert(ERR[res.err] || '메시지를 보내지 못했습니다.');
        if (res.err === 'ended') location.reload();
      }
    }).catch(function() { alert('메시지를 보내지 못했습니다. 잠시 뒤 다시 시도해 주세요.'); })
      .then(function() { btn.disabled = false; input.focus({ preventScroll: true }); });
  });
}

/* 상태 문자열 "연결상태|요청서상태|제안버전" 을 나눈다 (제안버전 안에도 | 가 있어 앞의 두 개만 자른다) */
function parseState(s) {
  var i1 = s.indexOf('|'), i2 = s.indexOf('|', i1 + 1);
  return { st: s.substring(0, i1), rq: s.substring(i1 + 1, i2), ver: s.substring(i2 + 1) };
}

/* 제안이 고쳐져서 새로고침된 경우 : 안내줄을 한 번 보여 준다 */
(function() {
  var key = 'chatEdited' + LINK, on = false;
  try { on = sessionStorage.getItem(key) === '1'; sessionStorage.removeItem(key); } catch (e) {}
  if (!on) return;
  var wrap = document.createElement('div');
  wrap.style.cssText = 'width:900px;margin:20px auto 0';
  var note = document.createElement('div');
  note.className = 'notice-line';
  note.style.marginBottom = '0';
  note.textContent = '그 사이 ' + KIND + '이 수정되었습니다. 바뀐 내용을 확인한 뒤 수락해 주세요.';
  wrap.appendChild(note);
  var main = document.querySelector('main');
  if (main && main.parentNode) main.parentNode.insertBefore(wrap, main);
})();

/* 1.5초마다 새 메시지 · 상대가 읽은 표시 · 상태 변화(제안 수정·수락·종료 등)를 확인한다 (MAT-16) */
setInterval(function() {
  fetch(BASE + '/care/chatPoll.jsp?link_no=' + LINK + '&last_no=' + lastMsgNo, { credentials: 'same-origin' })
    .then(function(r) { return r.json(); })
    .then(function(data) {
      if (!data) return;
      var added = false, fromOther = 0;
      (data.msgs || []).forEach(function(m) {
        if (box.querySelector('[data-no="' + m.msg_no + '"]')) { if (m.msg_no > lastMsgNo) lastMsgNo = m.msg_no; return; }
        addMsg(m, m.sender_id === ME, m.sender_id === ME);
        added = true;
        if (m.sender_id !== ME) fromOther++;
      });
      /* 겹창 안이면 바깥 화면에 새 메시지가 왔다고 알린다 (접어 둔 창에 표시하려고) */
      if (fromOther > 0 && window.parent !== window) window.parent.postMessage({ cdock: 'new', n: fromOther }, location.origin);
      if (added) toBottom();
      setTyping(!!data.typing && !added);                  // 상대의 글이 도착하면 "입력 중" 은 끝난 것이다
      /* 상대가 읽은 메시지는 "1" 을 지운다 */
      var stay = {};
      (data.unread_mine || []).forEach(function(n) { stay[n] = true; });
      box.querySelectorAll('.msg.me').forEach(function(row) {
        var rd = row.querySelector('.rd');
        if (rd && !stay[row.getAttribute('data-no')]) rd.parentNode.removeChild(rd);
      });
      /* 상태가 달라졌으면 버튼과 안내를 바꾸려고 화면을 새로 고친다 */
      if (data.state && data.state !== STATE) {
        /* 연결·요청서 상태는 그대로인데 제안 버전만 달라졌으면 보낸 쪽이 제안을 고친 것이다.
           받는 쪽이면 (수락 팝업이 열려 있었더라도) 새로고침 뒤에 안내줄을 한 번 보여 준다 */
        var a = parseState(STATE), b = parseState(data.state);
        if (RECV && a.st === b.st && a.rq === b.rq && a.ver !== b.ver && b.st === 'OFFERED') {
          try { sessionStorage.setItem('chatEdited' + LINK, '1'); } catch (e) {}
        }
        closeYn();
        location.reload();
      }
      else if (data.ended && !ENDED) location.reload();
    })
    .catch(function() {});
}, 1500);

<% if (chatEmbed) { %>
/* 겹창 안에서 누른 링크·폼은 겹창이 아니라 전체 화면으로 열어 준다 (상세 보기 · 신고 · 제안 수정 · 수락 · 거절) */
document.querySelectorAll('a[href]').forEach(function(a) { a.target = '_top'; });
document.querySelectorAll('form').forEach(function(f) { f.target = '_top'; });

/* 쓰다 만 글 — 다른 화면으로 가도 겹창이 다시 열릴 때 그 자리에서 이어 쓰게 이 탭에 적어 둔다 */
(function() {
  var key = 'cdockDraft' + LINK;
  if (!input) return;
  try { var d = sessionStorage.getItem(key); if (d && !input.value) { input.value = d; updateCount(); } } catch (e) {}
  function keep() { try { if (input.value) sessionStorage.setItem(key, input.value); else sessionStorage.removeItem(key); } catch (e) {} }
  input.addEventListener('input', keep);
  window.addEventListener('pagehide', keep);
})();
<% } %>

/* 수락·거절 확인 팝업 */
var pendingAct = '';
function askYn(act) {
  pendingAct = act;
  var accept = act === 'accept';
  var title, text;
  if (act === 'end') {
    title = '문의를 종료하시겠습니까?';
    text = '종료하면 이 대화는 닫히고 더 이상 메시지를 보낼 수 없습니다. 아직 수락 전이라 신뢰 등급에는 영향이 없습니다.';
  } else if (act === 'withdraw') {
    title = KIND + '을 철회하시겠습니까?';
    text = '철회하면 이 대화는 닫히고 상대는 더 이상 수락할 수 없습니다. 아직 수락 전이라 신뢰 등급에는 영향이 없습니다.';
  } else if (accept) {
    title = KIND + '을 수락하시겠습니까?';
    text = '수락하면 매칭이 확정되고, 같은 요청서의 다른 대화는 모두 종료됩니다.';
  } else {
    title = KIND + '을 거절하시겠습니까?';
    text = '거절하면 이 대화는 종료되고 더 이상 메시지를 보낼 수 없습니다. 아직 수락 전이라 신뢰 등급에는 영향이 없습니다.';
  }
  document.getElementById('ynTitle').textContent = title;
  document.getElementById('ynText').textContent = text;
  document.getElementById('ynModal').style.display = 'grid';
}
function closeYn() { document.getElementById('ynModal').style.display = 'none'; }
function doYn() {
  document.getElementById('actVal').value = (pendingAct === 'withdraw') ? 'end' : pendingAct;      // 철회도 "수락 전 끝내기"(end) 로 처리한다
  document.getElementById('actForm').submit();
}
</script>

<%@ include file="/inc/bottom.jsp" %>
