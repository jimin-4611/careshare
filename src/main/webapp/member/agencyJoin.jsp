<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%
/* 화면 13 · 기관 등록   담당 : 쉐어 ①
   기능 : AGY-01 ~ AGY-03 / 테이블 : agency, upload_file, zipcode
   ── 관리자 승인(PENDING → APPROVED) 전에는 물품을 올릴 수 없다.
   ── enctype multipart 라 파라미터는 multi.getParameter() 로 받는다. */
request.setAttribute("menu",  "share");
request.setAttribute("title", "기관 등록");
if (session.getAttribute("idKey") == null) { response.sendRedirect(request.getContextPath()+"/member/login.jsp"); return; }
%>
<%@ include file="/inc/top.jsp" %>

<style>
main{width:840px;margin:0 auto;padding:30px 0 120px}
.row{display:flex;gap:14px}
.row .field{flex:1}
.inline{display:flex;gap:8px}
.inline input{flex:1}
.inline .btn{flex:none;height:46px}
.notice-box{background:#fffaf0;border:1px solid #f0e0bd;border-radius:var(--r-sm);padding:14px 16px;
  font-size:13px;color:#8a6d22;line-height:1.7;margin-bottom:18px}
</style>

<section class="page-head">
  <div class="page-head-inner">
    <div class="crumb">복지용구 &nbsp;›&nbsp; <b>기관 등록</b></div>
    <h1>기관 등록하기</h1>
    <p>등록하신 뒤 관리자 승인을 받으시면 물품을 올리실 수 있습니다.</p>
  </div>
</section>

<main>
  <div class="notice-box">
    관리자가 사업자등록증을 확인한 뒤 승인합니다. 보통 1~2일 걸립니다.
    승인 전까지는 기관 정보만 저장되고 검색에는 나오지 않습니다.
  </div>

<form method="post" enctype="multipart/form-data" action="<%=request.getContextPath()%>/share/agencyProc.jsp">
  <div class="form-sec">
    <h2>기관 정보</h2>
    <div class="row">
      <div class="field"><label>기관명<span class="req">*</span></label>
        <input type="text" name="agency_name" maxlength="50" placeholder="예 : 해운대복지용구센터"></div>
      <div class="field"><label>대표자명<span class="req">*</span></label>
        <input type="text" name="ceo_name" maxlength="20"></div>
    </div>
    <div class="row" style="margin-top:14px">
      <div class="field"><label>사업자등록번호<span class="req">*</span></label>
        <input type="text" name="biz_no" placeholder="000-00-00000" maxlength="12"></div>
      <div class="field"><label>대표 전화<span class="req">*</span></label>
        <input type="text" name="tel" placeholder="051-000-0000"></div>
    </div>
  </div>

  <div class="form-sec">
    <h2>기관 주소<span class="req">*</span></h2>
    <p class="sh">이용자가 물품을 받으러 오는 곳입니다. 부산광역시 안의 주소만 등록할 수 있습니다.</p>
    <div class="field">
      <div class="inline">
        <input type="text" name="zipcode" id="zip" placeholder="우편번호" readonly style="max-width:130px">
        <button type="button" class="btn btn-ghost" onclick="findZip()">주소 찾기</button>
      </div>
      <input type="text" name="address1" id="addr1" placeholder="기본 주소" readonly
             style="margin-top:8px;background:#f6f9f8">
      <input type="text" name="address2" placeholder="상세 주소" style="margin-top:8px">
    </div>
  </div>

  <div class="form-sec">
    <h2>운영 시간<span class="req">*</span></h2>
    <p class="sh">이용자가 물품을 받거나 돌려주러 올 수 있는 시간입니다.</p>
    <div class="field">
      <label>운영 요일</label>
      <div class="day-grid">
        <label><input type="checkbox" name="day" value="0" checked><span>월</span></label>
        <label><input type="checkbox" name="day" value="1" checked><span>화</span></label>
        <label><input type="checkbox" name="day" value="2" checked><span>수</span></label>
        <label><input type="checkbox" name="day" value="3" checked><span>목</span></label>
        <label><input type="checkbox" name="day" value="4" checked><span>금</span></label>
        <label><input type="checkbox" name="day" value="5"><span>토</span></label>
        <label><input type="checkbox" name="day" value="6"><span>일</span></label>
      </div>
    </div>
    <div class="row" style="margin-top:14px">
      <div class="field"><label>여는 시각</label><select name="open_time" id="ot"></select></div>
      <div class="field"><label>닫는 시각</label><select name="close_time" id="ct"></select></div>
    </div>
  </div>

  <div class="form-sec">
    <h2>증빙 서류<span class="req">*</span></h2>
    <p class="sh">관리자만 확인합니다. 다른 회원에게는 보이지 않습니다.</p>
    <div class="field">
      <label>사업자등록증 사본</label>
      <div class="file-box">
        <input type="file" name="bizFile" accept="image/*,.pdf">
        <p>이미지 또는 PDF · 5MB 까지</p>
      </div>
    </div>
    <div class="field" style="margin-top:14px">
      <label>기관 사진</label>
      <div class="file-box">
        <input type="file" name="photo" accept="image/*">
        <p>이용자에게 보이는 대표 사진입니다</p>
      </div>
    </div>
  </div>

  <div class="form-sec">
    <h2>기관 소개</h2>
    <div class="field">
      <textarea name="intro" rows="5" placeholder="어떤 물품을 주로 다루시는지, 배송이나 설치를 해 주시는지 적어 주세요."></textarea>
    </div>
  </div>

  <div class="foot-bar">
    <div class="fi">
      <span class="msg">등록 뒤 관리자 승인을 기다립니다. 승인되면 알림으로 알려 드립니다.</span>
      <a class="btn btn-ghost" href="<%=request.getContextPath()%>/share/search.jsp">취소</a>
      <button type="submit" class="btn btn-primary">등록 신청</button>
    </div>
  </div>
</form>
</main>

<script>
(function(){
  var ot=document.getElementById('ot'), ct=document.getElementById('ct');
  for (var m=0;m<1440;m+=30){
    var h=String(Math.floor(m/60)).padStart(2,'0'), i=String(m%60).padStart(2,'0');
    var v=h+':'+i+':00', t=h+':'+i;
    ot.insertAdjacentHTML('beforeend','<option value="'+v+'">'+t+'</option>');
    ct.insertAdjacentHTML('beforeend','<option value="'+v+'">'+t+'</option>');
  }
  ot.value='09:00:00'; ct.value='18:00:00';
})();
function findZip(){
  window.open('<%=request.getContextPath()%>/member/zipcode.jsp','zip','width=520,height=560,scrollbars=yes');
}
function setZip(zip, addr){
  document.getElementById('zip').value=zip;
  document.getElementById('addr1').value=addr;
}
</script>

<%@ include file="/inc/bottom.jsp" %>
