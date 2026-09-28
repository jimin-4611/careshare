<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.care.*" %>
<%
/* 화면 9 · 구직 공고 등록   담당 : 케어 ②
   기능 : JOB-01 ~ JOB-03 / 테이블 : job_post, caregiver
   ── 돌보미 등록(화면 3)이 "내가 할 수 있는 조건"이라면, 공고는 "지금 이 기간에 구한다"는 글이다.
      기본값은 돌보미 등록 내용에서 가져오고, 이 공고에서만 다르게 할 부분을 고친다. */
request.setAttribute("menu",  "care");
request.setAttribute("title", "구직 공고");
if (session.getAttribute("idKey") == null) { response.sendRedirect(request.getContextPath()+"/member/login.jsp"); return; }
/* TODO (케어 ②)
   JobMgr mgr = new JobMgr();
   CaregiverBean me = mgr.getCaregiver(idKey);            // 기본값 채우기
   Vector<JobPostBean> myPost = mgr.listByCaregiver(idKey); */
%>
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
</style>

<section class="page-head">
  <div class="page-head-inner">
    <div class="crumb">돌봄 찾기 &nbsp;›&nbsp; <b>구직 공고</b></div>
    <h1>구직 공고 올리기</h1>
    <p>지금 구하고 계신 조건을 올리시면 보호자 검색에 나옵니다.</p>
  </div>
</section>

<main>
  <div class="mylist">
    <h2>내 공고</h2>
    <%-- TODO : for (JobPostBean p : myPost) { ... } --%>
    <div class="r">
      <span class="badge b-mint">모집 중</span>
      <span class="t"><b>평일 오전 주간 돌봄 · 해운대구</b>
        <small>월 · 수 · 금 &nbsp;09:00 ~ 18:00 &nbsp;|&nbsp; 2026-10-01 ~ 12-31 &nbsp;|&nbsp; 시간당 15,000원</small></span>
      <a class="btn btn-ghost btn-sm" href="?post_no=7">고치기</a>
      <a class="btn btn-ghost btn-sm" href="<%=request.getContextPath()%>/care/jobProc.jsp?post_no=7&act=close">마감</a>
    </div>
  </div>

<form method="post" action="<%=request.getContextPath()%>/care/jobProc.jsp">
  <div class="form-sec">
    <h2>공고 제목<span class="req">*</span></h2>
    <p class="sh">어떤 돌봄을 구하시는지 한 줄로 적어 주세요.</p>
    <div class="field">
      <input type="text" name="title" maxlength="60" placeholder="예 : 평일 오전 어르신 주간 돌봄 구합니다 · 해운대구">
    </div>
  </div>

  <div class="form-sec">
    <h2>기간과 형태<span class="req">*</span></h2>
    <div class="field">
      <label>형태</label>
      <div class="seg">
        <label><input type="radio" name="post_type" value="REGULAR" checked><span>정기</span></label>
        <label><input type="radio" name="post_type" value="TEMP"><span>단기</span></label>
        <label><input type="radio" name="post_type" value="ONCE"><span>하루</span></label>
      </div>
    </div>
    <div class="row" style="margin-top:14px">
      <div class="field"><label>시작일</label><input type="date" name="start_date"></div>
      <div class="field"><label>종료일</label><input type="date" name="end_date"></div>
    </div>
  </div>

  <div class="form-sec">
    <h2>가능한 요일과 시각<span class="req">*</span></h2>
    <p class="sh">돌보미 등록에 적으신 값이 기본으로 들어갑니다. 이 공고에서만 다르게 하실 수 있습니다.</p>
    <div class="field">
      <label>요일</label>
      <div class="day-grid">
        <label><input type="checkbox" name="day" value="0"><span>월</span></label>
        <label><input type="checkbox" name="day" value="1"><span>화</span></label>
        <label><input type="checkbox" name="day" value="2"><span>수</span></label>
        <label><input type="checkbox" name="day" value="3"><span>목</span></label>
        <label><input type="checkbox" name="day" value="4"><span>금</span></label>
        <label><input type="checkbox" name="day" value="5"><span>토</span></label>
        <label><input type="checkbox" name="day" value="6"><span>일</span></label>
      </div>
    </div>
    <div class="field" style="margin-top:18px">
      <label>시각</label>
      <div class="time-row">
        <select name="start_time" id="st"></select><span>부터</span>
        <select name="end_time" id="et"></select><span>까지</span>
      </div>
      <p class="hint">끝나는 시각이 시작보다 이르면 자정을 넘은 것으로 봅니다(야간 돌봄).</p>
    </div>
  </div>

  <div class="form-sec">
    <h2>희망 금액<span class="req">*</span></h2>
    <div class="row">
      <div class="field">
        <label>시간당 금액 (원)</label>
        <input type="number" name="hope_pay" step="1000" placeholder="예 : 15000">
      </div>
      <div class="field">
        <label>협의 여부</label>
        <select name="negotiable"><option value="Y">협의 가능</option><option value="N">협의 불가</option></select>
      </div>
    </div>
  </div>

  <div class="form-sec">
    <h2>하고 싶은 말</h2>
    <div class="field">
      <textarea name="content" rows="6" placeholder="어떤 돌봄을 주로 해 오셨는지, 어떤 조건이면 좋은지 적어 주세요."></textarea>
    </div>
  </div>

  <div class="foot-bar">
    <div class="fi">
      <span class="msg">올리시면 바로 검색에 나옵니다. 동시에 올릴 수 있는 공고는 3개까지입니다.</span>
      <a class="btn btn-ghost" href="<%=request.getContextPath()%>/care/home.jsp">취소</a>
      <button type="submit" class="btn btn-primary">공고 올리기</button>
    </div>
  </div>
</form>
</main>

<script>
(function(){
  var st=document.getElementById('st'), et=document.getElementById('et');
  for (var m=0;m<1440;m+=30){
    var h=String(Math.floor(m/60)).padStart(2,'0'), i=String(m%60).padStart(2,'0');
    var v=h+':'+i+':00', t=h+':'+i;
    st.insertAdjacentHTML('beforeend','<option value="'+v+'">'+t+'</option>');
    et.insertAdjacentHTML('beforeend','<option value="'+v+'">'+t+'</option>');
  }
  st.value='09:00:00'; et.value='18:00:00';
})();
</script>

<%@ include file="/inc/bottom.jsp" %>
