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
	/* 자바스크립트 문자열에 넣을 값 */
	static String js(String v) {
		if (v == null) return "";
		/* 스크립트 안에 문자열로 넣을 값 — "</script>" 를 넣어 스크립트를 끊지 못하게 <, >, & 도 유니코드 기호로 바꾼다 */
		return v.replace("\\", "\\\\").replace("'", "\\'").replace("\"", "\\\"").replace("\n", "\\n").replace("\r", "")
		        .replace("<", "\\u003c").replace(">", "\\u003e").replace("&", "\\u0026")
		        .replace(String.valueOf((char) 0x2028), "\\u2028").replace(String.valueOf((char) 0x2029), "\\u2029");
	}
%>
<%
/* 화면 9 · 구직 공고 등록   담당 : 케어 ②
   기능 : CGV-06, CGV-07 / 테이블 : job_post, caregiver
   ── 돌보미 등록(화면 3)이 "내가 할 수 있는 조건"이라면, 공고는 "지금 이 기간에 구한다"는 글이다.
      기본값은 돌보미 등록 내용에서 가져오고, 이 공고에서만 다르게 할 부분을 고친다.
   ── 대상·업무·지역·경험 태그는 프로필 값을 그대로 쓰므로 여기서 묻지 않고 아래에 보여만 준다.
   ── 동시에 올릴 수 있는 공고는 1개다. ?post_no= 로 열면 그 공고를 고친다. */
// 나의 이용 > 내 공고에서 들어오면(?from=my) "나의 이용", 돌봄 찾기에서 들어오면 "돌봄 찾기" 메뉴가 켜진다 (top.jsp)
request.setAttribute("menu",  "my".equals(request.getParameter("from")) ? "mypage" : "care");
request.setAttribute("title", "구직 공고");

String myId = (String) session.getAttribute("idKey");
if (myId == null) {
      String back = "/care/jobPost.jsp";
      String pno  = request.getParameter("post_no");
      if (pno != null && pno.matches("[0-9]+")) back += "?post_no=" + pno;
      response.sendRedirect(request.getContextPath()
          + "/member/login.jsp?url=" + java.net.URLEncoder.encode(back, "UTF-8"));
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

CaregiverMgr cMgr = new CaregiverMgr();
JobMgr mgr = new JobMgr();
CaregiverBean me = cMgr.getCaregiver(myId);                       // 기본값 채우기
Vector<JobPostBean> myPost = mgr.listByCaregiver(myId);
boolean hasOpen = false;
for (JobPostBean p : myPost) if ("OPEN".equals(p.getStatus())) hasOpen = true;

/* 고치는 중인 공고 — 내 것이고 모집 중일 때만 */
JobPostBean edit = null;
try {
	JobPostBean p = mgr.getPost(Integer.parseInt(request.getParameter("post_no")));
	if (p != null && myId.equals(p.getMemberId()) && "OPEN".equals(p.getStatus())) edit = p;
} catch (Exception e) {}

/* 폼에 채울 값 */
String careType = "REGULAR", careTypeEtc = "", intro = "", payNego = me.getPayNego();
String startDate = LocalDate.now().toString(), endDate = LocalDate.now().plusMonths(3).toString();
String dayBit = me.getDayBit(), startTime = me.getStartTime(), endTime = me.getEndTime();
int pay = me.getPay();
if (edit != null) {
	careType = edit.getCareType();  careTypeEtc = edit.getCareTypeEtc();  intro = edit.getIntro();
	payNego = edit.getPayNego();  startDate = edit.getStartDate();  endDate = edit.getEndDate();
	dayBit = edit.getDayBit();  startTime = edit.getStartTime();  endTime = edit.getEndTime();  pay = edit.getPay();
}
if (careTypeEtc == null) careTypeEtc = "";
if (intro == null) intro = "";
if (payNego == null) payNego = "N";
if (dayBit == null || dayBit.length() != 7) dayBit = "0000000";
if (startTime == null) startTime = "09:00:00";
if (endTime == null) endTime = "18:00:00";
if (startTime.length() == 5) startTime += ":00";
if (endTime.length() == 5)   endTime += ":00";

String[] dayName = { "월","화","수","목","금","토","일" };
Vector<CaregiverOptionBean> rgList = cMgr.listOption(myId, "REGION");
Vector<CaregiverOptionBean> tgList = cMgr.listOption(myId, "TARGET");
Vector<CaregiverOptionBean> tkList = cMgr.listOption(myId, "TASK");

String err = request.getParameter("err");
String msg = request.getParameter("msg");
String errMsg = null;
if (err != null) {
	if      ("open".equals(err))  errMsg = "이미 모집 중인 공고가 있습니다. 그 공고를 고치거나 마감한 뒤에 새로 올려 주세요.";
	else if ("date".equals(err))  errMsg = "가능 기간을 다시 확인해 주세요. 종료일은 시작일보다 늦거나 같아야 하고, 이미 지난 날짜는 쓸 수 없습니다.";
	else if ("type".equals(err))  errMsg = "돌봄 형태를 골라 주세요. 기타를 고르셨다면 내용을 50자 이내로 적어 주세요.";
	else if ("day".equals(err))   errMsg = "가능한 요일을 하나 이상 골라 주세요.";
	else if ("time".equals(err))  errMsg = "가능한 시각을 30분 단위로 고르고, 시작과 끝을 다르게 해 주세요. 근무는 최대 23시간 30분까지입니다.";
	else if ("pay".equals(err))   errMsg = "시간당 금액은 0원부터 1,000,000원까지 10원 단위로 적어 주세요. 안 적으시면 '협의 가능'을 골라 주세요.";
	else if ("save".equals(err))  errMsg = "저장하지 못했습니다. 잠시 뒤 다시 시도해 주세요.";
	else                          errMsg = "입력한 내용을 다시 확인해 주세요.";
}
%>
<% PageText pageTxt = new PageText("care/jobpost", "ADMIN".equals(session.getAttribute("typeKey"))); %>
<%@ include file="/inc/top.jsp" %>

<style>
main{width:840px;margin:0 auto;padding:30px 0 120px}
.row{display:flex;gap:14px}
.row .field{flex:1}
.time-row{display:flex;align-items:center;gap:10px}
.time-row select{flex:1}
.mylist{background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);overflow:hidden;margin-bottom:18px;box-shadow:0 5px 18px rgba(35,66,61,.035)}
.mylist h2{margin:0;padding:18px 24px;font-size:16px;border-bottom:1px solid var(--line)}
.mylist .r{display:flex;align-items:center;gap:14px;padding:16px 24px;border-bottom:1px solid #f0f4f3}
.mylist .r:last-child{border-bottom:0}
.mylist .t{flex:1}
.mylist .t b{font-size:15px;display:block;margin-bottom:4px}
.mylist .t small{font-size:13px;color:var(--sub)}
.mylist form{margin:0}
.chips{display:flex;flex-wrap:wrap;gap:6px}
.chips span{background:#f0f4f3;color:#6d7c79;border-radius:var(--r-pill);padding:5px 11px;font-size:12px}
.etc-input{margin-top:10px;display:none}
.etc-input.on{display:block}
</style>

<section class="page-head">
  <div class="page-head-inner">
    <div class="crumb">돌봄 찾기 &nbsp;›&nbsp; <b>구직 공고</b></div>
    <h1><%= edit != null ? pageTxt.text("care.jobpost.head.title.edit") : pageTxt.text("care.jobpost.head.title") %></h1>
    <p><%= pageTxt.text("care.jobpost.head.desc") %></p>
  </div>
</section>

<main>
<% if (errMsg != null) { %>
  <div class="notice-line" style="background:#fff;border:1px solid var(--danger);color:var(--danger)"><%=errMsg%></div>
<% } else if ("ok".equals(msg)) { %>
  <div class="notice-line">공고를 올렸습니다. 지금부터 보호자 검색에 나옵니다.</div>
<% } else if ("edit".equals(msg)) { %>
  <div class="notice-line">공고를 고쳤습니다.</div>
<% } else if ("close".equals(msg)) { %>
  <div class="notice-line">공고를 마감했습니다.</div>
<% } %>

  <div class="mylist">
    <h2><%= pageTxt.text("care.jobpost.mine.title") %></h2>
<% if (myPost.size() == 0) { %>
    <div class="r"><span class="t"><small><%= pageTxt.text("care.jobpost.mine.none") %></small></span></div>
<% } %>
<%
for (JobPostBean p : myPost) {
  StringBuilder dsb = new StringBuilder();
  String db = p.getDayBit();
  if (db != null && db.length() == 7) {
    for (int d = 0; d < 7; d++) if (db.charAt(d) == '1') { if (dsb.length() > 0) dsb.append(" · "); dsb.append(dayName[d]); }
  }
  String st = p.getStartTime() == null ? "" : p.getStartTime().substring(0, 5);
  String et = p.getEndTime()   == null ? "" : p.getEndTime().substring(0, 5);
  String ctype = "ONEDAY".equals(p.getCareType()) ? "하루" : "REGULAR".equals(p.getCareType()) ? "정기"
               : (p.getCareTypeEtc() != null && !"".equals(p.getCareTypeEtc()) ? p.getCareTypeEtc() : "기타");
  /* 공고에는 제목 칸이 없다. 요청서처럼 조건을 이어 붙여 제목을 만든다 */
  String title = (dsb.length() == 0 ? "요일 협의" : dsb.toString()) + " " + st + "~" + et
               + (rgList.size() > 0 ? " · " + rgList.get(0).getCodeValue() + (rgList.size() > 1 ? " 외 " + (rgList.size() - 1) : "") : "");
  String stCls = "OPEN".equals(p.getStatus()) ? "b-mint" : "b-gray";
  String stTx  = "OPEN".equals(p.getStatus()) ? "모집 중" : "CLOSED".equals(p.getStatus()) ? "마감" : "기간 지남";
%>
    <div class="r">
      <span class="badge <%=stCls%>"><%=stTx%></span>
      <span class="t"><b><%=h(title)%></b>
        <small><%=h(ctype)%> &nbsp;|&nbsp; <%=p.getStartDate()%> ~ <%=p.getEndDate()%> &nbsp;|&nbsp;
        <%= p.getPay() > 0 ? "시간당 " + String.format("%,d", p.getPay()) + "원" : "금액 협의" %></small></span>
<% if ("OPEN".equals(p.getStatus())) { %>
      <a class="btn btn-ghost btn-sm" href="?post_no=<%=p.getPostNo()%>">고치기</a>
      <form method="post" action="<%=request.getContextPath()%>/care/jobProc.jsp" onsubmit="return confirm('이 공고를 마감할까요?');">
        <input type="hidden" name="act" value="close">
        <input type="hidden" name="post_no" value="<%=p.getPostNo()%>">
        <button type="submit" class="btn btn-ghost btn-sm">마감</button>
      </form>
<% } %>
    </div>
<% } %>
  </div>

<% if (hasOpen && edit == null) { %>
  <div class="empty">
    <p><%= pageTxt.text("care.jobpost.open.title") %></p>
    <span><%= pageTxt.text("care.jobpost.open.desc") %></span>
  </div>
<% } else { %>
<%-- novalidate : 브라우저 기본 말풍선을 끄고, 아래 submit 검사가 하단 토스트로 알려 준다 (돌봄 요청서와 같은 방식) --%>
<form method="post" id="jobForm" action="<%=request.getContextPath()%>/care/jobProc.jsp" novalidate>
  <input type="hidden" name="act" value="<%= edit != null ? "update" : "insert" %>">
<% if (edit != null) { %>
  <input type="hidden" name="post_no" value="<%=edit.getPostNo()%>">
<% } %>
  <%-- 공고 제목 칸은 두지 않는다 (2026-09-28 팀장 결정).
       job_post 테이블에 제목 컬럼이 없고, 기능 설계서 CGV-06 의 입력 항목에도 없다. --%>

  <div class="form-sec">
    <h2><%= pageTxt.text("care.jobpost.term.title") %><span class="req">*</span></h2>
    <div class="field">
      <label>형태</label>
      <div class="seg">
        <label><input type="radio" name="care_type" value="REGULAR" <%= "REGULAR".equals(careType) ? "checked" : "" %>><span>정기</span></label>
        <label><input type="radio" name="care_type" value="ONEDAY" <%= "ONEDAY".equals(careType) ? "checked" : "" %>><span>하루</span></label>
        <label><input type="radio" name="care_type" value="ETC" <%= "ETC".equals(careType) ? "checked" : "" %>><span>기타</span></label>
      </div>
      <input type="text" class="text-input etc-input" id="typeEtc" name="care_type_etc" maxlength="50"
             value="<%=h(careTypeEtc)%>" placeholder="돌봄 형태를 직접 적어 주세요">
    </div>
    <div class="row" style="margin-top:14px">
      <div class="field"><label>시작일</label><input type="date" name="start_date" id="sd" value="<%=startDate%>"></div>
      <div class="field"><label>종료일</label><input type="date" name="end_date" id="ed" value="<%=endDate%>"></div>
    </div>
    <p class="hint"><%= pageTxt.text("care.jobpost.term.hint") %></p>
  </div>

  <div class="form-sec">
    <h2><%= pageTxt.text("care.jobpost.time.title") %><span class="req">*</span></h2>
    <p class="sh"><%= pageTxt.text("care.jobpost.time.desc") %></p>
    <%-- 형태가 하루면 이 칸을 숨긴다. 요일은 저장할 때 시작일의 요일로 정해진다 (jobProc.jsp) --%>
    <div class="field" id="dayField">
      <label>요일</label>
      <div class="day-grid">
<% for (int d = 0; d < 7; d++) { %>
        <label><input type="checkbox" name="day" value="<%=d%>" <%= dayBit.charAt(d) == '1' ? "checked" : "" %>><span><%=dayName[d]%></span></label>
<% } %>
      </div>
    </div>
    <div class="field" style="margin-top:18px">
      <label>시각</label>
      <div class="time-row">
        <select name="start_time" id="st"></select><span>부터</span>
        <select name="end_time" id="et"></select><span>까지</span>
      </div>
      <p class="hint"><%= pageTxt.text("care.jobpost.time.hint") %></p>
    </div>
  </div>

  <div class="form-sec">
    <h2><%= pageTxt.text("care.jobpost.pay.title") %><span class="req">*</span></h2>
    <div class="row">
      <div class="field">
        <label>시간당 금액 (원)</label>
        <input type="number" name="pay" id="pay" min="0" max="1000000" step="10" placeholder="예 : 15000" value="<%= pay > 0 ? String.valueOf(pay) : "" %>">
        <p class="hint"><%= pageTxt.text("care.jobpost.pay.hint") %></p>
      </div>
      <div class="field">
        <label>협의 여부</label>
        <select name="pay_nego" id="nego">
          <option value="Y" <%= "Y".equals(payNego) ? "selected" : "" %>>협의 가능</option>
          <option value="N" <%= !"Y".equals(payNego) ? "selected" : "" %>>협의 불가</option>
        </select>
      </div>
    </div>
  </div>

  <div class="form-sec">
    <h2><%= pageTxt.text("care.jobpost.profile.title") %></h2>
    <p class="sh"><%= pageTxt.text("care.jobpost.profile.desc") %></p>
    <div class="chips">
<% for (CaregiverOptionBean o : rgList) { %><span><%=h(o.getCodeValue())%></span><% } %>
<% for (CaregiverOptionBean o : tgList) {
     String v = o.getCodeValue();
     String tn = "SENIOR".equals(v) ? "어르신" : "DISABLED".equals(v) ? "장애가 있는 가족" : "INFANT".equals(v) ? "아이"
               : (o.getEtcText() != null && !"".equals(o.getEtcText()) ? o.getEtcText() : "기타"); %><span><%=h(tn)%></span><% } %>
<% for (CaregiverOptionBean o : tkList) {
     String tn = "기타".equals(o.getCodeValue()) && o.getEtcText() != null ? o.getEtcText() : o.getCodeValue(); %><span><%=h(tn)%></span><% } %>
    </div>
  </div>

  <div class="form-sec">
    <h2><%= pageTxt.text("care.jobpost.intro.title") %></h2>
    <div class="field">
      <textarea name="intro" rows="6" maxlength="2000" placeholder="어떤 돌봄을 주로 해 오셨는지, 어떤 조건이면 좋은지 적어 주세요."><%=h(intro)%></textarea>
    </div>
  </div>

  <div class="foot-bar">
    <div class="fi">
      <span class="msg"><%= pageTxt.text("care.jobpost.foot") %></span>
      <a class="btn btn-ghost" href="<%=request.getContextPath()%>/care/caregiverMypage.jsp?tab=post">취소</a>
      <button type="submit" class="btn btn-primary"><%= edit != null ? "고치기" : "공고 올리기" %></button>
    </div>
  </div>
</form>
<% } %>
</main>

<script>
(function(){
  var st=document.getElementById('st'), et=document.getElementById('et');
  if (!st) return;
  for (var m=0;m<1440;m+=30){
    var h=String(Math.floor(m/60)).padStart(2,'0'), i=String(m%60).padStart(2,'0');
    var v=h+':'+i+':00', t=h+':'+i;
    st.insertAdjacentHTML('beforeend','<option value="'+v+'">'+t+'</option>');
    et.insertAdjacentHTML('beforeend','<option value="'+v+'">'+t+'</option>');
  }
  st.value='<%=startTime%>'; et.value='<%=endTime%>';

  /* 기타를 고르면 직접 입력 칸이 열린다. 하루면 종료일을 시작일에 맞춘다 */
  var types=document.querySelectorAll('input[name=care_type]');
  var box=document.getElementById('typeEtc'), sd=document.getElementById('sd'), ed=document.getElementById('ed');
  function sync(){
    var v=document.querySelector('input[name=care_type]:checked');
    v = v ? v.value : '';
    box.classList.toggle('on', v==='ETC');
    if (v==='ONEDAY') ed.value = sd.value;
    ed.readOnly = (v==='ONEDAY');
    /* 하루면 요일 칸을 숨기고, 체크해 둔 값은 남겨 둔 채 보내지 않는다(disabled). 다시 정기로 바꾸면 그대로 돌아온다 */
    document.getElementById('dayField').style.display = (v==='ONEDAY') ? 'none' : '';
    document.querySelectorAll('input[name=day]').forEach(function(c){ c.disabled = (v==='ONEDAY'); });
  }
  types.forEach(function(r){ r.addEventListener('change', sync); });
  sd.addEventListener('change', sync);
  sync();

  /* 보내기 전 검사 — 서버(jobProc.jsp)에서도 똑같이 한 번 더 본다.
     막히면 하단 토스트로 알리고 그 칸을 주황색으로 표시한다 (toast · warnField 는 bottom.jsp, 돌봄 요청서와 같다) */
  document.getElementById('jobForm').addEventListener('submit', function(e){
    var f=this;
    function fail(el, msg){ e.preventDefault(); warnField(el, msg); }
    var today=new Date().toISOString().slice(0,10);
    if (!f.start_date.value) return fail(f.start_date, '시작일을 골라 주세요');
    if (!f.end_date.value) return fail(f.end_date, '종료일을 골라 주세요');
    if (f.end_date.value < f.start_date.value) return fail(f.end_date, '종료일이 시작일보다 앞이에요');
    if (f.end_date.value < today) return fail(f.end_date, '종료일이 지났어요. 오늘이나 그 뒤 날짜로 골라 주세요');
    var t=document.querySelector('input[name=care_type]:checked');
    if (t && t.value==='ETC' && f.care_type_etc.value.trim()==='') return fail(f.care_type_etc, '돌봄 형태를 직접 적어 주세요');
    if (!(t && t.value==='ONEDAY') && f.querySelectorAll('input[name=day]:checked').length===0) return fail(null, '요일 항목을 입력해주세요');
    /* 24시간 근무는 받지 않는다. 시작과 끝이 같으면 24시간이므로 막는다 (최대 23시간 30분) */
    if (f.start_time.value===f.end_time.value) return fail(f.end_time, '시작 시각과 종료 시각이 같아요. 근무는 최대 23시간 30분까지예요');
    var raw=f.pay.value, pay=raw==='' ? 0 : Number(raw);
    if (raw==='' && f.pay_nego.value!=='Y') return fail(f.pay, "시간당 금액을 적거나 '협의 가능'을 골라 주세요");
    if (!Number.isInteger(pay) || pay<0 || pay>1000000) return fail(f.pay, '시간당 금액은 0원부터 1,000,000원까지 적어 주세요');
    if (pay % 10 !== 0) return fail(f.pay, '시간당 금액은 10원 단위로 적어 주세요');
    /* 검사를 통과했으면 보내는 동안 버튼을 잠근다 — 빠르게 두 번 눌러 같은 공고가 두 번 올라가지 않게 (서버도 한 번 더 막는다) */
    var sb = f.querySelector('button[type=submit]');
    if (sb) { sb.setAttribute('data-t', sb.textContent); sb.disabled = true; sb.textContent = '보내는 중…'; }
  });
  window.addEventListener('pageshow', function(){          // 뒤로 가기로 돌아왔을 때 버튼이 잠겨 있지 않게
    var sb = document.querySelector('#jobForm button[type=submit]');
    if (sb && sb.getAttribute('data-t')) { sb.disabled = false; sb.textContent = sb.getAttribute('data-t'); }
  });
<% if (errMsg != null) { %>
  /* 서버에서 막혀 돌아온 경우에도 같은 하단 토스트로 한 번 더 알린다 (toast 는 페이지 맨 아래에서 정의된다) */
  window.addEventListener('load', function(){ toast('<%=js(errMsg)%>', true); });
<% } %>
})();
</script>

<%@ include file="/inc/bottom.jsp" %>
