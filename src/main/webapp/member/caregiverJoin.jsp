<%@page import="careshare.common.MemberBean"%>
<%@page import="careshare.common.MemberMgr"%>
<%@page import="careshare.common.TagBean"%>
<%@page import="careshare.common.TagMgr"%>
<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.care.*" %>
<%
/* ════════════════════════════════════════════════════════════════
   화면 3 · 돌보미 등록      담당 : 케어 ②
   기능 : CGV-01, CGV-03
   테이블 : caregiver, caregiver_option, upload_file
   ── 이 화면이 "긴 폼 틀"이다. 기관 가입(13), 대여 신청(12), 게시글 작성(20)이
      같은 구조(.form-sec 반복 + 하단 고정 버튼)를 쓴다.
   ── enctype 이 multipart 라 파라미터는 전부 multi.getParameter() 로 받는다.
   ════════════════════════════════════════════════════════════════ */

request.setAttribute("menu",  "care");
request.setAttribute("title", "돌보미 등록");

if (session.getAttribute("idKey") == null) {
	response.sendRedirect(request.getContextPath() + "/member/login.jsp");
	return;
}
// TODO (케어 ②)
TagMgr tMgr = new TagMgr();
Vector<TagBean> sitTags = tMgr.listTag("SITUATION");   // 상황 태그 (관리자가 등록한 것만)

MemberMgr mMgr = new MemberMgr(); 
MemberBean mBean = mMgr.getMember((String)session.getAttribute("idKey"));  
if (mBean == null) {
    response.sendRedirect(request.getContextPath() + "/member/login.jsp");
    return;
}
%>
<%@ include file="/inc/top.jsp" %>

<style>
main{width:840px;margin:0 auto;padding:30px 0 120px}
.row{display:flex;gap:14px}
.row > .field{flex:1}
.half{width:50%}
.time-row{display:flex;align-items:center;gap:10px}
.time-row select{flex:1}
.time-row span{color:var(--sub);font-size:14px}
</style>

<section class="page-head">
  <div class="page-head-inner">
    <div class="crumb">돌봄 찾기 &nbsp;›&nbsp; <b>돌보미 등록</b></div>
    <h1>돌보미로 등록하기</h1>
    <p>등록하시면 보호자가 조건에 맞는 분을 찾을 때 프로필이 추천됩니다.</p>
  </div>
</section>

<main>
<form method="post" enctype="multipart/form-data"
      action="<%=request.getContextPath()%>/care/caregiverProc.jsp">

  <div class="form-sec">
    <h2>기본 정보</h2>
    <p class="sh">회원 정보에서 가져온 값입니다. 여기서 고칠 수 없습니다.</p>
    <div class="row">
      <div class="field">
        <label>이름</label>
        <input type="text" value="<%=mBean.getName()%>" readonly style="background:#f6f9f8">
      </div>
      <div class="field">
        <label>연락처</label>
        <input type="text" value="<%=mBean.getPhone()%>" readonly style="background:#f6f9f8">
      </div>
    </div>
    <div class="row" style="margin-top:14px">
      <div class="field">
        <label>성별<span class="req">*</span></label>
        <div class="choice-grid" style="grid-template-columns: 1fr 1fr;">
          <label><input type="radio" name="gender" value="F" checked><span>여성</span></label>
          <label><input type="radio" name="gender" value="M"><span>남성</span></label>
        </div>
      </div>
      <div class="field">
        <label>연령대<span class="req">*</span></label>
        <select name="age_range" style="width:100%; height:42px; border:1px solid var(--line); border-radius:var(--r-sm); padding:0 12px;">
          <option value="20대">20대</option>
          <option value="30대">30대</option>
          <option value="40대">40대</option>
          <option value="50대" selected>50대</option>
          <option value="60대 이상">60대 이상</option>
        </select>
      </div>
    </div>
  </div>

  <div class="form-sec">
    <h2>돌볼 수 있는 대상<span class="req">*</span></h2>
    <p class="sh">여러 개를 고를 수 있습니다.</p>
    <div class="choice-grid">
      <label><input type="checkbox" name="target" value="SENIOR"><span>어르신</span></label>
      <label><input type="checkbox" name="target" value="DISABLED"><span>장애가 있는 가족</span></label>
      <label><input type="checkbox" name="target" value="INFANT"><span>아이</span></label>
      <label><input type="checkbox" name="target" value="ETC"><span>그 밖</span></label>
    </div>
  </div>

  <div class="form-sec">
    <h2>할 수 있는 일<span class="req">*</span></h2>
    <p class="sh">보호자가 필요하다고 적은 항목과 비교해서 추천 점수가 매겨집니다.</p>
    <div class="choice-grid">
      <label><input type="checkbox" name="task" value="식사 보조"><span>식사 보조</span></label>
      <label><input type="checkbox" name="task" value="병원 동행"><span>병원 동행</span></label>
      <label><input type="checkbox" name="task" value="투약 확인"><span>투약 확인</span></label>
      <label><input type="checkbox" name="task" value="이동·외출 보조"><span>이동·외출 보조</span></label>
      <label><input type="checkbox" name="task" value="목욕·위생"><span>목욕·위생</span></label>
      <label><input type="checkbox" name="task" value="집안 정리"><span>집안 정리</span></label>
      <label><input type="checkbox" name="task" value="말벗·산책"><span>말벗·산책</span></label>
      <label><input type="checkbox" name="task" value="야간 돌봄"><span>야간 돌봄</span></label>
    </div>
  </div>

  <div class="form-sec">
    <h2>가능한 요일과 시각<span class="req">*</span></h2>
    <p class="sh">보호자 요청과 겹치는 만큼 점수가 올라갑니다. 30분 단위로 고릅니다.</p>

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
      <p class="hint">체크한 요일이 월화수목금토일 순서의 비트 문자열로 저장됩니다. 예 : 월·수·금 → 1010100</p>
    </div>

    <div class="field" style="margin-top:18px">
      <label>시각</label>
      <div class="time-row">
        <select name="start_time" id="st"></select>
        <span>부터</span>
        <select name="end_time" id="et"></select>
        <span>까지</span>
      </div>
      <p class="hint">끝나는 시각이 시작보다 이르면 자정을 넘은 것으로 봅니다. 예 : 22:00 부터 06:00 까지 = 야간 돌봄</p>
    </div>
  </div>

  <div class="form-sec">
    <h2>활동 지역<span class="req">*</span></h2>
    <p class="sh">부산광역시 안에서만 고를 수 있습니다. 여러 구를 고를 수 있습니다.</p>
    <div class="choice-grid">
      <label><input type="checkbox" name="region" value="해운대구"><span>해운대구</span></label>
      <label><input type="checkbox" name="region" value="수영구"><span>수영구</span></label>
      <label><input type="checkbox" name="region" value="남구"><span>남구</span></label>
      <label><input type="checkbox" name="region" value="동래구"><span>동래구</span></label>
      <label><input type="checkbox" name="region" value="연제구"><span>연제구</span></label>
      <label><input type="checkbox" name="region" value="부산진구"><span>부산진구</span></label>
      <label><input type="checkbox" name="region" value="금정구"><span>금정구</span></label>
      <label><input type="checkbox" name="region" value="북구"><span>북구</span></label>
      <label><input type="checkbox" name="region" value="사상구"><span>사상구</span></label>
      <label><input type="checkbox" name="region" value="사하구"><span>사하구</span></label>
      <label><input type="checkbox" name="region" value="강서구"><span>강서구</span></label>
      <label><input type="checkbox" name="region" value="서구"><span>서구</span></label>
      <label><input type="checkbox" name="region" value="중구"><span>중구</span></label>
      <label><input type="checkbox" name="region" value="동구"><span>동구</span></label>
      <label><input type="checkbox" name="region" value="영도구"><span>영도구</span></label>
      <label><input type="checkbox" name="region" value="기장군"><span>기장군</span></label>
    </div>
  </div>

  <div class="form-sec">
    <h2>돌봄 경험</h2>
    <p class="sh">겪어 보신 상황을 고르시면 같은 상황의 요청에서 15점까지 더 받습니다.
       매칭이 끝날 때마다 자동으로도 쌓입니다.</p>
    <%-- TODO : for (TagBean t : sitTags) { ... } --%>
    <div class="choice-grid">
    <% 
    	for (TagBean t : sitTags) {
    %>		
      <label><input type="checkbox" name="exp" value="<%=t.getTagCode()%>"><span><%=t.getTagName()%></span></label>
    
    <%}%>
<!--  <label><input type="checkbox" name="exp" value="1"><span>치매 초기</span></label>
      <label><input type="checkbox" name="exp" value="2"><span>거동 불편</span></label>
      <label><input type="checkbox" name="exp" value="3"><span>퇴원 후 회복기</span></label>
      <label><input type="checkbox" name="exp" value="4"><span>재활 중</span></label>
      <label><input type="checkbox" name="exp" value="5"><span>와상 상태</span></label>
      <label><input type="checkbox" name="exp" value="6"><span>혼자 계심</span></label>
-->      
    </div>
  </div>

  <div class="form-sec">
    <h2>자격과 경력</h2>
    <p class="sh">자격증 사본은 관리자만 확인합니다. 다른 회원에게는 보이지 않습니다.</p>
    <div class="row">
      <div class="field">
        <label>돌봄 경력 (년)</label>
        <input type="number" name="career_year" min="0" max="50" placeholder="예 : 5">
      </div>
      <div class="field">
        <label>시간당 희망 금액 (원)<span class="req">*</span></label>
        <input type="number" name="pay" min="0" step="1000" placeholder="예 : 15000">
        <label><input type="checkbox" name="pay_nego" value="Y">협의 가능</label>
      </div>
    </div>
    <div class="field" style="margin-top:14px">
      <label>보유 자격</label>
      <div class="choice-grid">
        <label><input type="checkbox" name="cert" value="CARE"><span>요양보호사</span></label>
        <label><input type="checkbox" name="cert" value="NURSE"><span>간호조무사</span></label>
        <label><input type="checkbox" name="cert" value="SOCIAL"><span>사회복지사</span></label>
        <label><input type="checkbox" name="cert" value="DEMENTIA"><span>치매전문교육 이수</span></label>
        <label><input type="checkbox" name="cert" value="ETC"><span>그 밖</span></label>
      </div>
    </div>
    <div class="field" style="margin-top:16px">
      <label>자격증 사본</label>
      <div class="file-box">
        <input type="file" name="certFile" accept="image/*,.pdf">
        <p>이미지 또는 PDF · 한 개당 5MB 까지</p>
      </div>
    </div>
    <div class="field" style="margin-top:14px">
      <label>주요 경력</label>
      <input type="text" name="career_text" placeholder="예 : ○○요양원 요양보호사 3년, 가정 방문 요양 2년">
    </div>
  </div>

  <div class="form-sec">
    <h2>자기소개</h2>
    <p class="sh">보호자가 프로필에서 가장 먼저 읽는 부분입니다.</p>
    <div class="field">
      <textarea name="intro" rows="6" placeholder="어떤 돌봄을 해 오셨는지, 어떤 점을 특히 신경 쓰시는지 적어 주세요."></textarea>
    </div>
    <div class="field" style="margin-top:14px">
      <label>프로필 사진</label>
      <div class="file-box">
        <input type="file" name="photo" accept="image/*">
        <p>넣지 않으시면 이름 첫 글자가 대신 표시됩니다</p>
      </div>
    </div>
  </div>

  <div class="foot-bar">
    <div class="fi">
      <span class="msg">등록 후 관리자 승인이 완료되면 추천 대상이 됩니다. 언제든 쉬어가기로 바꿀 수 있습니다.</span>
      <a class="btn btn-ghost" href="<%=request.getContextPath()%>/index.jsp">취소</a>
      <button type="submit" class="btn btn-primary">등록하기</button>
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
  st.value = '09:00:00';
  et.value = '18:00:00';
})();
</script>

<%@ include file="/inc/bottom.jsp" %>
