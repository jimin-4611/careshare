<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.net.URLEncoder" %>
<%@ page import="careshare.community.ReportMgr" %>
<%!
	static String h(String v) {
		if (v == null) return "";
		return v.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;");
	}
%>
<%
/* ════════════════════════════════════════════════════════════════
   작은 화면 · 신고하기      담당 : 쉐어 ①
   기능 : CMU-15 / 테이블 : report
   ── 글 · 기관 · 매칭 상대에서 함께 쓴다. 주소는 report.jsp?type=BOARD|AGENCY|LINK&no=번호.
   ── 저장은 reportProc.jsp 가 한다. 여기서는 신고할 수 있는 대상인지만 먼저 확인해서 폼을 보여 준다.
   ════════════════════════════════════════════════════════════════ */
String type = request.getParameter("type");
int no = 0;
try { no = Integer.parseInt(request.getParameter("no")); } catch (Exception e) {}

/* 신고할 대상 없이 들어왔다 (머리글의 신고 단추를 목록 · 폼 같은 화면에서 눌렀다).
   신고는 글 · 기관 · 매칭 상세에서만 할 수 있어서 어디서 누르는지 안내한다. */
if (!ReportMgr.isKind(type) || no <= 0) {
	request.setAttribute("menu",  "");
	request.setAttribute("title", "신고하기");
%>
<%@ include file="/inc/top.jsp" %>
<section class="page-head">
  <div class="page-head-inner">
    <h1>신고하기</h1>
    <p>운영 기준에 맞지 않는 글, 기관, 매칭 상대를 관리자에게 알려 주세요.</p>
  </div>
</section>
<main style="width:840px;margin:0 auto;padding:30px 0 120px">
  <div class="empty">
    <p>신고할 대상을 먼저 열어 주세요</p>
    <span>신고는 해당 화면에서 합니다. 같은 화면에서 머리글의 깃발 단추를 누르면 바로 신고 폼으로 이어집니다.</span>
    <br><br>
    <a class="btn btn-ghost btn-sm" href="<%=request.getContextPath()%>/community/home.jsp">커뮤니티 글</a>
    <a class="btn btn-ghost btn-sm" href="<%=request.getContextPath()%>/share/search.jsp">기관</a>
    <a class="btn btn-ghost btn-sm" href="<%=request.getContextPath()%>/mypage/index.jsp">내 매칭</a>
  </div>
</main>
<%@ include file="/inc/bottom.jsp" %>
<%
	return;
}

/* 신고가 끝난 뒤(와 취소할 때) 돌아갈 원래 화면 */
String back = "BOARD".equals(type)  ? "/community/read.jsp?board_no=" + no
            : "AGENCY".equals(type) ? "/share/agencyDetail.jsp?agency_no=" + no
            :                         "/care/matchDetail.jsp?link_no=" + no;

request.setAttribute("menu",  "BOARD".equals(type) ? "community" : "AGENCY".equals(type) ? "share" : "care");
request.setAttribute("title", "신고하기");

String myId = (String) session.getAttribute("idKey");
if (myId == null) {
	String self = "/community/report.jsp?type=" + type + "&no=" + no;
	response.sendRedirect(request.getContextPath() + "/member/login.jsp?url=" + URLEncoder.encode(self, "UTF-8"));
	return;
}

ReportMgr mgr = new ReportMgr();
int ck = mgr.check(type, no, myId);
String targetName = (ck == ReportMgr.NO_TARGET) ? null : mgr.getTargetName(type, no);

String kindName = "BOARD".equals(type) ? "게시글" : "AGENCY".equals(type) ? "기관" : "매칭 상대";

String err = request.getParameter("err");
String errMsg = null;
if      ("reason".equals(err)) errMsg = "신고 사유를 적어 주세요.";
else if ("long".equals(err))   errMsg = "신고 사유는 200자까지 적을 수 있습니다.";
else if ("save".equals(err))   errMsg = "신고를 접수하지 못했습니다. 잠시 뒤 다시 시도해 주세요.";
%>
<%@ include file="/inc/top.jsp" %>

<style>
main{width:840px;margin:0 auto;padding:30px 0 120px}
.tg-box{background:var(--mint-soft);border-radius:var(--r-sm);padding:14px 18px;font-size:14px;line-height:1.7}
.tg-box small{display:block;color:var(--sub);font-size:12px}
.cnt{text-align:right;font-size:12px;color:#9ba7a4;margin-top:6px}
</style>

<section class="page-head">
  <div class="page-head-inner">
    <h1>신고하기</h1>
    <p>운영 기준에 맞지 않는 <%=kindName%>을(를) 알려 주세요. 신고는 관리자만 확인하며, 상대방에게 알려지지 않습니다.</p>
  </div>
</section>

<main>
<% if (errMsg != null) { %>
  <div class="notice-line" style="background:#fff;border:1px solid var(--danger);color:var(--danger)"><%=errMsg%></div>
<% } %>

<% if (ck != ReportMgr.OK) {
     String t = ck == ReportMgr.DUPLICATE ? "이미 신고하셨습니다"
              : ck == ReportMgr.NOT_ALLOWED ? ("BOARD".equals(type) ? "본인이 쓴 글은 신고할 수 없습니다" : "이 매칭의 보호자만 신고할 수 있습니다")
              : "신고할 수 없는 대상입니다";
     String s = ck == ReportMgr.DUPLICATE ? "같은 대상은 한 번만 신고할 수 있습니다. 관리자가 확인하는 중입니다."
              : ck == ReportMgr.NOT_ALLOWED ? "문제가 있다면 관리자에게 문의해 주세요."
              : "이미 지워졌거나 공개되지 않은 대상입니다."; %>
  <div class="empty">
    <p><%=t%></p>
    <span><%=s%></span>
    <br><br><a class="btn btn-primary btn-sm" href="<%=request.getContextPath()%><%=back%>">돌아가기</a>
  </div>
<% } else { %>
<form method="post" id="reportForm" action="<%=request.getContextPath()%>/community/reportProc.jsp">
  <input type="hidden" name="type" value="<%=type%>">
  <input type="hidden" name="no" value="<%=no%>">

  <div class="form-sec">
    <h2>신고할 <%=kindName%></h2>
    <div class="field">
      <div class="tg-box">
        <%= targetName == null ? "(이름을 불러오지 못했습니다)" : h(targetName) %>
        <small><%=kindName%> 번호 <%=no%></small>
      </div>
    </div>
  </div>

  <div class="form-sec">
    <h2>신고 사유<span class="req" style="color:var(--danger)">*</span></h2>
    <p class="sh">어떤 점이 문제인지 적어 주세요. 광고 · 욕설 · 허위 정보처럼 구체적일수록 빨리 처리됩니다.</p>
    <div class="field">
      <textarea name="reason" id="reasonBox" rows="6" maxlength="200" placeholder="신고 사유를 200자 이내로 적어 주세요."></textarea>
      <div class="cnt"><span id="reasonCnt">0</span> / 200</div>
    </div>
  </div>

  <div class="foot-bar">
    <div class="fi">
      <span class="msg">허위로 신고하면 이용에 제한이 있을 수 있습니다.</span>
      <a class="btn btn-ghost" href="<%=request.getContextPath()%><%=back%>">취소</a>
      <button type="submit" class="btn btn-primary">신고하기</button>
    </div>
  </div>
</form>

<script>
/* 사유 글자 수 표시와 보내기 전 검사. 서버(reportProc.jsp)에서도 한 번 더 확인한다 */
(function(){
  var f = document.getElementById('reportForm');
  var box = document.getElementById('reasonBox');
  var cnt = document.getElementById('reasonCnt');
  box.addEventListener('input', function(){ cnt.textContent = box.value.length; });
  f.addEventListener('submit', function(e){
    if (box.value.trim() === '') { e.preventDefault(); alert('신고 사유를 적어 주세요.'); box.focus(); return; }
    if (!confirm('이 <%=kindName%>을(를) 신고하시겠습니까?')) e.preventDefault();
  });
})();
</script>
<% } %>
</main>

<%@ include file="/inc/bottom.jsp" %>
