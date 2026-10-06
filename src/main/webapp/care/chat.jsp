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
		return v.replace("\\", "\\\\").replace("'", "\\'").replace("\"", "\\\"").replace("\n", "\\n").replace("\r", "");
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

// 신고 (CMU-15) — 매칭 상세와 같은 규칙이다. 신고 대상은 이 연결의 돌보미라서 요청서를 쓴 보호자 쪽만 할 수 있다
boolean canReport = !isCaregiver;
boolean reported = canReport && new careshare.community.ReportMgr().isReported("LINK", linkNo, myId);

String ctx = request.getContextPath();
%>
<% PageText pageTxt = new PageText("care/chat", "ADMIN".equals(session.getAttribute("typeKey"))); %>
<%@ include file="/inc/top.jsp" %>

<style>
main{width:900px;margin:0 auto;padding:26px 0 60px}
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
.warn-line{font-size:12px;color:#b5613a;padding:6px 20px 0}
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
   else if ("offered".equals(flash))     flashTx = "제안을 보냈습니다. 보호자가 수락하면 매칭이 확정됩니다.";
   else if ("offerEdited".equals(flash)) flashTx = "제안을 수정했습니다. 보호자에게 바뀐 내용이 보입니다.";
   else if ("requested".equals(flash))   flashTx = "돌봄 요청을 보냈습니다. 돌보미가 수락하면 매칭이 확정됩니다.";
   else if ("accept".equals(ferr))       { flashTx = "수락하지 못했습니다. 받은 쪽만, 제안 중인 건만 수락할 수 있습니다."; flashBad = true; }
   else if ("changed".equals(ferr))      { flashTx = "그 사이 제안이 수정되었습니다. 바뀐 내용을 확인한 뒤 다시 수락해 주세요."; flashBad = true; }
   else if ("reject".equals(ferr))       { flashTx = "거절하지 못했습니다. 받은 쪽만, 제안 중인 건만 거절할 수 있습니다."; flashBad = true; }
   else if ("ended".equals(ferr))        { flashTx = "종료된 대화에는 메시지를 보낼 수 없습니다."; flashBad = true; }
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
      <span class="av"><%=h(partnerInitial)%></span>
      <b><%=h(partnerLabel)%></b>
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
        <div class="bub"><%=h(m.getContent())%></div>
<%    } else { %>
        <div class="bub"><%=h(m.getContent())%></div>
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
<%    } else if (canEditOffer) { %>
      <div class="ob">
        <a class="btn btn-ghost btn-sm" href="<%=ctx%>/care/offer.jsp?link_no=<%=linkNo%>&mode=edit">제안 수정</a>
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

<%  if (ended) { %>
    <div class="warn-line" style="color:var(--sub);font-weight:700;"><%= pageTxt.text("care.chat.warn.ended") %></div>
<%  } else if (!disclosed) { %>
    <div class="warn-line"><%= pageTxt.text("care.chat.warn.contact") %></div>
<%  } %>

    <form class="send" id="chatForm" method="post" action="<%=ctx%>/care/chatProc.jsp">
      <input type="hidden" name="link_no" value="<%=linkNo%>">
      <input type="text" name="content" id="chatInput" maxlength="1000" placeholder="<%= ended ? "종료된 대화입니다" : "메시지를 입력하세요" %>" autocomplete="off" <%= ended ? "disabled" : "" %>>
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
var STATE = '<%=js(link.getStatus() + "|" + link.getRequestStatus() + "|" + ver)%>';
var lastMsgNo = <%= msgs.size() > 0 ? msgs.get(msgs.size() - 1).getMsgNo() : 0 %>;
var lastDate = '<%=lastDate%>';
var box = document.getElementById('msgs');
var input = document.getElementById('chatInput');
var form = document.getElementById('chatForm');

/* 대화는 항상 맨 아래(최신)를 보여 준다. 이 칸만 스크롤하고 화면 전체는 움직이지 않는다 */
function toBottom() { box.scrollTop = box.scrollHeight; }
toBottom();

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
  bub.textContent = m.content;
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
  contact: '매칭 확정 전에는 연락처나 개인 연락 수단을 보낼 수 없습니다.',
  ended:   '종료된 대화에는 메시지를 보낼 수 없습니다.',
  marker:  '"[제안]" 이나 "[돌봄 요청]" 으로 시작하는 메시지는 보낼 수 없습니다.',
  long:    '메시지는 1000자까지 보낼 수 있습니다.',
  login:   '로그인이 필요합니다.',
  perm:    '이 대화에 참여한 사람만 보낼 수 있습니다.'
};
if (form && !ENDED) {
  form.addEventListener('submit', function(e) {
    e.preventDefault();
    var text = input.value.trim();
    if (!text) return;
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
        toBottom();
      } else {
        alert(ERR[res.err] || '메시지를 보내지 못했습니다.');
        if (res.err === 'ended') location.reload();
      }
    }).catch(function() { alert('메시지를 보내지 못했습니다. 잠시 뒤 다시 시도해 주세요.'); })
      .then(function() { btn.disabled = false; input.focus({ preventScroll: true }); });
  });
}

/* 1.5초마다 새 메시지 · 상대가 읽은 표시 · 상태 변화(제안 수정·수락·종료 등)를 확인한다 (MAT-16) */
setInterval(function() {
  fetch(BASE + '/care/chatPoll.jsp?link_no=' + LINK + '&last_no=' + lastMsgNo, { credentials: 'same-origin' })
    .then(function(r) { return r.json(); })
    .then(function(data) {
      if (!data) return;
      var added = false;
      (data.msgs || []).forEach(function(m) {
        if (box.querySelector('[data-no="' + m.msg_no + '"]')) { if (m.msg_no > lastMsgNo) lastMsgNo = m.msg_no; return; }
        addMsg(m, m.sender_id === ME, m.sender_id === ME);
        added = true;
      });
      if (added) toBottom();
      /* 상대가 읽은 메시지는 "1" 을 지운다 */
      var stay = {};
      (data.unread_mine || []).forEach(function(n) { stay[n] = true; });
      box.querySelectorAll('.msg.me').forEach(function(row) {
        var rd = row.querySelector('.rd');
        if (rd && !stay[row.getAttribute('data-no')]) rd.parentNode.removeChild(rd);
      });
      /* 상태가 달라졌으면 버튼과 안내를 바꾸려고 화면을 새로 고친다 */
      if (data.state && data.state !== STATE) location.reload();
      else if (data.ended && !ENDED) location.reload();
    })
    .catch(function() {});
}, 1500);

/* 수락·거절 확인 팝업 */
var pendingAct = '';
function askYn(act) {
  pendingAct = act;
  var accept = act === 'accept';
  document.getElementById('ynTitle').textContent = accept ? KIND + '을 수락하시겠습니까?' : KIND + '을 거절하시겠습니까?';
  document.getElementById('ynText').textContent = accept
    ? '수락하면 매칭이 확정되고, 같은 요청서의 다른 대화는 모두 종료됩니다.'
    : '거절하면 이 대화는 종료되고 더 이상 메시지를 보낼 수 없습니다.';
  document.getElementById('ynModal').style.display = 'grid';
}
function closeYn() { document.getElementById('ynModal').style.display = 'none'; }
function doYn() {
  document.getElementById('actVal').value = pendingAct;
  document.getElementById('actForm').submit();
}
</script>

<%@ include file="/inc/bottom.jsp" %>
