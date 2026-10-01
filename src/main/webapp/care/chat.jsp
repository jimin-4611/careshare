<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.care.*" %>
<%!
  public String getStatusLabel(String st) {
      if ("CHAT".equals(st)) return "문의 중";
      if ("OFFERED".equals(st)) return "제안됨";
      if ("ACCEPTED".equals(st)) return "매칭 확정";
      if ("REJECTED".equals(st)) return "거절됨";
      if ("CLOSED".equals(st)) return "종료";
      return (st != null) ? st : "";
  }
%>
<%
/* ════════════════════════════════════════════════════════════════
   화면 7 · 대화방      담당 : 케어 ②
   기능 : MAT-06, MAT-16
   테이블 : care_link, chat_message
   ── 연결 1개 = 요청서 1개 + 돌보미 1명. 문의로 시작하든 제안으로 시작하든 같은 행을 쓴다.
   ════════════════════════════════════════════════════════════════ */

request.setAttribute("menu",  "care");
request.setAttribute("title", "대화방");

if (session.getAttribute("idKey") == null) {
	response.sendRedirect(request.getContextPath() + "/member/login.jsp");
	return;
}
int linkNo = 0;
try { linkNo = Integer.parseInt(request.getParameter("link_no")); } catch (Exception e2) {}

/* TODO (케어 ②)*/
   ChatMgr mgr = new ChatMgr();
   String myId = (String) session.getAttribute("idKey");
   CareLinkBean link = mgr.getLink(linkNo, myId);
   if (link == null || !mgr.isMember(linkNo, myId)) {
       out.println("<script>alert('유효하지 않거나 접근 권한이 없는 대화방입니다.'); history.back();</script>");
       return;
   }

   // 메시지 읽음 처리 및 목록 조회
   mgr.readAll(linkNo, myId);
   Vector<ChatMessageBean> msgs = mgr.listMessage(linkNo);
   Vector<CareLinkBean> myLinks = mgr.listMyLink(myId);
   
   // 본인 역할 판별 (돌보미 vs 보호자)
   boolean isCaregiver = myId.equals(link.getCaregiverId());
   String partnerName = link.getCaregiverName();
   String partnerLabel = isCaregiver ? partnerName + " 보호자" : partnerName + " 돌보미";
   String partnerInitial = (partnerName != null && partnerName.length() > 0) ? partnerName.substring(0, 1) : "상";

%>
<%@ include file="/inc/top.jsp" %>

<style>
main{width:1200px;margin:0 auto;padding:26px 0 60px;display:flex;gap:20px;align-items:flex-start}
.room-list{width:288px;flex:none;background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);overflow:hidden;box-shadow:0 5px 18px rgba(35,66,61,.035)}
.room-list h2{margin:0;padding:16px 18px;font-size:15px;border-bottom:1px solid var(--line)}
.room{display:flex;gap:11px;padding:14px 16px;border-bottom:1px solid #f0f4f3;cursor:pointer}
.room:last-child{border-bottom:0}
.room:hover{background:#fbfdfc}
.room.on{background:var(--mint-soft)}
.room .av{width:40px;height:40px;border-radius:50%;flex:none;background:#dcf2ed;color:#237f72;
  display:grid;place-items:center;font-size:14px;font-weight:800}
.room .rt{flex:1;min-width:0}
.room .rt b{font-size:14px;display:block}
.room .rt small{font-size:12px;color:#8a9694;display:block;margin-top:3px;
  white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.room .rn{font-size:11px;color:#9ba7a4;flex:none}
.room-main{flex:1;min-width:0;background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);
  display:flex;flex-direction:column;height:640px;box-shadow:0 5px 18px rgba(35,66,61,.035)}
.rm-head{padding:15px 20px;border-bottom:1px solid var(--line);display:flex;align-items:center;gap:11px}
.rm-head b{font-size:16px}
.rm-head .st{margin-left:auto}
.rm-sub{padding:11px 20px;background:var(--bg);font-size:13px;color:var(--sub);
  border-bottom:1px solid var(--line)}
.rm-sub b{color:var(--text)}
.msgs{flex:1;overflow-y:auto;padding:20px;display:flex;flex-direction:column;gap:12px}
.msg{max-width:62%;display:flex;flex-direction:column;gap:4px}
.msg .bub{padding:11px 15px;border-radius:16px;font-size:14px;line-height:1.65}
.msg .tm{font-size:11px;color:#9ba7a4}
.msg.me{align-self:flex-end;align-items:flex-end}
.msg.me .bub{background:var(--mint);color:#fff;border-bottom-right-radius:5px}
.msg.you{align-self:flex-start}
.msg.you .bub{background:#f0f4f3;color:var(--text);border-bottom-left-radius:5px}
.sys{align-self:center;font-size:12px;color:#8a9694;background:var(--bg);
  padding:7px 14px;border-radius:var(--r-pill)}
/* 제안 카드 — 연결 안에서 제안이 오가면 말풍선 대신 이 카드가 뜬다 */
.offer{align-self:flex-start;max-width:74%;border:1px solid #bfe4dc;background:var(--mint-soft);
  border-radius:16px;padding:16px 18px}
.offer h4{margin:0 0 10px;font-size:14px;color:var(--mint-dark)}
.offer dl{display:grid;grid-template-columns:76px 1fr;gap:6px 12px;font-size:13px;margin:0 0 12px}
.offer dt{color:#5a8a80}
.offer dd{margin:0;font-weight:700}
.offer .ob{display:flex;gap:8px}
.offer .btn-sm{flex:1}
.send{border-top:1px solid var(--line);padding:14px 16px;display:flex;gap:10px}
.send input{flex:1;height:46px;border:1px solid #dce9e5;border-radius:var(--r-sm);padding:0 14px;outline:0}
.send input:focus{border-color:var(--mint)}
.send .btn{height:46px}
.warn-line{font-size:12px;color:#b5613a;padding:0 20px 10px}
</style>

<%
   /* 처리 파일(matchProc)이 돌려보낸 결과 안내 */
   String flash = request.getParameter("msg");
   String ferr  = request.getParameter("err");
   String flashTx = null;
   boolean flashBad = false;
   if      ("rejected".equals(flash)) flashTx = "거절했습니다.";
   else if ("offered".equals(flash))   flashTx = "제안을 보냈습니다. 보호자가 수락하면 매칭이 확정됩니다.";
   else if ("requested".equals(flash)) flashTx = "돌봄 요청을 보냈습니다. 돌보미가 수락하면 매칭이 확정됩니다.";
   else if ("accept".equals(ferr))    { flashTx = "수락하지 못했습니다. 받은 쪽만, 제안 중인 건만 수락할 수 있습니다."; flashBad = true; }
   else if ("reject".equals(ferr))    { flashTx = "거절하지 못했습니다. 받은 쪽만, 제안 중인 건만 거절할 수 있습니다."; flashBad = true; }
   if (flashTx != null) {
%>
<div style="width:1200px;margin:20px auto 0">
  <div class="notice-line" style="margin-bottom:0<%= flashBad ? ";background:#fff;border:1px solid var(--danger);color:var(--danger)" : "" %>"><%=flashTx%></div>
</div>
<% } %>
<main>
  <!-- 왼쪽 : 내 대화 목록 -->
  <div class="room-list">
    <h2>문의 중인 대화 <span style="color:#9ba7a4;font-weight:400"><%=myLinks.size()%></span></h2>
    <%
      for (CareLinkBean l : myLinks) {
          boolean isCurrent = (l.getLinkNo() == linkNo);
          String pName = l.getCaregiverName();
          String pInitial = (pName != null && pName.length() > 0) ? pName.substring(0, 1) : "상";
    %>
    <div class="room <%=isCurrent ? "on" : ""%>" onclick="location.href='chat.jsp?link_no=<%=l.getLinkNo()%>'">
      <span class="av"><%=pInitial%></span>
      <span class="rt">
        <b><%=pName%></b>
        <small><%=getStatusLabel(l.getStatus())%></small>
      </span>
      <% if (l.getUnreadCount() > 0) { %>
        <span class="rn" style="color:var(--danger);font-weight:700">+<%=l.getUnreadCount()%></span>
      <% } %>
    </div>
    <% } %>
  </div>

  <!-- 오른쪽 : 대화 -->
  <div class="room-main">
   <%
 		String cName = link.getCaregiverName();
 		String initial = (cName != null && cName.length() > 0) ? cName.substring(0, 1) : "돌";
	%>
	<div class="rm-head">
	  <span class="av" style="width:36px;height:36px;border-radius:50%;background:#dcf2ed;color:#237f72;display:grid;place-items:center;font-weight:800;font-size:13px"><%=partnerInitial%></span>
	  <b><%=partnerLabel%></b>
      <span class="st"><span class="badge b-yellow"><%=getStatusLabel(link.getStatus())%></span></span>
    </div>

    <div class="rm-sub">
      요청서 <b>#<%=link.getRequestNo()%> · <%=link.getGu()%> · <%=link.getStartTime()%>~<%=link.getEndTime()%></b>
      &nbsp;|&nbsp; 매칭 확정 전에는 실명과 연락처가 공개되지 않습니다
    </div>

	<div class="msgs" id="msgs">
	  <%
	    String lastDate = "";
	    for (ChatMessageBean m : msgs) {
	        boolean isMe = m.getSenderId().equals(myId);
	        String reg = m.getRegDate(); // 예: 2026-09-29 10:43:26
	
	        // 날짜 추출 (yyyy-MM-dd)
	        String curDate = (reg != null && reg.length() >= 10) ? reg.substring(0, 10) : "";
	
	        // 날짜가 바뀌었을 때 시스템 구분선 출력
	        if (!curDate.equals(lastDate) && !"".equals(curDate)) {
	            lastDate = curDate;
	            // "2026년 09월 29일" 형식으로 변환
	            String[] parts = curDate.split("-");
	            String dateLabel = parts[0] + "년 " + parts[1] + "월 " + parts[2] + "일";
	  %>
	      <div class="sys"><%=dateLabel%></div>
	  <%
	        }
	
	        // 시간 추출 (HH:mm)
	        String timeStr = (reg != null && reg.length() >= 16) ? reg.substring(11, 16) : reg;
	  %>
	  <div class="msg <%=isMe ? "me" : "you"%>">
	    <div class="bub"><%=m.getContent()%></div>
	    <div class="tm"><%=timeStr%></div>
	  </div>
	  <% } %>

      <!-- 제안이 도착하면 -->
      <% if ("OFFERED".equals(link.getStatus())) {
           /* 받은 쪽만 수락·거절한다 (MAT-10). 돌보미가 보낸 제안은 보호자가, 보호자가 보낸 돌봄 요청은 돌보미가 받는다 */
           MatchMgr offerMgr = new MatchMgr();
           boolean iAmReceiver = offerMgr.isOfferReceiver(linkNo, myId);
           boolean caregiverSent = link.getCaregiverId().equals(offerMgr.getOfferer(linkNo));
           String kindWord = caregiverSent ? "제안" : "돌봄 요청";
      %>
      <div class="offer">
        <h4><%= iAmReceiver ? (caregiverSent ? "돌보미가 제안을 보냈습니다" : "보호자가 돌봄 요청을 보냈습니다")
                            : (caregiverSent ? "보호자에게 제안을 전송했습니다" : "돌보미에게 돌봄 요청을 전송했습니다") %></h4>
        <dl>
          <dt>기간</dt><dd><%=link.getOfferStart()%> ~ <%=link.getOfferEnd()%></dd>
          <dt>시간당 금액</dt><dd><%=String.format("%,d", link.getOfferPay())%>원</dd>
        </dl>
        <% if (link.getOfferMsg() != null) { %>
          <p style="font-size:13px;color:#555;margin-bottom:12px;"><%=link.getOfferMsg()%></p>
        <% } %>
        <div class="ob">
          <% if (iAmReceiver) { %>
            <form method="post" action="<%=request.getContextPath()%>/care/matchProc.jsp" style="display:contents">
              <input type="hidden" name="link_no" value="<%=linkNo%>">
              <button type="submit" name="act" value="accept" class="btn btn-primary btn-sm" onclick="return confirm('<%=kindWord%>을 수락하면 매칭이 확정되고, 같은 요청서의 다른 문의는 닫힙니다. 수락할까요?');">수락하기</button>
              <button type="submit" name="act" value="reject" class="btn btn-ghost btn-sm" onclick="return confirm('거절할까요?');">거절</button>
            </form>
          <% } else { %>
            <span style="font-size:12px;color:var(--mint-dark);font-weight:700;">상대방의 수락을 기다리고 있습니다.</span>
          <% } %>
        </div>
      </div>
      <% } %>
    </div>

    <%
      boolean isClosedOrRejected = "CLOSED".equals(link.getStatus()) || "REJECTED".equals(link.getStatus());
      boolean isAccepted = "ACCEPTED".equals(link.getStatus());
    %>

    <% if (isClosedOrRejected) { %>
      <div class="warn-line" style="color:var(--sub); font-weight:700;">
        종료되었거나 거절된 대화방에서는 더 이상 메시지를 보낼 수 없습니다.
      </div>
    <% } else { %>
      <div class="warn-line">수락하면 매칭이 확정되고, 같은 요청서의 다른 대화는 모두 종료됩니다.</div>
    <% } %>

    <form class="send" id="chatForm" method="post" action="<%=request.getContextPath()%>/care/chatProc.jsp">
      <input type="hidden" name="link_no" value="<%=linkNo%>">
      <input type="text" name="content" id="chatInput" placeholder="<%=isClosedOrRejected ? "대화가 종료되었습니다" : "메시지를 입력하세요"%>" autocomplete="off" <%=isClosedOrRejected ? "disabled" : ""%>>
      <button type="submit" id="sendBtn" class="btn btn-primary" <%=isClosedOrRejected ? "disabled" : ""%>>보내기</button>
    </form>
  </div>
</main>

<script>
/* 스크롤을 항상 맨 아래로 */
var box = document.getElementById('msgs');
box.scrollTop = box.scrollHeight;

/* MAT-16 대화방 자동 확인 (선택 기능)
   일정 간격으로 새 메시지를 조회해 새로고침 없이 붙인다.
   구현하지 않을 경우 이 블록을 지운다. */
// setInterval(function(){ /* fetch chatList.jsp?link_no=... */ }, 5000);
/* 매칭 확정 전 연락처 입력 방지 (MAT-06) */
var isAccepted = <%= "ACCEPTED".equals(link.getStatus()) %>;
var chatForm = document.getElementById('chatForm');
var chatInput = document.getElementById('chatInput');

if (chatForm) {
  chatForm.addEventListener('submit', function(e) {
    var text = chatInput.value.trim();
    if (!text) {
      e.preventDefault();
      return;
    }

    if (!isAccepted) {
      // 010-XXXX-XXXX, 010XXXXXXXX, 7~11자리 연속 숫자 패턴 감지
      var phonePattern = /(01[016789][-.\s]?\d{3,4}[-.\s]?\d{4})|(\d{7,11})/;
      if (phonePattern.test(text.replace(/[-\s]/g, ''))) {
        alert('매칭 확정 전에는 연락처나 개인 연락 수단을 전송할 수 없습니다.');
        e.preventDefault();
        return;
      }
    }
  });
}

/* MAT-16 대화방 자동 확인 (3초 간격 Polling) */
<% if (!isClosedOrRejected) { %>
var lastMsgNo = 0;
<% if (msgs != null && msgs.size() > 0) { %>
lastMsgNo = <%= msgs.get(msgs.size() - 1).getMsgNo() %>;
<% } %>

setInterval(function() {
  fetch('<%=request.getContextPath()%>/care/chatPoll.jsp?link_no=<%=linkNo%>&last_no=' + lastMsgNo)
    .then(function(res) { return res.json(); })
    .then(function(data) {
      if (data && data.length > 0) {
        data.forEach(function(m) {
          var isMe = (m.sender_id === '<%=myId%>');
          var cls = isMe ? 'msg me' : 'msg you';
          var html = '<div class="' + cls + '">'
                   + '  <div class="bub">' + m.content + '</div>'
                   + '  <div class="tm">' + m.time + '</div>'
                   + '</div>';
          box.insertAdjacentHTML('beforeend', html);
          lastMsgNo = m.msg_no;
        });
        box.scrollTop = box.scrollHeight;
      }
    })
    .catch(function(err) {});
}, 3000);
<% } %>
</script>

<%@ include file="/inc/bottom.jsp" %>
