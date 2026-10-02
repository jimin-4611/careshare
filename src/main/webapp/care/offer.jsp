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
/* 작은 화면 · 제안 보내기   담당 : 케어 ②
   기능 : MAT-07 / 테이블 : care_request, care_link, chat_message, alarm
   ── 돌보미가 열린 요청서에 먼저 제안을 보내는 폼. 대여 신청(12)처럼 위에 요약, 아래에 입력이다.
   ── 승인된 돌보미만, 모집 중이고 제안 받기가 켜진 요청서에만, 요청서당 1회, 하루 10건까지, 제한 등급은 못 보낸다.
      폼을 열 때도 같은 확인(MatchMgr.checkOffer)을 하고, 보낼 때(offerProc.jsp) 한 번 더 한다. */
request.setAttribute("menu",  "care");
request.setAttribute("title", "제안 보내기");

int requestNo = 0;
try { requestNo = Integer.parseInt(request.getParameter("request_no")); } catch (Exception e) {}

String myId = (String) session.getAttribute("idKey");
if (myId == null) {
	/* 로그인한 뒤 이 화면으로 돌아오게 한다 (MEM-04) */
	response.sendRedirect(request.getContextPath() + "/member/login.jsp?url="
	    + java.net.URLEncoder.encode("/care/offer.jsp?request_no=" + requestNo, "UTF-8"));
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

RequestMgr rMgr = new RequestMgr();
CareRequestBean q = (requestNo == 0) ? null : rMgr.getRequest(requestNo);
if (q == null) {
	response.sendRedirect(request.getContextPath() + "/care/requestList.jsp");
	return;
}

MatchMgr mm = new MatchMgr();
int chk = mm.checkOffer(requestNo, myId);                 // 0 가능 / 1~5 보낼 수 없는 이유

String err = request.getParameter("err");
String errMsg = null;
if      ("date".equals(err))  errMsg = "가능한 기간을 다시 확인해 주세요. 시작일은 오늘 이후여야 하고, 종료일은 시작일보다 빠를 수 없습니다.";
else if ("pay".equals(err))   errMsg = "시간당 금액은 0원(협의) 이상의 숫자로 적어 주세요.";
else if ("msg".equals(err))   errMsg = "메시지는 500자까지 적을 수 있습니다.";
else if ("save".equals(err))  errMsg = "제안을 보내지 못했습니다. 잠시 뒤 다시 시도해 주세요.";

String blockMsg = null;
if      (chk == 1) blockMsg = "이 요청서에는 제안을 보낼 수 없습니다. 모집이 끝났거나 제안 받기를 끈 요청서입니다.";
else if (chk == 2) blockMsg = "이미 제안했거나 연결이 끝난 요청서입니다. 요청서 하나에 제안은 한 번만 보낼 수 있습니다.";
else if (chk == 3) blockMsg = "오늘 보낼 수 있는 제안 10건을 모두 보냈습니다. 내일 다시 보내 주세요.";
else if (chk == 4) blockMsg = "지금은 제안을 보낼 수 없는 상태입니다. 활동 중이 아니거나 신뢰 등급이 제한입니다.";
else if (chk == 5) blockMsg = "이 요청서는 진행 중인 문의가 가득 찼습니다. 보호자가 정리하면 다시 보낼 수 있습니다.";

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

/* 폼 기본값 — 요청서의 기간과 금액 */
String today = LocalDate.now().toString();
String dStart = (q.getStartDate() == null || q.getStartDate().compareTo(today) < 0) ? today : q.getStartDate();
String dEnd = q.getEndDate() == null ? "" : q.getEndDate();
%>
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
    <div class="crumb">돌봄 찾기 &nbsp;›&nbsp; <a href="<%=request.getContextPath()%>/care/requestList.jsp">열린 요청서</a> &nbsp;›&nbsp; <b>제안 보내기</b></div>
    <h1>제안 보내기</h1>
    <p>보호자에게 가능한 기간과 금액을 제안합니다. 보호자가 수락하면 매칭이 확정되고, 그때부터 실명과 연락처가 공개됩니다.</p>
  </div>
</section>

<main>
<% if (errMsg != null) { %>
  <div class="notice-line" style="background:#fff;border:1px solid var(--danger);color:var(--danger)"><%=errMsg%></div>
<% } %>

  <div class="sum">
    <h2>이런 요청서입니다</h2>
    <dl class="dl">
      <dt>돌봄 대상</dt><dd><%=h(tname)%><%= (q.getAgeRange() != null && !"".equals(q.getAgeRange())) ? " (" + h(q.getAgeRange()) + ")" : "" %></dd>
      <dt>지역</dt><dd><%=h(q.getGu())%><%= (q.getDong() != null && !"".equals(q.getDong())) ? " " + h(q.getDong()) : "" %> <span style="color:#9ba7a4">· 상세 주소는 매칭 확정 뒤에 공개됩니다</span></dd>
      <dt>형태·기간</dt><dd><%=h(ctype)%> · <%=q.getStartDate()%><%= (q.getEndDate() != null && !"".equals(q.getEndDate())) ? " ~ " + q.getEndDate() : " 부터" %></dd>
      <dt>요일·시각</dt><dd><%= dsb.length() == 0 ? "요일 협의" : dsb.toString() %> &nbsp;<%=st%> ~ <%=et%></dd>
      <dt>희망 금액</dt><dd><%= q.getPay() > 0 ? "시간당 " + String.format("%,d", q.getPay()) + "원" + ("Y".equals(q.getPayNego()) ? " (협의 가능)" : "") : "협의" %></dd>
      <dt>필요한 도움</dt><dd class="chips"><% for (String hp : helps) { %><span><%=h(hp)%></span><% } %></dd>
<% if (sits.size() > 0) { %>
      <dt>상황 태그</dt><dd class="chips"><% for (String code : sits) { if (tagName.get(code) != null) { %><span class="sit"><%=h(tagName.get(code))%></span><% } } %></dd>
<% } %>
    </dl>
  </div>

<% if (blockMsg != null) { %>
  <div class="empty">
    <p>제안을 보낼 수 없습니다</p>
    <span><%=blockMsg%></span>
    <br><br>
<%   if (chk == 2) { %>
    <a class="btn btn-primary btn-sm" href="<%=request.getContextPath()%>/care/caregiverMypage.jsp?tab=wait">내 문의·제안 보기</a>
<%   } else { %>
    <a class="btn btn-primary btn-sm" href="<%=request.getContextPath()%>/care/requestList.jsp">열린 요청서로 돌아가기</a>
<%   } %>
  </div>
<% } else { %>
<form method="post" id="offerForm" action="<%=request.getContextPath()%>/care/offerProc.jsp">
  <input type="hidden" name="request_no" value="<%=requestNo%>">

  <div class="form-sec">
    <h2>가능한 기간<span class="req">*</span></h2>
    <p class="sh">돌봄을 시작할 수 있는 날과 끝나는 날을 적어 주세요. 하루 돌봄이거나 정해지지 않았다면 종료일은 비워 둡니다.</p>
    <div class="row">
      <div class="field"><label>시작일</label><input type="date" name="offer_start" value="<%=dStart%>" min="<%=today%>"></div>
      <div class="field"><label>종료일</label><input type="date" name="offer_end" value="<%=dEnd%>"></div>
    </div>
  </div>

  <div class="form-sec">
    <h2>시간당 금액<span class="req">*</span></h2>
    <div class="field">
      <input type="number" name="offer_pay" min="0" step="1000" placeholder="예 : 15000 (0 을 적으면 협의)" value="<%= q.getPay() > 0 ? String.valueOf(q.getPay()) : "" %>">
    </div>
  </div>

  <div class="form-sec">
    <h2>보호자에게 전할 말</h2>
    <div class="field">
      <textarea name="offer_msg" rows="5" maxlength="500" placeholder="어떤 경험이 있는지, 이 요청서의 어떤 점을 도와드릴 수 있는지 적어 주세요."></textarea>
    </div>
  </div>

  <div class="foot-bar">
    <div class="fi">
      <span class="msg">요청서 하나에 제안은 한 번만, 하루에 10건까지 보낼 수 있습니다. 보내면 보호자에게 알림이 갑니다.</span>
      <a class="btn btn-ghost" href="<%=request.getContextPath()%>/care/requestList.jsp">취소</a>
      <button type="submit" class="btn btn-primary">제안 보내기</button>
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
  f.addEventListener('submit', function(e){
    function fail(msg){ e.preventDefault(); alert(msg); }
    if (!f.offer_start.value) return fail('시작일을 적어 주세요.');
    if (f.offer_end.value && f.offer_end.value < f.offer_start.value) return fail('종료일은 시작일보다 빠를 수 없습니다.');
    if (f.offer_pay.value === '' || Number(f.offer_pay.value) < 0) return fail('시간당 금액을 적어 주세요. 협의라면 0 을 적습니다.');
  });
})();
</script>

<%@ include file="/inc/bottom.jsp" %>
