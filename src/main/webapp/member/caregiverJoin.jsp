<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.care.*" %>
<%@ page import="careshare.common.*" %>
<%!
	/* 화면에 다시 찍는 값에서 HTML 을 막는다 */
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
/* ════════════════════════════════════════════════════════════════
   화면 3 · 돌보미 등록      담당 : 케어 ②
   기능 : CGV-01
   테이블 : caregiver, caregiver_option, upload_file
   ── 이 화면이 "긴 폼 틀"이다. 기관 가입(13), 대여 신청(12), 게시글 작성(20)이
      같은 구조(.form-sec 반복 + 하단 고정 버튼)를 쓴다.
   ── enctype 이 multipart 라 파라미터는 Proc 에서 multi.getParameter() 로 받는다.
   ── 반려(REJECTED)된 돌보미가 다시 열면 지난번에 낸 내용이 채워진 채로 나온다 (재신청).
   ── ?mode=edit 로 열면 승인 대기·승인된 돌보미가 가능 조건·지역·금액·소개를 고친다 (CGV-03).
      마이페이지(9-1)의 "프로필 고치기" 가 여기로 온다.
   ════════════════════════════════════════════════════════════════ */

request.setAttribute("menu",  "care");
request.setAttribute("title", "돌보미 등록");

// 돌보미 등록은 돌보미로 가입한 사람만 한다. 비회원은 회원가입(돌보미 선택)으로 보낸다
if (session.getAttribute("idKey") == null) {
	response.sendRedirect(request.getContextPath() + "/member/join.jsp");
	return;
}
if (!"CAREGIVER".equals((String)session.getAttribute("typeKey"))) {
	response.sendRedirect(request.getContextPath() + "/index.jsp");
	return;
}

MemberMgr mMgr = new MemberMgr();
MemberBean mBean = mMgr.getMember((String)session.getAttribute("idKey"));
if (mBean == null) {
	response.sendRedirect(request.getContextPath() + "/member/login.jsp");
	return;
}

// 이미 낸 사람은 등록 화면을 다시 열 수 없다. 반려된 경우만 고쳐서 다시 낸다
CaregiverMgr cMgr = new CaregiverMgr();
CaregiverBean old = cMgr.getCaregiver(mBean.getMemberId());
boolean reapply = false;
boolean edit = "edit".equals(request.getParameter("mode")) && old != null && !"REJECTED".equals(old.getApproveStatus());
if (old != null && !edit) {
	if ("REJECTED".equals(old.getApproveStatus())) {
		reapply = true;
	} else if ("PENDING".equals(old.getApproveStatus())) {
		response.sendRedirect(request.getContextPath() + "/index.jsp?approve=PENDING");
		return;
	} else {
		response.sendRedirect(request.getContextPath() + "/care/caregiverMypage.jsp");
		return;
	}
}

Vector<TagBean> sitTags = new TagMgr().listTag("SITUATION");   // 상황 태그 (관리자가 등록한 것만)

// 선택지 (caregiverProc.jsp 의 허용 목록과 같아야 한다)
// 할 수 있는 일은 요청서(requestForm.jsp)의 '필요한 도움' 과 글자가 똑같아야 추천 점수가 맞춰진다
String[][] targetOpt = { {"SENIOR","어르신"}, {"DISABLED","장애가 있는 가족"}, {"INFANT","아이"}, {"ETC","그 밖"} };
String[] taskOpt = { "식사 보조", "병원 동행", "투약 확인", "이동·외출 보조", "목욕·위생 보조", "말벗·산책",
                     "의사소통 보조", "간단한 가사", "야간 돌봄", "수유·이유식 보조", "등하원·외출 보조", "놀이·학습 보조", "기타" };
String[][] certOpt = { {"CARE","요양보호사"}, {"NURSE","간호조무사"}, {"SOCIAL","사회복지사"}, {"DEMENTIA","치매전문교육 이수"}, {"ETC","그 밖"} };
String[] regionOpt = { "해운대구","수영구","남구","동래구","연제구","부산진구","금정구","북구",
                       "사상구","사하구","강서구","서구","중구","동구","영도구","기장군" };
String[] dayName = { "월","화","수","목","금","토","일" };
String[] ageOpt = { "20대","30대","40대","50대","60대 이상" };

// 채워 둘 값 — 처음이면 기본값, 재신청이면 지난번 값
String gender = "F", ageRange = "50대", startTime = "09:00:00", endTime = "18:00:00";
String dayBit = "0000000", careerText = "", intro = "", payNego = "N", rejectReason = null;
int careerYear = 0, pay = 0;
Set<String> selTarget = new HashSet<String>(), selTask = new HashSet<String>(), selCert = new HashSet<String>(),
            selRegion = new HashSet<String>(), selExp = new HashSet<String>();
String targetEtc = "", taskEtc = "", certEtc = "";
boolean hasOldCert = false;

if (reapply || edit) {
	gender = old.getGender();  ageRange = old.getAgeRange();
	startTime = old.getStartTime();  endTime = old.getEndTime();
	dayBit = old.getDayBit();  careerYear = old.getCareerYear();
	careerText = old.getCareerText();  intro = old.getIntro();
	pay = old.getPay();  payNego = old.getPayNego();  rejectReason = reapply ? old.getRejectReason() : null;
	for (CaregiverOptionBean o : cMgr.listOption(old.getMemberId(), "TARGET")) {
		selTarget.add(o.getCodeValue());  if ("ETC".equals(o.getCodeValue())) targetEtc = o.getEtcText();
	}
	for (CaregiverOptionBean o : cMgr.listOption(old.getMemberId(), "TASK")) {
		selTask.add(o.getCodeValue());  if ("기타".equals(o.getCodeValue())) taskEtc = o.getEtcText();
	}
	for (CaregiverOptionBean o : cMgr.listOption(old.getMemberId(), "CERT")) {
		selCert.add(o.getCodeValue());  if ("ETC".equals(o.getCodeValue())) certEtc = o.getEtcText();
	}
	for (CaregiverOptionBean o : cMgr.listOption(old.getMemberId(), "REGION")) selRegion.add(o.getCodeValue());
	for (CaregiverOptionBean o : cMgr.listOption(old.getMemberId(), "EXP"))    selExp.add(o.getTagCode());
	hasOldCert = cMgr.hasFile(old.getMemberId(), "CERT");
}
if (gender == null) gender = "F";
if (ageRange == null) ageRange = "50대";
if (careerText == null) careerText = "";
if (intro == null) intro = "";
if (payNego == null) payNego = "N";
if (targetEtc == null) targetEtc = "";
if (taskEtc == null) taskEtc = "";
if (certEtc == null) certEtc = "";
if (dayBit == null || dayBit.length() != 7) dayBit = "0000000";
if (startTime == null) startTime = "09:00:00";
if (endTime == null) endTime = "18:00:00";
if (startTime.length() == 5) startTime += ":00";
if (endTime.length() == 5)   endTime += ":00";

// Proc 가 돌려보낸 오류 이유
String err = request.getParameter("err");
String errMsg = null;
if (err != null) {
	if      ("file".equals(err))     errMsg = "파일을 받지 못했습니다. 파일 한 개당 5MB 를 넘지 않는지 확인해 주세요.";
	else if ("photo".equals(err))    errMsg = "프로필 사진은 5MB 이하의 이미지 파일(jpg · png · gif · webp)만 올릴 수 있습니다.";
	else if ("certfile".equals(err)) errMsg = "자격증 사본은 자격을 고른 경우 꼭 올려야 하며, 5MB 이하의 이미지 또는 PDF 만 가능합니다.";
	else if ("region".equals(err))   errMsg = "활동 지역은 1개 이상 3개 이하로 골라 주세요.";
	else if ("target".equals(err))   errMsg = "돌볼 수 있는 대상을 하나 이상 골라 주세요.";
	else if ("task".equals(err))     errMsg = "할 수 있는 일을 하나 이상 골라 주세요.";
	else if ("day".equals(err))      errMsg = "가능한 요일을 하나 이상 골라 주세요.";
	else if ("time".equals(err))     errMsg = "가능한 시각을 30분 단위로 고르고, 시작과 끝을 다르게 해 주세요. 근무는 최대 23시간 30분까지입니다.";
	else if ("pay".equals(err))      errMsg = "시간당 희망 금액은 0원부터 1,000,000원까지 10원 단위로 적어 주세요. 안 적으시면 '협의 가능'을 체크해 주세요.";
	else if ("etc".equals(err))      errMsg = "'그 밖' 또는 '기타'를 골랐다면 내용을 50자 이내로 직접 적어 주세요.";
	else if ("agree".equals(err))    errMsg = "동의 항목 두 가지를 모두 체크해 주세요.";
	else if ("save".equals(err))     errMsg = "저장하지 못했습니다. 잠시 뒤 다시 시도해 주세요.";
	else                             errMsg = "입력한 내용을 다시 확인해 주세요.";
}
%>
<% PageText pageTxt = new PageText("member/caregiverjoin", "ADMIN".equals(session.getAttribute("typeKey"))); %>
<%@ include file="/inc/top.jsp" %>

<style>
main{width:840px;margin:0 auto;padding:30px 0 120px}
.row{display:flex;gap:14px}
.row > .field{flex:1}
.half{width:50%}
.time-row{display:flex;align-items:center;gap:10px}
.time-row select{flex:1}
.time-row span{color:var(--sub);font-size:14px}
.etc-input{margin-top:10px;display:none}
.etc-input.on{display:block}
.region-count{font-size:13px;color:var(--mint-dark);font-weight:700;margin-left:8px}
.agree-line{display:flex;align-items:center;gap:8px;font-size:14px;margin-top:10px;cursor:pointer}
</style>

<section class="page-head">
  <div class="page-head-inner">
    <div class="crumb">돌봄 찾기 &nbsp;›&nbsp; <b><%= edit ? "프로필 고치기" : "돌보미 등록" %></b></div>
    <h1><%= edit ? pageTxt.text("member.caregiverjoin.head.title.edit") : pageTxt.text("member.caregiverjoin.head.title") %></h1>
    <p><%= edit ? pageTxt.text("member.caregiverjoin.head.desc.edit") : pageTxt.text("member.caregiverjoin.head.desc") %></p>
  </div>
</section>

<main>
<% if (reapply) { %>
<div class="notice-line" style="background:#fff;border:1px solid var(--danger);color:var(--danger)">
  <%= pageTxt.text("member.caregiverjoin.reapply.title") %><%= (rejectReason == null || "".equals(rejectReason)) ? "" : " 사유 : " + h(rejectReason) %>
  <%= pageTxt.text("member.caregiverjoin.reapply.fix") %>
</div>
<% } %>
<% if (errMsg != null) { %>
<div class="notice-line" style="background:#fff;border:1px solid var(--danger);color:var(--danger)"><%= errMsg %></div>
<% } %>
<%-- novalidate : 브라우저 기본 말풍선을 끄고, 아래 submit 검사가 하단 토스트로 알려 준다 (돌봄 요청서와 같은 방식) --%>
<form method="post" enctype="multipart/form-data" id="cgvForm" novalidate
      action="<%=request.getContextPath()%>/care/caregiverProc.jsp">
<% if (edit) { %>
  <input type="hidden" name="mode" value="edit">
<% } %>

  <div class="form-sec">
    <h2><%= pageTxt.text("member.caregiverjoin.basic.title") %></h2>
    <p class="sh"><%= pageTxt.text("member.caregiverjoin.basic.desc") %></p>
    <div class="row">
      <div class="field">
        <label>이름</label>
        <input type="text" value="<%=h(mBean.getName())%>" readonly style="background:#f6f9f8">
      </div>
      <div class="field">
        <label>연락처</label>
        <input type="text" value="<%=h(mBean.getPhone())%>" readonly style="background:#f6f9f8">
      </div>
    </div>
    <div class="row" style="margin-top:14px">
      <div class="field">
        <label>성별<span class="req">*</span></label>
        <div class="choice-grid" style="grid-template-columns: 1fr 1fr;">
          <label><input type="radio" name="gender" value="F" <%= !"M".equals(gender) ? "checked" : "" %> <%= edit ? "disabled" : "" %>><span>여성</span></label>
          <label><input type="radio" name="gender" value="M" <%= "M".equals(gender) ? "checked" : "" %> <%= edit ? "disabled" : "" %>><span>남성</span></label>
        </div>
      </div>
      <div class="field">
        <label>연령대<span class="req">*</span></label>
        <select name="age_range" <%= edit ? "disabled" : "" %> style="width:100%; height:42px; border:1px solid var(--line); border-radius:var(--r-sm); padding:0 12px;">
<% for (String a : ageOpt) { %>
          <option value="<%=a%>" <%= a.equals(ageRange) ? "selected" : "" %>><%=a%></option>
<% } %>
        </select>
      </div>
    </div>
  </div>

  <div class="form-sec">
    <h2><%= pageTxt.text("member.caregiverjoin.target.title") %><span class="req">*</span></h2>
    <p class="sh"><%= pageTxt.text("member.caregiverjoin.target.desc") %></p>
    <div class="choice-grid">
<% for (String[] t : targetOpt) { %>
      <label><input type="checkbox" name="target" value="<%=t[0]%>" <%= selTarget.contains(t[0]) ? "checked" : "" %>><span><%=t[1]%></span></label>
<% } %>
    </div>
    <input type="text" class="text-input etc-input" id="targetEtc" name="target_etc" maxlength="50"
           value="<%=h(targetEtc)%>" placeholder="돌볼 수 있는 대상을 직접 적어 주세요">
  </div>

  <div class="form-sec">
    <h2><%= pageTxt.text("member.caregiverjoin.task.title") %><span class="req">*</span></h2>
    <p class="sh"><%= pageTxt.text("member.caregiverjoin.task.desc") %></p>
    <div class="choice-grid">
<% for (String t : taskOpt) { %>
      <label><input type="checkbox" name="task" value="<%=t%>" <%= selTask.contains(t) ? "checked" : "" %>><span><%=t%></span></label>
<% } %>
    </div>
    <input type="text" class="text-input etc-input" id="taskEtc" name="task_etc" maxlength="50"
           value="<%=h(taskEtc)%>" placeholder="할 수 있는 일을 직접 적어 주세요">
  </div>

  <div class="form-sec">
    <h2><%= pageTxt.text("member.caregiverjoin.time.title") %><span class="req">*</span></h2>
    <p class="sh"><%= pageTxt.text("member.caregiverjoin.time.desc") %></p>

    <div class="field">
      <label>요일</label>
      <div class="day-grid">
<% for (int d = 0; d < 7; d++) { %>
        <label><input type="checkbox" name="day" value="<%=d%>" <%= dayBit.charAt(d) == '1' ? "checked" : "" %>><span><%=dayName[d]%></span></label>
<% } %>
      </div>
      <p class="hint"><%= pageTxt.text("member.caregiverjoin.time.dayhint") %></p>
    </div>

    <div class="field" style="margin-top:18px">
      <label>시각</label>
      <div class="time-row">
        <select name="start_time" id="st"></select>
        <span>부터</span>
        <select name="end_time" id="et"></select>
        <span>까지</span>
      </div>
      <p class="hint"><%= pageTxt.text("member.caregiverjoin.time.hint") %></p>
    </div>
  </div>

  <div class="form-sec">
    <h2><%= pageTxt.text("member.caregiverjoin.region.title") %><span class="req">*</span></h2>
    <p class="sh"><%= pageTxt.text("member.caregiverjoin.region.desc") %><span class="region-count" id="regionCount">0 / 3</span></p>
    <div class="choice-grid" id="regionGrid">
<% for (String r : regionOpt) { %>
      <label><input type="checkbox" name="region" value="<%=r%>" <%= selRegion.contains(r) ? "checked" : "" %>><span><%=r%></span></label>
<% } %>
    </div>
  </div>

<% if (!edit) { %>
  <div class="form-sec">
    <h2><%= pageTxt.text("member.caregiverjoin.exp.title") %></h2>
    <p class="sh"><%= pageTxt.text("member.caregiverjoin.exp.desc") %></p>
    <div class="choice-grid">
<% for (TagBean t : sitTags) { %>
      <label><input type="checkbox" name="exp" value="<%=t.getTagCode()%>" <%= selExp.contains(t.getTagCode()) ? "checked" : "" %>><span><%=h(t.getTagName())%></span></label>
<% } %>
    </div>
  </div>
<% } %>

  <div class="form-sec">
    <h2><%= pageTxt.text("member.caregiverjoin.cert.title") %></h2>
    <p class="sh"><%= pageTxt.text("member.caregiverjoin.cert.desc") %></p>
    <div class="row">
      <div class="field">
        <label>돌봄 경력 (년)</label>
        <input type="number" name="career_year" min="0" max="50" placeholder="예 : 5" value="<%= careerYear > 0 ? String.valueOf(careerYear) : "" %>">
      </div>
      <div class="field">
        <label>시간당 희망 금액 (원)<span class="req">*</span></label>
        <input type="number" name="pay" min="0" max="1000000" step="10" placeholder="예 : 15000" value="<%= pay > 0 ? String.valueOf(pay) : "" %>">
        <p class="hint"><%= pageTxt.text("member.caregiverjoin.pay.hint") %></p>
        <label><input type="checkbox" name="pay_nego" value="Y" <%= "Y".equals(payNego) ? "checked" : "" %>>협의 가능</label>
      </div>
    </div>
    <div class="field" style="margin-top:14px">
      <label>보유 자격</label>
      <div class="choice-grid">
<% for (String[] c : certOpt) { %>
        <label><input type="checkbox" name="cert" value="<%=c[0]%>" <%= selCert.contains(c[0]) ? "checked" : "" %>><span><%=c[1]%></span></label>
<% } %>
      </div>
      <input type="text" class="text-input etc-input" id="certEtc" name="cert_etc" maxlength="50"
             value="<%=h(certEtc)%>" placeholder="보유 자격을 직접 적어 주세요">
    </div>
    <div class="field" style="margin-top:16px">
      <label>자격증 사본<span class="req" id="certReq" style="display:none">자격을 골랐다면 필수</span></label>
      <div class="file-box">
        <input type="file" name="certFile" accept="image/*,.pdf">
        <p><%= pageTxt.text("member.caregiverjoin.cert.filehint") %><%= hasOldCert ? " · " + pageTxt.text("member.caregiverjoin.cert.fileold") : "" %></p>
      </div>
    </div>
    <div class="field" style="margin-top:14px">
      <label>주요 경력</label>
      <input type="text" name="career_text" maxlength="500" value="<%=h(careerText)%>" placeholder="예 : ○○요양원 요양보호사 3년, 가정 방문 요양 2년">
    </div>
  </div>

  <div class="form-sec">
    <h2><%= pageTxt.text("member.caregiverjoin.intro.title") %></h2>
    <p class="sh"><%= pageTxt.text("member.caregiverjoin.intro.desc") %></p>
    <div class="field">
      <textarea name="intro" rows="6" placeholder="어떤 돌봄을 해 오셨는지, 어떤 점을 특히 신경 쓰시는지 적어 주세요."><%=h(intro)%></textarea>
    </div>
    <div class="field" style="margin-top:14px">
      <label>프로필 사진</label>
      <div class="file-box">
        <input type="file" name="photo" accept="image/*">
        <p><%= pageTxt.text("member.caregiverjoin.photo.hint") %></p>
      </div>
    </div>
  </div>

<% if (!edit) { %>
  <div class="form-sec">
    <h2><%= pageTxt.text("member.caregiverjoin.agree.title") %><span class="req">*</span></h2>
    <label class="agree-line"><input type="checkbox" name="agree1" value="Y">입력한 내용이 사실임을 확인합니다.</label>
    <label class="agree-line"><input type="checkbox" name="agree2" value="Y">신뢰 등급 규칙(후기·매칭 이력에 따라 등급이 바뀌는 것)을 확인했습니다.</label>
  </div>
<% } %>

  <div class="foot-bar">
    <div class="fi">
      <span class="msg"><%= edit ? pageTxt.text("member.caregiverjoin.foot.edit") : pageTxt.text("member.caregiverjoin.foot") %></span>
      <a class="btn btn-ghost" href="<%=request.getContextPath()%>/<%= edit ? "care/caregiverMypage.jsp" : "index.jsp" %>">취소</a>
      <button type="submit" class="btn btn-primary"><%= edit ? "고치기" : reapply ? "다시 신청하기" : "등록하기" %></button>
    </div>
  </div>
</form>
</main>

<script>
/* 30분 단위 시각 목록을 만든다. 손으로 96줄을 쓰지 않는다. */
(function(){
  var st = document.getElementById('st'), et = document.getElementById('et');
  for (var m = 0; m < 1440; m += 30) {
    var h = String(Math.floor(m/60)).padStart(2,'0');
    var i = String(m%60).padStart(2,'0');
    var v = h + ':' + i + ':00', t = h + ':' + i;
    st.insertAdjacentHTML('beforeend', '<option value="'+v+'">'+t+'</option>');
    et.insertAdjacentHTML('beforeend', '<option value="'+v+'">'+t+'</option>');
  }
  st.value = '<%=startTime%>';
  et.value = '<%=endTime%>';
})();

/* 활동 지역은 3개까지 — 3개가 차면 나머지는 잠근다 */
(function(){
  var boxes = document.querySelectorAll('#regionGrid input[name=region]');
  var cnt = document.getElementById('regionCount');
  function sync(){
    var n = document.querySelectorAll('#regionGrid input[name=region]:checked').length;
    cnt.textContent = n + ' / 3';
    boxes.forEach(function(b){ if (!b.checked) b.disabled = (n >= 3); });
  }
  boxes.forEach(function(b){ b.addEventListener('change', sync); });
  sync();
})();

/* "그 밖" · "기타" 를 고르면 직접 입력 칸이 열린다 */
function bindEtc(name, value, boxId){
  var box = document.getElementById(boxId);
  var inputs = document.querySelectorAll('input[name=' + name + ']');
  function sync(){
    var on = false;
    inputs.forEach(function(i){ if (i.value === value && i.checked) on = true; });
    box.classList.toggle('on', on);
  }
  inputs.forEach(function(i){ i.addEventListener('change', sync); });
  sync();
}
bindEtc('target', 'ETC', 'targetEtc');
bindEtc('task', '기타', 'taskEtc');
bindEtc('cert', 'ETC', 'certEtc');

/* 자격을 하나라도 골랐으면 자격증 사본이 필요하다는 표시 */
(function(){
  var inputs = document.querySelectorAll('input[name=cert]');
  var req = document.getElementById('certReq');
  function sync(){
    var any = false;
    inputs.forEach(function(i){ if (i.checked) any = true; });
    req.style.display = any ? 'inline' : 'none';
  }
  inputs.forEach(function(i){ i.addEventListener('change', sync); });
  sync();
})();

/* 보내기 전 검사 — 서버(caregiverProc.jsp)에서도 똑같이 한 번 더 본다.
   막히면 하단 토스트로 알리고 그 칸을 주황색으로 표시한다 (toast · warnField 는 bottom.jsp, 돌봄 요청서와 같다) */
var HAS_OLD_CERT = <%= hasOldCert %>;
document.getElementById('cgvForm').addEventListener('submit', function(e){
  var f = this;
  function checked(n){ return f.querySelectorAll('input[name=' + n + ']:checked').length; }
  function val(n){ return (f.elements[n] ? f.elements[n].value : '').trim(); }
  function fail(el, msg){ e.preventDefault(); warnField(el, msg); }      // el 이 null 이면 토스트만

  if (checked('target') === 0)   return fail(null, '돌볼 수 있는 대상을 하나 이상 골라 주세요');
  if (checked('task') === 0)     return fail(null, '할 수 있는 일을 하나 이상 골라 주세요');
  if (checked('day') === 0)      return fail(null, '가능한 요일을 하나 이상 골라 주세요');
  /* 24시간 근무는 받지 않는다. 시작과 끝이 같으면 24시간이므로 막는다 (최대 23시간 30분) */
  if (f.start_time.value === f.end_time.value) return fail(f.end_time, '시작 시각과 종료 시각이 같아요. 근무는 최대 23시간 30분까지예요');
  var r = checked('region');
  if (r === 0 || r > 3)          return fail(null, '활동 지역은 1개 이상 3개 이하로 골라 주세요');

  var etcs = [['target','ETC','target_etc'], ['task','기타','task_etc'], ['cert','ETC','cert_etc']];
  for (var k = 0; k < etcs.length; k++) {
    var on = f.querySelector('input[name=' + etcs[k][0] + '][value="' + etcs[k][1] + '"]:checked');
    if (on && val(etcs[k][2]) === '') return fail(f.elements[etcs[k][2]], "'그 밖' 또는 '기타'를 골랐다면 내용을 직접 적어 주세요");
  }

  /* 희망 금액 — 10원 단위, 0 ~ 1,000,000원 */
  var raw = val('pay'), pay = raw === '' ? 0 : Number(raw);
  if (raw === '' && !f.pay_nego.checked) return fail(f.pay, "시간당 희망 금액을 적거나 '협의 가능'을 체크해 주세요");
  if (!Number.isInteger(pay) || pay < 0 || pay > 1000000) return fail(f.pay, '희망 금액은 0원부터 1,000,000원까지 적어 주세요');
  if (pay % 10 !== 0)            return fail(f.pay, '희망 금액은 10원 단위로 적어 주세요');

  var limit = 5 * 1024 * 1024;
  var photo = f.photo.files[0], cert = f.certFile.files[0];
  if (photo && (photo.size > limit || photo.type.indexOf('image/') !== 0)) return fail(f.photo, '프로필 사진은 5MB 이하의 이미지만 올릴 수 있습니다');
  if (cert && (cert.size > limit || !(cert.type.indexOf('image/') === 0 || cert.type === 'application/pdf')))
    return fail(f.certFile, '자격증 사본은 5MB 이하의 이미지 또는 PDF 만 올릴 수 있습니다');
  if (checked('cert') > 0 && !cert && !HAS_OLD_CERT) return fail(f.certFile, '보유 자격이 있으면 자격증 사본을 올려 주세요');

  if (f.agree1 && (!f.agree1.checked || !f.agree2.checked)) return fail(null, '동의 항목 두 가지를 모두 체크해 주세요');
});
<% if (errMsg != null) { %>
/* 서버에서 막혀 돌아온 경우에도 같은 하단 토스트로 한 번 더 알린다 (toast 는 페이지 맨 아래에서 정의된다) */
window.addEventListener('load', function(){ toast('<%=js(errMsg)%>', true); });
<% } %>
</script>

<%@ include file="/inc/bottom.jsp" %>
