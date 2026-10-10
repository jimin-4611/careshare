<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="java.net.URLEncoder" %>
<%@ page import="careshare.care.*" %>
<%@ page import="careshare.common.*" %>
<%!
	static String h(String v) {
		if (v == null) return "";
		return v.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;");
	}
%>
<%
/* 작은 화면 · 돌봄 요청 보내기   담당 : 케어 ②
   기능 : MAT-08 / 테이블 : job_post, care_request, care_link, chat_message, alarm
   ── 보호자(요청서를 쓴 회원)가 구직 중인 공고의 돌보미에게 자기 요청서로 직접 요청을 보내는 폼.
   ── 모집 중인 내 요청서로만 보낼 수 있다. 요청서가 없으면 요청서 작성(MAT-01)으로 보내고, 쓴 뒤에 이어서 보낸다.
   ── 돌보미도 보호자처럼 요청서를 쓸 수 있으므로 회원 유형은 따지지 않는다. 자기 자신에게는 보내지 못한다. */
request.setAttribute("menu",  "care");
request.setAttribute("title", "돌봄 요청 보내기");

String cgvId = request.getParameter("id");
if (cgvId == null || !cgvId.matches("[A-Za-z0-9_]+")) {
	response.sendRedirect(request.getContextPath() + "/care/caregiverList.jsp");
	return;
}
/* 이미 보낸 돌봄 요청 고치기 (mode=edit&link_no=) — 수락되기 전까지 금액·메시지를 바꿀 수 있다. 요청서와 기간은 그대로다 */
boolean editMode = "edit".equals(request.getParameter("mode"));
int editLinkNo = 0;
try { editLinkNo = Integer.parseInt(request.getParameter("link_no")); } catch (Exception e) {}
String selfUrl = "/care/requestSend.jsp?id=" + cgvId + (editMode ? "&link_no=" + editLinkNo + "&mode=edit" : "");

String myId = (String) session.getAttribute("idKey");
if (myId == null) {
	response.sendRedirect(request.getContextPath() + "/member/login.jsp?url=" + URLEncoder.encode(selfUrl, "UTF-8"));
	return;
}

CaregiverMgr cMgr = new CaregiverMgr();
CaregiverBean c = cMgr.getCaregiver(cgvId);
MemberBean m = cMgr.getMember(cgvId);
String profile = request.getContextPath() + "/care/caregiverProfile.jsp?id=" + cgvId;
CareLinkBean editLink = null;
if (editMode) {
	MatchMgr emgr = new MatchMgr();
	editLink = (editLinkNo == 0) ? null : emgr.getLink(editLinkNo);
	if (editLink == null || !cgvId.equals(editLink.getCaregiverId()) || !emgr.checkRequestEdit(editLinkNo, myId)) {
		response.sendRedirect(request.getContextPath() + (editLinkNo > 0 ? "/care/chat.jsp?link_no=" + editLinkNo : "/care/chatList.jsp"));
		return;
	}
	if (c == null || m == null) {
		response.sendRedirect(request.getContextPath() + "/care/chat.jsp?link_no=" + editLinkNo);
		return;
	}
} else if (c == null || m == null || cgvId.equals(myId) || !"APPROVED".equals(c.getApproveStatus()) || !"Y".equals(c.getActiveYn())) {
	response.sendRedirect(request.getContextPath() + "/care/caregiverList.jsp");
	return;
}
JobPostBean job = cMgr.getActiveJobPost(cgvId);                  // 구직 중인 공고 (모집 중, 기간 안)
Vector<CareRequestBean> myReqs = new RequestMgr().listByMember(myId, "RECRUIT");
CareRequestBean editReq = null;                                  // 고치는 중인 돌봄 요청의 요청서
if (editMode) editReq = new RequestMgr().getRequest(editLink.getRequestNo());

String err = request.getParameter("err");
String errMsg = null;
if      ("req".equals(err))   errMsg = "모집 중인 내 요청서를 골라 주세요.";
else if ("pay".equals(err))   errMsg = "시간당 금액은 0원(협의)부터 1,000,000원까지 10원 단위로 적어 주세요.";
else if ("msg".equals(err))   errMsg = "메시지는 500자까지 적을 수 있습니다.";
else if ("dup".equals(err))   errMsg = "이미 요청을 보냈거나 연결이 끝난 요청서입니다. 다른 요청서를 고르거나 대화방에서 이어가 주세요.";
else if ("full".equals(err))  errMsg = "그 요청서는 진행 중인 문의가 가득 찼습니다. 일반 5명, 신뢰 등급이 주의이면 3명까지입니다.";
else if ("post".equals(err))  errMsg = "이 돌보미는 지금 구직 중이 아니라서 요청을 받을 수 없습니다.";
else if ("save".equals(err))  errMsg = "요청을 보내지 못했습니다. 잠시 뒤 다시 시도해 주세요.";

String nm = (m.getName() == null || m.getName().length() == 0) ? "돌보미" : m.getName();
String[] dayName = { "월","화","수","목","금","토","일" };
%>
<% PageText pageTxt = new PageText("care/requestsend", "ADMIN".equals(session.getAttribute("typeKey"))); %>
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
.rq-pick{display:block;border:1px solid #dce9e5;border-radius:var(--r-sm);padding:13px 16px;margin-bottom:9px;cursor:pointer;font-size:14px;line-height:1.6}
.rq-pick input{margin-right:8px}
.rq-pick small{color:var(--sub);display:block;margin-left:24px}
</style>

<section class="page-head">
  <div class="page-head-inner">
    <div class="crumb">돌봄 찾기 &nbsp;›&nbsp; <a href="<%=profile%>">돌보미 프로필</a> &nbsp;›&nbsp; <b><%= editMode ? "돌봄 요청 수정" : "돌봄 요청 보내기" %></b></div>
    <h1><%= editMode ? "돌봄 요청 수정" : pageTxt.text("care.requestsend.head.title") %></h1>
    <p><%= editMode ? "아직 수락되지 않은 돌봄 요청의 금액과 전할 말을 고칩니다." : pageTxt.text("care.requestsend.head.desc", "{name}", h(nm.substring(0, 1)) + "○○") %></p>
  </div>
</section>

<main>
<% if (errMsg != null) { %>
  <div class="notice-line" style="background:#fff;border:1px solid var(--danger);color:var(--danger)"><%=errMsg%></div>
<% } %>

<% if (job == null && !editMode) { %>
  <div class="empty">
    <p><%= pageTxt.text("care.requestsend.nojob.title") %></p>
    <span><%= pageTxt.text("care.requestsend.nojob.desc") %></span>
    <br><br><a class="btn btn-primary btn-sm" href="<%=profile%>">프로필로 돌아가기</a>
  </div>
<% } else {
     StringBuilder dsb = new StringBuilder();
     String db = (job == null) ? null : job.getDayBit();
     if (db != null && db.length() == 7) {
       for (int d = 0; d < 7; d++) if (db.charAt(d) == '1') { if (dsb.length() > 0) dsb.append(" · "); dsb.append(dayName[d]); }
     }
     String ctype = (job == null) ? "" : "ONEDAY".equals(job.getCareType()) ? "하루" : "REGULAR".equals(job.getCareType()) ? "정기"
                  : (job.getCareTypeEtc() != null && !"".equals(job.getCareTypeEtc()) ? job.getCareTypeEtc() : "기타");
%>
<% if (job != null) { %>
  <div class="sum">
    <h2><%= pageTxt.text("care.requestsend.job.title") %></h2>
    <dl class="dl">
      <dt>가능 기간</dt><dd><%=job.getStartDate()%> ~ <%=job.getEndDate()%> · <%=h(ctype)%></dd>
      <dt>요일·시각</dt><dd><%= dsb.length() == 0 ? "요일 협의" : dsb.toString() %> &nbsp;<%= job.getStartTime() == null ? "" : job.getStartTime().substring(0, 5) %> ~ <%= job.getEndTime() == null ? "" : job.getEndTime().substring(0, 5) %></dd>
      <dt>희망 금액</dt><dd><%= job.getPay() > 0 ? "시간당 " + String.format("%,d", job.getPay()) + "원" + ("Y".equals(job.getPayNego()) ? " (협의 가능)" : "") : "협의" %></dd>
    </dl>
  </div>
<% } %>

<%   if (editMode) {
       String eq = "SENIOR".equals(editReq.getTargetType()) ? "어르신" : "DISABLED".equals(editReq.getTargetType()) ? "장애가 있는 가족"
                 : "INFANT".equals(editReq.getTargetType()) ? "아이" : "돌봄"; %>
<form method="post" id="sendForm" action="<%=request.getContextPath()%>/care/requestSendProc.jsp">
  <input type="hidden" name="id" value="<%=h(cgvId)%>">
  <input type="hidden" name="mode" value="edit">
  <input type="hidden" name="link_no" value="<%=editLinkNo%>">

  <div class="form-sec">
    <h2>보낸 요청서</h2>
    <p class="sh">보낸 요청서와 기간은 바꿀 수 없습니다. 돌보미가 수락하기 전까지 금액과 전할 말만 고칠 수 있습니다.</p>
    <div class="rq-pick" style="cursor:default">
      <b><%=eq%> · <%=h(editReq.getGu())%></b>
      <small style="margin-left:0"><%= editLink.getOfferStart() == null ? "" : editLink.getOfferStart().substring(0, 10) %><%= (editLink.getOfferEnd() != null && editLink.getOfferEnd().length() >= 10) ? " ~ " + editLink.getOfferEnd().substring(0, 10) : " 부터" %></small>
    </div>
  </div>

  <div class="form-sec">
    <h2><%= pageTxt.text("care.requestsend.pay.title") %><span class="req">*</span></h2>
    <div class="field">
      <input type="number" name="offer_pay" id="payInput" min="0" max="1000000" step="10" placeholder="예 : 15000 (0 을 적으면 협의)"
             value="<%= editLink.getOfferPay() > 0 ? String.valueOf(editLink.getOfferPay()) : "0" %>">
    </div>
  </div>

  <div class="form-sec">
    <h2><%= pageTxt.text("care.requestsend.msg.title") %></h2>
    <div class="field">
      <textarea name="offer_msg" rows="5" maxlength="500" placeholder="돌봄이 필요한 상황과 부탁드리고 싶은 점을 적어 주세요."><%=h(editLink.getOfferMsg())%></textarea>
    </div>
  </div>

  <div class="foot-bar">
    <div class="fi">
      <span class="msg">고치면 돌보미에게 알림이 가고, 돌보미가 보고 있던 옛 요청은 수락할 수 없게 됩니다.</span>
      <a class="btn btn-ghost" href="<%=request.getContextPath()%>/care/chat.jsp?link_no=<%=editLinkNo%>">취소</a>
      <button type="submit" class="btn btn-primary">수정하기</button>
    </div>
  </div>
</form>
<%   } else if (myReqs.size() == 0) { %>
  <div class="empty">
    <p><%= pageTxt.text("care.requestsend.noreq.title") %></p>
    <span><%= pageTxt.text("care.requestsend.noreq.desc") %></span>
    <br><br><a class="btn btn-primary btn-sm" href="<%=request.getContextPath()%>/care/requestForm.jsp">요청서 쓰러 가기</a>
  </div>
<%   } else { %>
<form method="post" id="sendForm" action="<%=request.getContextPath()%>/care/requestSendProc.jsp">
  <input type="hidden" name="id" value="<%=h(cgvId)%>">
  <input type="hidden" name="post_no" value="<%=job.getPostNo()%>">

  <div class="form-sec">
    <h2><%= pageTxt.text("care.requestsend.pick.title") %><span class="req">*</span></h2>
    <p class="sh"><%= pageTxt.text("care.requestsend.pick.desc") %></p>
<%     for (int i = 0; i < myReqs.size(); i++) {
         CareRequestBean rq = myReqs.get(i);
         String rt = "SENIOR".equals(rq.getTargetType()) ? "어르신" : "DISABLED".equals(rq.getTargetType()) ? "장애가 있는 가족"
                   : "INFANT".equals(rq.getTargetType()) ? "아이" : "돌봄";
         String rd = rq.getDayBit();
         StringBuilder rsb = new StringBuilder();
         if (rd != null && rd.length() == 7) for (int d = 0; d < 7; d++) if (rd.charAt(d) == '1') { if (rsb.length() > 0) rsb.append("·"); rsb.append(dayName[d]); } %>
    <label class="rq-pick">
      <input type="radio" name="request_no" value="<%=rq.getRequestNo()%>" data-pay="<%=rq.getPay()%>" <%= i == 0 ? "checked" : "" %>>
      <b><%=rt%> · <%=h(rq.getGu())%></b>
      <small><%=rq.getStartDate()%><%= (rq.getEndDate() != null && !"".equals(rq.getEndDate())) ? " ~ " + rq.getEndDate() : " 부터" %> ·
        <%= rsb.length() == 0 ? "요일 협의" : rsb.toString() %> <%= rq.getStartTime() == null ? "" : rq.getStartTime().substring(0, 5) %>~<%= rq.getEndTime() == null ? "" : rq.getEndTime().substring(0, 5) %> ·
        <%= rq.getPay() > 0 ? "시간당 " + String.format("%,d", rq.getPay()) + "원" : "금액 협의" %></small>
    </label>
<%     } %>
  </div>

  <div class="form-sec">
    <h2><%= pageTxt.text("care.requestsend.pay.title") %><span class="req">*</span></h2>
    <div class="field">
      <input type="number" name="offer_pay" id="payInput" min="0" max="1000000" step="10" placeholder="예 : 15000 (0 을 적으면 협의)"
             value="<%= myReqs.get(0).getPay() > 0 ? String.valueOf(myReqs.get(0).getPay()) : "" %>">
    </div>
  </div>

  <div class="form-sec">
    <h2><%= pageTxt.text("care.requestsend.msg.title") %></h2>
    <div class="field">
      <textarea name="offer_msg" rows="5" maxlength="500" placeholder="돌봄이 필요한 상황과 부탁드리고 싶은 점을 적어 주세요."></textarea>
    </div>
  </div>

  <div class="foot-bar">
    <div class="fi">
      <span class="msg"><%= pageTxt.text("care.requestsend.foot") %></span>
      <a class="btn btn-ghost" href="<%=profile%>">취소</a>
      <button type="submit" class="btn btn-primary">돌봄 요청 보내기</button>
    </div>
  </div>
</form>
<%   } %>
<% } %>
</main>

<script>
/* 요청서를 바꾸면 그 요청서의 금액이 기본으로 들어간다. 보내기 전 검사는 서버(requestSendProc.jsp)에서도 한 번 더 한다 */
(function(){
  var f = document.getElementById('sendForm');
  if (!f) return;
  var radios = f.querySelectorAll('input[name=request_no]');
  radios.forEach(function(r){
    r.addEventListener('change', function(){
      var p = Number(r.getAttribute('data-pay'));
      document.getElementById('payInput').value = p > 0 ? p : '';
    });
  });
  f.addEventListener('submit', function(e){
    if (!f.mode && !f.querySelector('input[name=request_no]:checked')) { e.preventDefault(); alert('요청서를 골라 주세요.'); return; }
    if (f.offer_pay.value === '' || Number(f.offer_pay.value) < 0) { e.preventDefault(); alert('시간당 금액을 적어 주세요. 협의라면 0 을 적습니다.'); }
    else if (Number(f.offer_pay.value) > 1000000 || Number(f.offer_pay.value) % 10 !== 0) { e.preventDefault(); alert('시간당 금액은 10원 단위로, 1,000,000원까지 적을 수 있습니다.'); }
  });
})();
</script>

<%@ include file="/inc/bottom.jsp" %>
