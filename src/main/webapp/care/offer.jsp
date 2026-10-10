<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="java.time.LocalDate" %>
<%@ page import="careshare.care.*" %>
<%@ page import="careshare.common.*" %>
<%!
	static String h(String v) {
		if (v == null) return "";
		return v.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;");
	}
%>
<%
/* 작은 화면 · 제안 보내기 / 제안 수정   담당 : 케어 ②
   기능 : MAT-07 / 테이블 : care_request, care_link, chat_message, alarm
   ── 돌보미가 대화방에서 보호자에게 기간·금액을 제안하는 폼. 위에 요청서 요약, 아래에 입력이다.
      제출하면 대화방으로 돌아간다. 열린 요청서 목록에서 바로 들어와도 같다.
   ── 보낸 제안은 수락되기 전까지 고칠 수 있다 (mode=edit). 요청서는 바뀌지 않고, 이 연결의 제안만 바뀐다.
   ── 승인된 돌보미만, 모집 중이고 제안 받기가 켜진 요청서에만, 요청서당 1회, 하루 10건까지, 제한 등급은 못 보낸다.
      폼을 열 때도 같은 확인(MatchMgr.checkOffer)을 하고, 보낼 때(offerProc.jsp) 한 번 더 한다. */
request.setAttribute("menu",  "chat");
request.setAttribute("title", "제안 보내기");

int requestNo = 0;
int linkNo = 0;
try { requestNo = Integer.parseInt(request.getParameter("request_no")); } catch (Exception e) {}
try { linkNo = Integer.parseInt(request.getParameter("link_no")); } catch (Exception e) {}
boolean editMode = "edit".equals(request.getParameter("mode"));

String myId = (String) session.getAttribute("idKey");
if (myId == null) {
	/* 로그인한 뒤 이 화면으로 돌아오게 한다 (MEM-04) */
	String back0 = editMode ? "/care/offer.jsp?link_no=" + linkNo + "&mode=edit"
	             : "/care/offer.jsp?request_no=" + requestNo + (linkNo > 0 ? "&link_no=" + linkNo : "");
	response.sendRedirect(request.getContextPath() + "/member/login.jsp?url=" + java.net.URLEncoder.encode(back0, "UTF-8"));
	return;
}
if (!"CAREGIVER".equals((String) session.getAttribute("typeKey"))) {
	response.sendRedirect(request.getContextPath() + "/care/home.jsp");
	return;
}
String[] ap = new MemberMgr().getApprove(myId, "CAREGIVER");
if (!"APPROVED".equals(ap[0])) {
	response.sendRedirect(request.getContextPath() + "/index.jsp?approve=" + ap[0]);
	return;
}

MatchMgr mm = new MatchMgr();
CareLinkBean editLink = null;
if (editMode) {
	/* 보낸 제안 고치기 — 내가 보낸, 아직 수락되지 않은 제안만 */
	editLink = (linkNo == 0) ? null : mm.getLink(linkNo);
	if (editLink == null || !mm.checkOfferEdit(linkNo, myId)) {
		response.sendRedirect(request.getContextPath() + (linkNo > 0 ? "/care/chat.jsp?link_no=" + linkNo : "/care/chatList.jsp"));
		return;
	}
	requestNo = editLink.getRequestNo();
}

RequestMgr rMgr = new RequestMgr();
CareRequestBean q = (requestNo == 0) ? null : rMgr.getRequest(requestNo);
if (q == null) {
	response.sendRedirect(request.getContextPath() + "/care/requestList.jsp");
	return;
}

int chk = editMode ? 0 : mm.checkOffer(requestNo, myId);                 // 0 가능 / 1~5 보낼 수 없는 이유
String backUrl = (linkNo > 0)
    ? request.getContextPath() + "/care/chat.jsp?link_no=" + linkNo
    : request.getContextPath() + "/care/requestList.jsp";

String err = request.getParameter("err");
String errMsg = null;
if      ("date".equals(err))  errMsg = "가능한 기간을 다시 확인해 주세요. 시작일은 오늘 이후, 종료일은 꼭 적어야 하며 시작일보다 빠를 수 없습니다.";
else if ("pay".equals(err))   errMsg = "시간당 금액은 0원(협의)부터 1,000,000원까지 10원 단위로 적어 주세요.";
else if ("msg".equals(err))   errMsg = "메시지는 500자까지 적을 수 있습니다.";
else if ("save".equals(err))  errMsg = (editMode ? "제안을 수정하지 못했습니다." : "제안을 보내지 못했습니다.") + " 잠시 뒤 다시 시도해 주세요.";

String blockKey = null;                      // 보낼 수 없는 이유의 문구 이름 (문구는 DB 에 있다)
if      (chk == 1) blockKey = "care.offer.block.closed";
else if (chk == 2) blockKey = "care.offer.block.done";
else if (chk == 3) blockKey = "care.offer.block.limit";
else if (chk == 4) blockKey = "care.offer.block.status";
else if (chk == 5) blockKey = "care.offer.block.full";

Vector<String> helps = rMgr.getOption(requestNo, "HELP");
Vector<String> sits  = rMgr.getOption(requestNo, "SITUATION");
Map<String, String> tagName = new HashMap<String, String>();
for (TagBean t : new TagMgr().listTag("SITUATION")) tagName.put(t.getTagCode(), t.getTagName());

String[] dayName = { "월","화","수","목","금","토","일" };
StringBuilder dsb = new StringBuilder();
String db = q.getDayBit();
if (db != null && db.length() == 7) {
	for (int d = 0; d < 7; d++) if (db.charAt(d) == '1') { if (dsb.length() > 0) dsb.append(" · "); dsb.append(dayName[d]); }
}
String tname = "SENIOR".equals(q.getTargetType()) ? "어르신" : "DISABLED".equals(q.getTargetType()) ? "장애가 있는 가족"
             : "INFANT".equals(q.getTargetType()) ? "아이" : (q.getTargetEtc() != null && !"".equals(q.getTargetEtc()) ? q.getTargetEtc() : "기타");
String ctype = "ONEDAY".equals(q.getCareType()) ? "하루" : "REGULAR".equals(q.getCareType()) ? "정기"
             : (q.getCareTypeEtc() != null && !"".equals(q.getCareTypeEtc()) ? q.getCareTypeEtc() : "기타");
String st = q.getStartTime() == null ? "" : q.getStartTime().substring(0, 5);
String et = q.getEndTime()   == null ? "" : q.getEndTime().substring(0, 5);

/* 폼 기본값 — 새 제안은 요청서의 기간과 금액, 고칠 때는 보낸 제안의 값 */
String today = LocalDate.now().toString();
String dStart, dEnd, dPay, dMsg;
if (editLink != null) {
	dStart = editLink.getOfferStart() == null ? today : editLink.getOfferStart().substring(0, 10);
	dEnd   = editLink.getOfferEnd()   == null ? ""    : editLink.getOfferEnd().substring(0, 10);
	dPay   = String.valueOf(editLink.getOfferPay());
	dMsg   = editLink.getOfferMsg() == null ? "" : editLink.getOfferMsg();
} else {
	dStart = (q.getStartDate() == null || q.getStartDate().compareTo(today) < 0) ? today : q.getStartDate();
	dEnd   = q.getEndDate() == null ? "" : q.getEndDate();
	dPay   = q.getPay() > 0 ? String.valueOf(q.getPay()) : "";
	dMsg   = "";
}
/* 하루 돌봄은 그날 하루뿐이다. 종료일은 시작일과 같게 고정하고 고칠 수 없다 (offerProc.jsp 도 같게 맞춘다) */
boolean oneDay = "ONEDAY".equals(q.getCareType());
if (oneDay) dEnd = dStart;
String ctx = request.getContextPath();
%>
<% PageText pageTxt = new PageText("care/offer", "ADMIN".equals(session.getAttribute("typeKey"))); %>
<%@ include file="/inc/top.jsp" %>

<style>
main{width:840px;margin:0 auto;padding:30px 0 120px}
.row{display:flex;gap:14px}
.row .field{flex:1}
.sum{background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);padding:22px 26px;margin-bottom:18px;box-shadow:0 5px 18px rgba(35,66,61,.035)}
.sum h2{margin:0 0 12px;font-size:16px}
.dl{display:grid;grid-template-columns:104px 1fr;gap:9px 14px;font-size:14px;margin:0}
.dl dt{color:var(--sub)}
.dl dd{margin:0}
.chips{display:flex;flex-wrap:wrap;gap:6px}
.chips span{background:#f0f4f3;color:#6d7c79;border-radius:var(--r-pill);padding:5px 11px;font-size:12px}
.chips span.sit{background:var(--mint-soft);color:var(--mint-dark);font-weight:700}
</style>

<section class="page-head">
  <div class="page-head-inner">
    <div class="crumb">매칭 대화방 &nbsp;›&nbsp; <a href="<%=backUrl%>">대화방</a> &nbsp;›&nbsp; <b><%= editMode ? "제안 수정" : "제안 보내기" %></b></div>
    <h1><%= editMode ? pageTxt.text("care.offer.head.title.edit") : pageTxt.text("care.offer.head.title") %></h1>
    <p><%= editMode ? pageTxt.text("care.offer.head.desc.edit") : pageTxt.text("care.offer.head.desc") %></p>
  </div>
</section>

<main>
<% if (errMsg != null) { %>
  <div class="notice-line" style="background:#fff;border:1px solid var(--danger);color:var(--danger)"><%=errMsg%></div>
<% } %>

  <div class="sum">
    <h2><%= pageTxt.text("care.offer.sum.title") %></h2>
    <dl class="dl">
      <dt>돌봄 대상</dt><dd><%=h(tname)%><%= (q.getAgeRange() != null && !"".equals(q.getAgeRange())) ? " (" + h(q.getAgeRange()) + ")" : "" %></dd>
      <dt>지역</dt><dd><%=h(q.getGu())%><%= (q.getDong() != null && !"".equals(q.getDong())) ? " " + h(q.getDong()) : "" %> <span style="color:#9ba7a4">· <%= pageTxt.text("care.offer.sum.addr") %></span></dd>
      <dt>형태·기간</dt><dd><%=h(ctype)%> · <%=q.getStartDate()%><%= (q.getEndDate() != null && !"".equals(q.getEndDate())) ? " ~ " + q.getEndDate() : " 부터" %></dd>
      <dt>요일·시각</dt><dd><%= dsb.length() == 0 ? "요일 협의" : dsb.toString() %> &nbsp;<%=st%> ~ <%=et%></dd>
      <dt>희망 금액</dt><dd><%= q.getPay() > 0 ? "시간당 " + String.format("%,d", q.getPay()) + "원" + ("Y".equals(q.getPayNego()) ? " (협의 가능)" : "") : "협의" %></dd>
      <dt>필요한 도움</dt><dd class="chips"><% for (String hp : helps) { %><span><%=h(hp)%></span><% } %></dd>
<% if (sits.size() > 0) { %>
      <dt>상황 태그</dt><dd class="chips"><% for (String code : sits) { if (tagName.get(code) != null) { %><span class="sit"><%=h(tagName.get(code))%></span><% } } %></dd>
<% } %>
      <dt>상황 설명</dt><dd style="white-space:pre-wrap;line-height:1.6"><%= (q.getSituation() != null && !"".equals(q.getSituation().trim())) ? h(q.getSituation()) : "<span style=\"color:#9ba7a4\">없음</span>" %></dd>
    </dl>
  </div>

<% if (blockKey != null) { %>
  <div class="empty">
    <p><%= pageTxt.text("care.offer.block.title") %></p>
    <span><%= pageTxt.text(blockKey) %></span>
    <br><br>
<%   if (linkNo > 0) { %>
    <a class="btn btn-primary btn-sm" href="<%=backUrl%>">대화방으로 돌아가기</a>
<%   } else if (chk == 2) { %>
    <a class="btn btn-primary btn-sm" href="<%=ctx%>/care/chatList.jsp">매칭 대화방 보기</a>
<%   } else { %>
    <a class="btn btn-primary btn-sm" href="<%=ctx%>/care/requestList.jsp">열린 요청서로 돌아가기</a>
<%   } %>
  </div>
<% } else { %>
<form method="post" id="offerForm" action="<%=ctx%>/care/offerProc.jsp">
  <input type="hidden" name="request_no" value="<%=requestNo%>">
  <input type="hidden" name="link_no" value="<%=linkNo%>">
  <input type="hidden" name="mode" value="<%= editMode ? "edit" : "new" %>">

  <div class="form-sec">
    <h2><%= pageTxt.text("care.offer.term.title") %><span class="req">*</span></h2>
    <p class="sh"><%= pageTxt.text("care.offer.term.desc") %></p>
    <div class="row">
      <div class="field"><label>시작일</label><input type="date" name="offer_start" value="<%=dStart%>" min="<%=today%>"></div>
      <div class="field"><label>종료일<%= oneDay ? " (하루 돌봄은 시작일과 같습니다)" : "" %></label><input type="date" name="offer_end" id="offerEnd" value="<%=dEnd%>" min="<%=today%>"<%= oneDay ? " readonly style=\"background:#f0f4f3;pointer-events:none\" tabindex=\"-1\"" : "" %>></div>
    </div>
  </div>

  <div class="form-sec">
    <h2><%= pageTxt.text("care.offer.pay.title") %><span class="req">*</span></h2>
    <div class="field">
      <input type="number" name="offer_pay" min="0" max="1000000" step="10" placeholder="예 : 15000 (0 을 적으면 협의)" value="<%=dPay%>">
    </div>
  </div>

  <div class="form-sec">
    <h2><%= pageTxt.text("care.offer.msg.title") %></h2>
    <div class="field">
      <textarea name="offer_msg" rows="5" maxlength="500" placeholder="어떤 경험이 있는지, 이 요청서의 어떤 점을 도와드릴 수 있는지 적어 주세요."><%=h(dMsg)%></textarea>
    </div>
  </div>

  <div class="foot-bar">
    <div class="fi">
      <span class="msg"><%= editMode ? pageTxt.text("care.offer.foot.edit") : pageTxt.text("care.offer.foot") %></span>
      <a class="btn btn-ghost" href="<%=backUrl%>">취소</a>
      <button type="submit" class="btn btn-primary"><%= editMode ? "수정하기" : "제안 보내기" %></button>
    </div>
  </div>
</form>
<% } %>
</main>

<script>
/* 보내기 전 검사 — 서버(offerProc.jsp)에서도 똑같이 한 번 더 본다 */
(function(){
  var f = document.getElementById('offerForm');
  if (!f) return;
<% if (oneDay) { %>
  /* 하루 돌봄 : 시작일을 바꾸면 종료일이 따라가고, 종료일은 직접 고칠 수 없다 */
  function syncEnd(){ f.offer_end.value = f.offer_start.value; }
  f.offer_start.addEventListener('change', syncEnd);
  f.offer_start.addEventListener('input', syncEnd);
  syncEnd();
<% } %>
  f.addEventListener('submit', function(e){
<% if (oneDay) { %>
    f.offer_end.value = f.offer_start.value;
<% } %>
    function fail(msg){ e.preventDefault(); alert(msg); }
    if (!f.offer_start.value) return fail('시작일을 적어 주세요.');
    if (!f.offer_end.value) return fail('종료일을 적어 주세요.');
    if (f.offer_end.value < f.offer_start.value) return fail('종료일은 시작일보다 빠를 수 없습니다.');
    if (f.offer_pay.value === '' || Number(f.offer_pay.value) < 0) return fail('시간당 금액을 적어 주세요. 협의라면 0 을 적습니다.');
    if (Number(f.offer_pay.value) > 1000000 || Number(f.offer_pay.value) % 10 !== 0) return fail('시간당 금액은 10원 단위로, 1,000,000원까지 적을 수 있습니다.');
  });
})();
</script>

<%@ include file="/inc/bottom.jsp" %>
