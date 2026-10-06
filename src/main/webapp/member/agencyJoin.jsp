<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.Vector" %>
<%@ page import="careshare.common.MemberBean" %>
<%@ page import="careshare.common.MemberMgr" %>
<%@ page import="careshare.share.AgencyBean" %>
<%!
private String escapeHtml(String value) {
	if(value == null) return "";
	return value.replace("&", "&amp;")
			.replace("<", "&lt;")
			.replace(">", "&gt;")
			.replace("\"", "&quot;")
			.replace("'", "&#39;");
}
%>
<%
/* 화면 13 · 기관 가입 신청   담당 : 쉐어 ①
   기능 : AGN-01, AGN-02 / 테이블 : member, agency, upload_file, zipcode
   ── 관리자 승인(PENDING → APPROVED) 전에는 물품을 올릴 수 없다.
   ── enctype multipart/form-data이므로 처리 JSP에서 MultipartRequest로 파라미터를 읽는다. */
request.setAttribute("menu", "share");
request.setAttribute("title", "기관 가입 신청");

String loginMemberId = (String)session.getAttribute("idKey");
if(loginMemberId == null) {
	response.sendRedirect(request.getContextPath() + "/member/login.jsp");
	return;
}

MemberMgr memberMgr = new MemberMgr();
MemberBean loginMember = memberMgr.getMember(loginMemberId);
if(loginMember == null || !"AGENCY".equals(loginMember.getMemberType())
		|| !"ACTIVE".equals(loginMember.getStatus())) {
	response.sendError(HttpServletResponse.SC_FORBIDDEN,
			"기관 회원만 기관 가입을 신청할 수 있습니다.");
	return;
}

Vector<AgencyBean> publicList =
		(Vector<AgencyBean>)request.getAttribute("publicList");
Vector<AgencyBean> branchList =
		(Vector<AgencyBean>)request.getAttribute("branchList");

AgencyBean existingAgency = (AgencyBean)request.getAttribute("agency");
boolean editMode = existingAgency != null
		&& "REJECTED".equals(existingAgency.getApproveStatus());
String existingType = editMode ? existingAgency.getAgencyType() : "";
String existingDayText = "";
String existingOpenTimeValue = "";
String existingCloseTimeValue = "";
if(editMode && existingAgency.getOpenTime() != null) {
	String[] openTimeParts = existingAgency.getOpenTime().trim().split("\\s+");
	if(openTimeParts.length >= 4 && "~".equals(openTimeParts[2])) {
		existingDayText = openTimeParts[0];
		existingOpenTimeValue = openTimeParts[1];
		existingCloseTimeValue = openTimeParts[3];
	}
}

if(publicList == null || branchList == null) {
	response.sendRedirect(request.getContextPath() + "/share/agencyJoin");
	return;
}
%>
<%@ include file="/inc/top.jsp" %>

<section class="page-head">
  <div class="page-head-inner">
    <div class="crumb">복지용구 &nbsp;›&nbsp; <b>기관 가입 신청</b></div>
    <h1>기관 가입 신청</h1>
    <p>기관 정보를 확인한 뒤 관리자 승인을 받으면 물품을 등록할 수 있습니다.</p>
  </div>
</section>

<main class="wrap">
  <div class="notice-line" id="agencyNotice">
    기관 유형을 선택하면 유형별 확인 항목을 안내합니다.
  </div>

  <form id="agencyForm" method="post" enctype="multipart/form-data"
        action="<%=request.getContextPath()%>/share/agencyProc.jsp">
<% if(editMode && "RENTAL".equals(existingType)) { %>
    <input type="hidden" name="agency_no" value="<%=existingAgency.getAgencyNo()%>">
<% } %>
    <div class="form-sec">
      <h2>기관 정보</h2>

      <div class="field">
        <label for="agency_type">기관 유형<span class="req">*</span></label>
        <select name="agency_type" id="agency_type" required>
          <option value="">기관 유형을 선택하세요</option>
            <option value="PUBLIC"<%=editMode && "PUBLIC".equals(existingType) ? " selected" : ""%>>공공기관</option>
            <option value="BRANCH"<%=editMode && "BRANCH".equals(existingType) ? " selected" : ""%>>공단 지정 사업소</option>
            <option value="RENTAL"<%=editMode && "RENTAL".equals(existingType) ? " selected" : ""%>>일반 렌탈 업체</option>
        </select>
      </div>

      <div class="field" id="agencySelectField" hidden>
        <label for="agency_no">사전 등록 기관<span class="req">*</span></label>
        <select name="agency_no" id="agency_no" disabled>
          <option value="">기관을 선택하세요</option>
<% if(editMode && ("PUBLIC".equals(existingType) || "BRANCH".equals(existingType))) { %>
          <option value="<%=existingAgency.getAgencyNo()%>" data-agency-type="<%=existingType%>" selected>
            <%=escapeHtml(existingAgency.getAgencyName())%> / <%=escapeHtml(existingAgency.getGu())%>
          </option>
<% } %>
          <% for(int i = 0; i < publicList.size(); i++) {
               AgencyBean bean = publicList.get(i); %>
          <option value="<%=bean.getAgencyNo()%>" data-agency-type="PUBLIC">
            <%=bean.getAgencyName()%> / <%=bean.getGu()%>
          </option>
          <% } %>
          <% for(int i = 0; i < branchList.size(); i++) {
               AgencyBean bean = branchList.get(i); %>
          <option value="<%=bean.getAgencyNo()%>" data-agency-type="BRANCH">
            <%=bean.getAgencyName()%> / <%=bean.getGu()%>
          </option>
          <% } %>
        </select>
      <p class="hint">가입하지 않은 사전 등록 기관만 표시됩니다.</p>
      </div>

      <div id="branchAgencyFields" hidden>
        <div class="rw">
          <div class="field">
            <label for="agency_code">기관 코드<span class="req">*</span></label>
            <input type="text" name="agency_code" id="agency_code" maxlength="30" disabled
                   value="<%=escapeHtml(editMode ? existingAgency.getAgencyCode() : "")%>">
          </div>
          <div class="field">
            <label for="branch_agency_name">기관명<span class="req">*</span></label>
            <input type="text" name="branch_agency_name" id="branch_agency_name"
                   maxlength="100" disabled
                   value="<%=escapeHtml(editMode ? existingAgency.getAgencyName() : "")%>">
          </div>
        </div>
        <p class="hint">기관 코드·기관명·기본 주소가 사전 등록 정보와 모두 일치해야 합니다.</p>
      </div>

      <div id="rentalAgencyFields" hidden>
        <div class="rw">
          <div class="field">
            <label for="agency_name">업체명<span class="req">*</span></label>
            <input type="text" name="agency_name" id="agency_name" maxlength="100"
                   placeholder="예: 해운대복지용구센터" disabled
                   value="<%=escapeHtml(editMode ? existingAgency.getAgencyName() : "")%>">
          </div>
          <div class="field">
            <label for="biz_no">사업자등록번호<span class="req">*</span></label>
            <input type="text" name="biz_no" id="biz_no" maxlength="12"
                   placeholder="000-00-00000"
                   pattern="[0-9]{3}-?[0-9]{2}-?[0-9]{5}" disabled
                   value="<%=escapeHtml(editMode ? existingAgency.getBizNo() : "")%>">
          </div>
        </div>
      </div>
    </div>

    <div class="form-sec" id="commonContactSection" hidden>
      <h2>연락처</h2>
      <div class="field">
        <label for="phone">대표 전화<span class="req">*</span></label>
        <input type="text" name="phone" id="phone" maxlength="20"
               placeholder="051-000-0000" disabled
               value="<%=escapeHtml(editMode ? existingAgency.getPhone() : "")%>">
      </div>
    </div>

    <div class="form-sec" id="commonAddressSection" hidden>
      <h2>기관 주소</h2>
      <p class="sh">부산광역시 안의 주소만 등록할 수 있습니다.</p>
      <div class="rw">
        <div class="field">
          <label for="zip">우편번호<span class="req">*</span></label>
          <input type="text" name="zipcode" id="zip" maxlength="5" readonly disabled
                 value="<%=escapeHtml(editMode ? existingAgency.getZipcode() : "")%>">
        </div>
        <div class="field">
          <label>주소 검색</label>
          <button type="button" class="btn btn-ghost" id="zipButton"
                  onclick="findZip()" disabled>주소 찾기</button>
        </div>
      </div>
      <div class="field">
        <label for="addr1">기본 주소<span class="req">*</span></label>
        <input type="text" name="addr1" id="addr1" maxlength="100" readonly disabled
               value="<%=escapeHtml(editMode ? existingAgency.getAddr1() : "")%>">
      </div>
      <div class="field">
        <label for="addr2">상세 주소</label>
        <input type="text" name="addr2" id="addr2" maxlength="100" disabled
               value="<%=escapeHtml(editMode ? existingAgency.getAddr2() : "")%>">
      </div>
    </div>

    <div class="form-sec" id="commonHoursSection" hidden>
      <h2>운영 시간</h2>
      <p class="sh">운영 요일을 하나 이상 선택하고 여는 시각과 닫는 시각을 입력하세요.</p>
      <div class="field">
        <label>운영 요일<span class="req">*</span></label>
        <div class="day-grid">
          <label><input type="checkbox" name="day" value="0"<%=!editMode || existingDayText.contains("월") ? " checked" : ""%> disabled><span>월</span></label>
          <label><input type="checkbox" name="day" value="1"<%=!editMode || existingDayText.contains("화") ? " checked" : ""%> disabled><span>화</span></label>
          <label><input type="checkbox" name="day" value="2"<%=!editMode || existingDayText.contains("수") ? " checked" : ""%> disabled><span>수</span></label>
          <label><input type="checkbox" name="day" value="3"<%=!editMode || existingDayText.contains("목") ? " checked" : ""%> disabled><span>목</span></label>
          <label><input type="checkbox" name="day" value="4"<%=!editMode || existingDayText.contains("금") ? " checked" : ""%> disabled><span>금</span></label>
          <label><input type="checkbox" name="day" value="5"<%=editMode && existingDayText.contains("토") ? " checked" : ""%> disabled><span>토</span></label>
          <label><input type="checkbox" name="day" value="6"<%=editMode && existingDayText.contains("일") ? " checked" : ""%> disabled><span>일</span></label>
        </div>
      </div>
      <div class="rw">
        <div class="field">
          <label for="ot">여는 시각<span class="req">*</span></label>
          <select name="open_time" id="ot" disabled></select>
        </div>
        <div class="field">
          <label for="ct">닫는 시각<span class="req">*</span></label>
          <select name="close_time" id="ct" disabled></select>
        </div>
      </div>
    </div>

    <div class="form-sec" id="rentalCertSection" hidden>
      <h2>사업자등록증</h2>
      <p class="sh">일반 렌탈 업체 신청 시 필수이며 관리자만 확인합니다.</p>
      <div class="field">
        <label for="bizFile">사업자등록증 사본<span class="req">*</span></label>
        <div class="file-box">
          <input type="file" name="bizFile" id="bizFile"
                 accept=".pdf,.jpg,.jpeg,.png,application/pdf,image/jpeg,image/png" disabled>
          <p>PDF·JPG·PNG 파일, 5MB 이하</p>
        </div>
      </div>
    </div>

    <div class="form-sec" id="commonIntroSection" hidden>
      <h2>기관 소개</h2>
      <div class="field">
        <label for="intro">소개</label>
        <textarea name="intro" id="intro" rows="5" maxlength="16000" disabled
                  placeholder="취급 물품과 배송·설치 지원 여부 등을 적어 주세요."><%=escapeHtml(editMode ? existingAgency.getIntro() : "")%></textarea>
      </div>
    </div>

    <div class="foot-bar">
      <div class="fi">
        <span class="msg">등록 뒤 관리자 승인을 기다립니다.</span>
        <a class="btn btn-ghost" href="<%=request.getContextPath()%>/share/search.jsp">취소</a>
        <button type="submit" class="btn btn-primary">등록 신청</button>
      </div>
    </div>
  </form>
</main>

<script>
function filterAgencyOptions(agencyType){
  var agencySelect=document.getElementById('agency_no');
  agencySelect.value='';

  for(var i=0;i<agencySelect.options.length;i++){
    var option=agencySelect.options[i];
    var optionType=option.getAttribute('data-agency-type');
    option.hidden=optionType!==null&&optionType!==agencyType;
    option.disabled=option.hidden;
  }
}

function setSectionEnabled(sectionId,enabled){
  var section=document.getElementById(sectionId);
  section.hidden=!enabled;
  var controls=section.querySelectorAll('input,select,textarea,button');
  for(var i=0;i<controls.length;i++) controls[i].disabled=!enabled;
}

function setRequired(name,required){
  var control=document.querySelector('[name="'+name+'"]');
  if(control) control.required=required;
}

function updateDayRequired(){
  var days=document.querySelectorAll('input[name="day"]');
  var checked=false;
  var enabledDays=[];

  for(var i=0;i<days.length;i++){
    if(!days[i].disabled) enabledDays.push(days[i]);
    if(!days[i].disabled&&days[i].checked) checked=true;
    days[i].required=false;
  }

  if(!checked&&enabledDays.length>0) enabledDays[0].required=true;
}

function clearTypeInputs(sectionId){
  var controls=document.getElementById(sectionId).querySelectorAll('input,select,textarea');
  for(var i=0;i<controls.length;i++) controls[i].value='';
}

function updateAgencyForm(agencyType){
  var validType=agencyType==='PUBLIC'||agencyType==='BRANCH'||agencyType==='RENTAL';
  var registeredType=agencyType==='PUBLIC'||agencyType==='BRANCH';
  var branchType=agencyType==='BRANCH';
  var rentalType=agencyType==='RENTAL';
  var agencySelectField=document.getElementById('agencySelectField');
  var agencySelect=document.getElementById('agency_no');

  filterAgencyOptions(agencyType);
  agencySelectField.hidden=!registeredType;
  agencySelect.disabled=!registeredType;
  agencySelect.required=registeredType;

  if(!branchType) clearTypeInputs('branchAgencyFields');
  if(!rentalType) clearTypeInputs('rentalAgencyFields');

  setSectionEnabled('branchAgencyFields',branchType);
  setSectionEnabled('rentalAgencyFields',rentalType);
  setSectionEnabled('rentalCertSection',rentalType);
  setSectionEnabled('commonContactSection',validType);
  setSectionEnabled('commonAddressSection',validType);
  setSectionEnabled('commonHoursSection',validType);
  setSectionEnabled('commonIntroSection',validType);

  setRequired('agency_code',branchType);
  setRequired('branch_agency_name',branchType);
  setRequired('agency_name',rentalType);
  setRequired('biz_no',rentalType);
  setRequired('bizFile',rentalType);
  setRequired('phone',validType);
  setRequired('zipcode',validType);
  setRequired('addr1',validType);
  setRequired('open_time',validType);
  setRequired('close_time',validType);
  updateDayRequired();

  var notice=document.getElementById('agencyNotice');
  if(agencyType==='PUBLIC') notice.textContent='사전 등록된 공공기관을 선택한 뒤 신청 정보를 입력해 주세요.';
  else if(branchType) notice.textContent='기관 코드·기관명·주소를 사전 등록 정보와 대조합니다.';
  else if(rentalType) notice.textContent='사업자등록 정보와 사업자등록증을 확인한 뒤 승인합니다.';
  else notice.textContent='기관 유형을 선택하면 유형별 확인 항목을 안내합니다.';
}

(function(){
  var ot=document.getElementById('ot');
  var ct=document.getElementById('ct');
  var days=document.querySelectorAll('input[name="day"]');
  var agencyTypeControl=document.getElementById('agency_type');
  var initialAgencyType='<%=editMode ? existingType : ""%>';
  var initialAgencyNo=<%=editMode ? existingAgency.getAgencyNo() : 0%>;
  var initialOpenTime='<%=existingOpenTimeValue%>';
  var initialCloseTime='<%=existingCloseTimeValue%>';

  for(var m=0;m<1440;m+=30){
    var h=String(Math.floor(m/60)).padStart(2,'0');
    var minute=String(m%60).padStart(2,'0');
    var value=h+':'+minute+':00';
    var text=h+':'+minute;
    ot.insertAdjacentHTML('beforeend','<option value="'+value+'">'+text+'</option>');
    ct.insertAdjacentHTML('beforeend','<option value="'+value+'">'+text+'</option>');
  }

  ot.value='09:00:00';
  ct.value='18:00:00';
  if(initialAgencyType) agencyTypeControl.value=initialAgencyType;
  agencyTypeControl.addEventListener('change',function(){
    updateAgencyForm(this.value);
  });
  for(var i=0;i<days.length;i++) days[i].addEventListener('change',updateDayRequired);
  updateAgencyForm(agencyTypeControl.value);
  if(initialAgencyType){
    if(initialAgencyType==='PUBLIC'||initialAgencyType==='BRANCH'){
      document.getElementById('agency_no').value=String(initialAgencyNo);
    }
    if(initialOpenTime) ot.value=initialOpenTime;
    if(initialCloseTime) ct.value=initialCloseTime;
    updateDayRequired();
  }
})();

function findZip(){
  window.open('<%=request.getContextPath()%>/member/zipcode.jsp','zip',
      'width=520,height=560,scrollbars=yes');
}

function setZip(zip,addr){
  document.getElementById('zip').value=zip;
  document.getElementById('addr1').value=addr;
}
</script>

<%@ include file="/inc/bottom.jsp" %>
