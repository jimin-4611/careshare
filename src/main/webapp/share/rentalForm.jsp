<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.share.*" %>
<%@ page import="careshare.common.*" %>
<%!
/* [2026-10-08 수정] 저장형 XSS 방지를 위한 HTML 출력 이스케이프 */
private static String rentalTextHtml(String value) {
    if (value == null) return "";
    return value.replace("&", "&amp;").replace("<", "&lt;")
        .replace(">", "&gt;").replace("\"", "&quot;").replace("'", "&#39;");
}
%>
<%
/* 화면 12 · 대여 신청   담당 : 쉐어 ①
   기능 : RNT-01 / 테이블 : rental, item, product, agency
   ── 신청 시점에는 item 을 고르지 않는다. 기관이 승인할 때 실물 1대를 배정한다.
      (같은 product 의 item 이 여러 대이므로) */
request.setAttribute("menu",  "share");
request.setAttribute("title", "대여 신청");
if (session.getAttribute("idKey") == null) { response.sendRedirect(request.getContextPath()+"/member/login.jsp"); return; }
int productNo = 0;
try { productNo = Integer.parseInt(request.getParameter("product_no")); } catch (Exception e2) {}
/* TODO (쉐어 ①)
   RentalMgr mgr = new RentalMgr();
   ProductBean p = mgr.getProduct(productNo);
   int able = mgr.countAble(productNo);          // 지금 빌릴 수 있는 대수
   MemberBean me = mgr.getMember(idKey);         // 연락처·주소 기본값 */
   
 ItemMgr itemMgr = new ItemMgr();
 AgencyMgr agencyMgr = new AgencyMgr();
 
 ProductBean product = itemMgr.getProduct(productNo);

 int rentFee = product != null ? product.getRentFee() : 0;
 int maxDays = product != null ? product.getMaxDays() : 0;
 int defaultPeriod = (maxDays > 0 && maxDays < 30) ? 0 : 30;
 int deposit = 50000;
 
 AgencyBean agency = null;
 int able = 0;

 if (product != null) {
     agency = agencyMgr.getAgency(product.getAgencyNo());

     String loginId = (String) session.getAttribute("idKey");
     String loginType = (String) session.getAttribute("typeKey");
     boolean agencyOwner = agency != null
             && loginId != null
             && loginId.equals(agency.getMemberId());

     if (agency == null || (!"APPROVED".equals(agency.getApproveStatus())
             && !"ADMIN".equals(loginType) && !agencyOwner)) {
%>
<script>
alert('승인되지 않은 기관입니다.');
location.replace('<%=request.getContextPath()%>/share/search.jsp');
</script>
<%
         return;
     }

     int[] itemCount = itemMgr.getItemCount(productNo);
     able = itemCount[1];
   }

  Map<String, String> savedRentalFormData = new HashMap<String, String>();
  Object savedRentalFormDataObject = session.getAttribute("rentalFormData");
  if (savedRentalFormDataObject instanceof Map) {
      Map<?, ?> savedRentalMap = (Map<?, ?>) savedRentalFormDataObject;
      for (Map.Entry<?, ?> rentalEntry : savedRentalMap.entrySet()) {
          if (rentalEntry.getKey() instanceof String && rentalEntry.getValue() instanceof String) {
              savedRentalFormData.put((String) rentalEntry.getKey(), (String) rentalEntry.getValue());
          }
      }
  }

  String sessionRentalError = null;
  Object sessionRentalErrorObject = session.getAttribute("rentalError");
  if (sessionRentalErrorObject instanceof String) {
      sessionRentalError = (String) sessionRentalErrorObject;
  }

  /* 읽은 뒤에만 임시 session 값을 제거한다. */
  session.removeAttribute("rentalFormData");
  session.removeAttribute("rentalError");

  /* [2026-10-08 수정] 대여 신청서 회원 정보 자동 입력 */
  String loginMemberId = (String) session.getAttribute("idKey");
  MemberBean currentMember = loginMemberId == null ? null : new MemberMgr().getMember(loginMemberId);
  String memberName = currentMember != null && currentMember.getName() != null
      ? currentMember.getName() : "";
  String memberPhone = currentMember != null && currentMember.getPhone() != null
      ? currentMember.getPhone() : "";
  String memberZipcode = currentMember != null && currentMember.getZipcode() != null
      ? currentMember.getZipcode() : "";
  String memberAddr1 = currentMember != null && currentMember.getAddr1() != null
      ? currentMember.getAddr1() : "";
  String memberAddr2 = currentMember != null && currentMember.getAddr2() != null
      ? currentMember.getAddr2() : "";

  Map<String, String> escapedRentalFormData = new HashMap<String, String>();
  String[] rentalFieldNames = {
      "product_no", "period", "start_date", "due_date", "get_type",
      "visit_date", "visit_time", "user_name", "user_relation", "user_phone",
      "recv_name", "recv_phone", "recv_addr", "recv_addr2",
      "user_age", "user_weight", "request_memo", "grade_agree_yn"
  };
  for (String rentalFieldName : rentalFieldNames) {
      String rentalFieldValue = savedRentalFormData.get(rentalFieldName);
      if (rentalFieldValue == null) {
          if ("user_name".equals(rentalFieldName) || "recv_name".equals(rentalFieldName)) {
              rentalFieldValue = memberName;
          } else if ("user_phone".equals(rentalFieldName) || "recv_phone".equals(rentalFieldName)) {
              rentalFieldValue = memberPhone;
          } else if ("recv_addr".equals(rentalFieldName)) {
              rentalFieldValue = memberAddr1;
          } else if ("recv_addr2".equals(rentalFieldName)) {
              rentalFieldValue = memberAddr2;
          } else {
              rentalFieldValue = "";
          }
      }
      escapedRentalFormData.put(rentalFieldName, rentalTextHtml(rentalFieldValue));
  }

  String restoredRecvZipcode = savedRentalFormData.containsKey("recv_zipcode")
      ? savedRentalFormData.get("recv_zipcode") : memberZipcode;
  restoredRecvZipcode = rentalTextHtml(restoredRecvZipcode == null ? "" : restoredRecvZipcode);

  String restoredGetType = "DELIVERY".equals(savedRentalFormData.get("get_type"))
      ? "DELIVERY" : "VISIT";
  int selectedPeriod = defaultPeriod;
  String restoredPeriod = savedRentalFormData.get("period");
  if ("30".equals(restoredPeriod) && !(maxDays > 0 && 30 > maxDays)) {
      selectedPeriod = 30;
  } else if ("90".equals(restoredPeriod) && !(maxDays > 0 && 90 > maxDays)) {
      selectedPeriod = 90;
  } else if ("180".equals(restoredPeriod) && !(maxDays > 0 && 180 > maxDays)) {
      selectedPeriod = 180;
  }

  String rentalError = request.getParameter("error");
  String rentalErrorMessage = null;
  if ("visit".equals(rentalError)) {
      rentalErrorMessage = "방문 수령 정보를 모두 입력해 주세요.";
  } else if ("delivery".equals(rentalError)) {
      rentalErrorMessage = "배송 받는 분 이름, 연락처, 주소를 모두 입력해 주세요.";
  } else if ("input".equals(rentalError)) {
      rentalErrorMessage = "입력값 또는 상품 정보를 다시 확인해 주세요.";
  } else if ("date".equals(rentalError)) {
      rentalErrorMessage = "대여 시작일 또는 방문일을 확인해 주세요.";
  } else if ("period".equals(rentalError)) {
      rentalErrorMessage = "선택한 대여 기간을 확인해 주세요.";
  } else if ("stock".equals(rentalError)) {
      rentalErrorMessage = "현재 대여 가능한 물품이 없습니다.";
  } else if ("limited".equals(rentalError)) {
      rentalErrorMessage = "현재 신뢰 등급에서는 신규 대여 신청이 제한됩니다.";
  } else if ("caution".equals(rentalError)) {
      rentalErrorMessage = "주의 등급은 동시에 1건만 대여 신청할 수 있습니다.";
  }
  if (sessionRentalError != null && !sessionRentalError.trim().equals("")) {
      rentalErrorMessage = sessionRentalError;
  }
  String rentalErrorMessageHtml = rentalErrorMessage == null ? null
      : rentalErrorMessage.replace("&", "&amp;").replace("<", "&lt;")
          .replace(">", "&gt;").replace("\"", "&quot;").replace("'", "&#39;");

   /* 화면 안내 문구는 DB(site_text)에서 읽는다.
      버튼·입력값·계산 금액·처리 결과 메시지는 화면 동작이라 코드에 남긴다. */
   PageText pageTxt = new PageText("share/rentalform", "ADMIN".equals(session.getAttribute("typeKey")));
   
%>
<%@ include file="/inc/top.jsp" %>

<style>
main{width:900px;margin:0 auto;padding:30px 0 120px;display:flex;gap:22px;align-items:flex-start}
.fcol{flex:1;min-width:0}
.scol{width:280px;flex:none;position:sticky;top:98px}
.row{display:flex;gap:14px}
.row .field{flex:1}
.ordbox{background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);padding:22px;box-shadow:0 5px 18px rgba(35,66,61,.035)}
.ordbox .im{height:130px;border-radius:var(--r-sm);background:#f0f4f3;color:#a8b5b2;display:grid;
  place-items:center;font-size:12px;margin-bottom:14px}
/* 제품 대표 사진 — 사진이 없으면 onerror 로 '물품 사진' 글자를 보여 준다 */
.ordbox .im{overflow:hidden}
.ordbox .im img{width:100%;height:100%;object-fit:cover;display:block}
.ordbox h3{margin:0 0 5px;font-size:17px}
.ordbox .ag{font-size:13px;color:var(--sub);margin-bottom:16px}
.ordbox dl{display:grid;grid-template-columns:auto auto;gap:9px 0;font-size:14px;margin:0 0 14px}
.ordbox dt{color:var(--sub)}
.ordbox dd{margin:0;text-align:right;font-weight:700}
.ordbox .tot{border-top:1px solid var(--line);padding-top:13px;display:flex;justify-content:space-between;
  align-items:baseline}
.ordbox .tot span{font-size:14px;color:var(--sub)}
.ordbox .tot b{font-size:21px;color:var(--mint-dark);letter-spacing:-.04em}
.foot-bar .fi{width:900px}
.warn{background:#fffaf0;border:1px solid #f0e0bd;border-radius:var(--r-sm);padding:13px 15px;
  font-size:13px;color:#8a6d22;line-height:1.7;margin-bottom:16px}
</style>

<section class="page-head">
  <div class="page-head-inner">
    <div class="crumb">복지용구 &nbsp;›&nbsp; <b>대여 신청</b></div>
    <h1><%= pageTxt.text("share.rentalform.head.title") %></h1>
    <p><%= pageTxt.text("share.rentalform.head.desc") %></p>
  </div>
</section>

<main>
<form method="post" action="<%=request.getContextPath()%>/share/rentalProc.jsp" style="display:contents">
  <input type="hidden" name="product_no" value="<%=productNo%>">

  <div class="fcol">
    <% if (rentalErrorMessageHtml != null) { %>
      <div class="notice-line" style="background:#fff;border:1px solid var(--danger);color:var(--danger)"><%=rentalErrorMessageHtml%></div>
    <% } %>

    <div class="warn">
      <%= pageTxt.text("share.rentalform.stock.note", able) %>
    </div>

    <div class="form-sec">
      <h2><%= pageTxt.text("share.rentalform.period.title") %><span class="req">*</span></h2>
      <p class="sh"><%= pageTxt.text("share.rentalform.period.desc") %></p>
      <% if (product != null) { %>
        <div class="notice-line">이 제품은 최대 <%=maxDays%>일까지 대여할 수 있어요.</div>
      <% } %>
      <div class="field">
        <div class="seg">
          <label><input type="radio" name="period" value="30"<%= (maxDays > 0 && 30 > maxDays) ? " disabled" : "" %><%= selectedPeriod == 30 ? " checked" : "" %>><span>1개월</span></label>
          <label><input type="radio" name="period" value="90"<%= (maxDays > 0 && 90 > maxDays) ? " disabled" : "" %><%= selectedPeriod == 90 ? " checked" : "" %>><span>3개월</span></label>
          <label><input type="radio" name="period" value="180"<%= (maxDays > 0 && 180 > maxDays) ? " disabled" : "" %><%= selectedPeriod == 180 ? " checked" : "" %>><span>6개월</span></label>
        </div>
      </div>
      <div class="row" style="margin-top:14px">
        <div class="field"><label>대여 예정일<span class="req">*</span></label>
          <input type="date" name="start_date" value="<%=escapedRentalFormData.get("start_date")%>"></div>
        <div class="field"><label>반납 예정일</label>
          <input type="date" name="due_date" value="<%=escapedRentalFormData.get("due_date")%>" readonly style="background:#f6f9f8"></div>
      </div>
    </div>

    <div class="form-sec">
      <h2><%= pageTxt.text("share.rentalform.receive.title") %><span class="req">*</span></h2>
      <div class="field">
        <div class="seg">
          <label><input type="radio" name="get_type" value="VISIT"<%= "VISIT".equals(restoredGetType) ? " checked" : "" %>><span>기관 방문</span></label>
          <label><input type="radio" name="get_type" value="DELIVERY"<%= "DELIVERY".equals(restoredGetType) ? " checked" : "" %>><span>배송 (실비)</span></label>
        </div>
      </div>
    </div>

  <div class="form-sec" id="visitInfo"<%= "DELIVERY".equals(restoredGetType) ? " style=\"display:none\"" : "" %>>
  <h2><%= pageTxt.text("share.rentalform.visit.recipient.title") %></h2>
  <p class="sh"><%= pageTxt.text("share.rentalform.visit.recipient.desc") %></p>
  <div class="notice-line">기관 방문으로 받는 경우 대여 예정일로부터 일주일 내로 기관에 방문해주시기 바랍니다.</div>

 <div class="row">
  <div class="field">
    <label>이름<span class="req">*</span></label>
    <input type="text" name="user_name" value="<%=escapedRentalFormData.get("user_name")%>">
  </div>

  <div class="field">
    <label>연락처<span class="req">*</span></label>
    <input type="text" name="user_phone" value="<%=escapedRentalFormData.get("user_phone")%>">
  </div>
</div>

<div class="field" style="margin-top:14px">
  <label>신청자와의 관계<span class="req">*</span></label>
  <%-- 회원 정보에 관계 필드가 없어 자동 선택하지 않고 기존 선택·필수 정책을 유지한다. --%>
  <%-- [2026-10-08 수정] 관계 선택 필수 표시 및 서버 허용값 검증 --%>
  <select name="user_relation"<%= "VISIT".equals(restoredGetType) ? " required" : "" %>>
    <option value=""<%= "".equals(savedRentalFormData.get("user_relation")) ? " selected" : "" %>>선택해 주세요</option>
    <option value="SELF"<%= "SELF".equals(savedRentalFormData.get("user_relation")) ? " selected" : "" %>>본인</option>
    <option value="PARENT"<%= "PARENT".equals(savedRentalFormData.get("user_relation")) ? " selected" : "" %>>부모</option>
    <option value="CHILD"<%= "CHILD".equals(savedRentalFormData.get("user_relation")) ? " selected" : "" %>>자녀</option>
    <option value="SPOUSE"<%= "SPOUSE".equals(savedRentalFormData.get("user_relation")) ? " selected" : "" %>>배우자</option>
    <option value="ETC"<%= "ETC".equals(savedRentalFormData.get("user_relation")) ? " selected" : "" %>>기타</option>
  </select>
</div>

  <div class="field" style="margin-top:14px">
    <label>방문 장소</label>
    <div class="notice-line">
      	<%
		if (agency != null) {
		%>
		  <%-- [2026-10-08 수정] 저장형 XSS 방지를 위한 HTML 출력 이스케이프 --%>
		  <%=rentalTextHtml(agency.getAgencyName())%><br>
		  <%=rentalTextHtml(agency.getAddr1())%>
		  <% if (agency.getAddr2() != null) { %>
		    <%=rentalTextHtml(agency.getAddr2())%>
		  <% } %>
		<%
		}
		%>
    </div>
  </div>

  <div class="row" style="margin-top:14px">
    <div class="field">
      <label>방문 날짜<span class="req">*</span></label>
      <input type="date" name="visit_date" value="<%=escapedRentalFormData.get("visit_date")%>">
    </div>

    <div class="field">
      <label>방문 시간<span class="req">*</span></label>
      <input type="time" name="visit_time" value="<%=escapedRentalFormData.get("visit_time")%>">
    </div>
  </div>
</div>

<div class="form-sec" id="deliveryInfo"<%= "DELIVERY".equals(restoredGetType) ? "" : " style=\"display:none\"" %>>
  <h2><%= pageTxt.text("share.rentalform.delivery.recipient.title") %></h2>
  <p class="sh"><%= pageTxt.text("share.rentalform.delivery.recipient.desc") %></p>

  <div class="row">
    <div class="field">
      <label>이름<span class="req">*</span></label>
      <input type="text" name="recv_name" value="<%=escapedRentalFormData.get("recv_name")%>">
    </div>

    <div class="field">
      <label>연락처<span class="req">*</span></label>
      <input type="text" name="recv_phone" value="<%=escapedRentalFormData.get("recv_phone")%>">
    </div>
  </div>

  <div class="field" style="margin-top:14px">
    <div class="field">
    <label>배송 주소<span class="req">*</span></label>

    <div style="display:flex; gap:8px; margin-bottom:8px;">
        <input type="text"
               id="recv_zipcode"
               placeholder="우편번호"
               value="<%=restoredRecvZipcode%>"
               style="width:140px;">

        <button type="button"
                class="btn btn-ghost"
                onclick="openZipcode()">
            주소 찾기
        </button>
    </div>

    <input type="text"
           name="recv_addr"
           id="recv_addr"
           value="<%=escapedRentalFormData.get("recv_addr")%>"
           placeholder="주소">

    <input type="text"
           name="recv_addr2"
           id="recv_addr2"
           value="<%=escapedRentalFormData.get("recv_addr2")%>"
           placeholder="상세 주소를 입력해 주세요"
           style="margin-top:8px;">
</div>
  </div>
</div>

    
    <div class="form-sec">
      <h2><%= pageTxt.text("share.rentalform.user.title") %></h2>
      <p class="sh"><%= pageTxt.text("share.rentalform.user.desc") %></p>
      <div class="row"> <!-- user_age/user_weight는 db 컬럼에 없어서 추가해야할거 같음  -->
        <div class="field"><label>쓰실 분 연세</label><input type="number" name="user_age" value="<%=escapedRentalFormData.get("user_age")%>" min="0" max="120" placeholder="예 : 78"></div>
        <div class="field"><label>몸무게 (kg)</label><input type="number" name="user_weight" value="<%=escapedRentalFormData.get("user_weight")%>" min="0" max="200" placeholder="예 : 58"></div>
      </div>
      <div class="field" style="margin-top:14px">
        <label>요청 사항</label>
        <textarea name="request_memo" rows="4" placeholder="예 : 3층인데 엘리베이터가 없습니다. 설치가 가능할까요?"><%=escapedRentalFormData.get("request_memo")%></textarea>
     	<div class="field" style="margin-top:14px">
		  <label>
		    <input type="checkbox" name="grade_agree_yn" value="Y"<%= "Y".equals(savedRentalFormData.get("grade_agree_yn")) ? " checked" : "" %>>
		    장기요양등급 정보를 기관에 전달하는 데 동의합니다.
		  </label>
		</div>
      </div>
    </div>
  </div>

  <div class="scol">
    <div class="ordbox">
      <div class="im">
        <img src="<%=request.getContextPath()%>/share/productImage.jsp?product_no=<%=productNo%>"
             alt="물품 사진"
             onerror="this.parentNode.textContent='물품 사진';">
      </div>
		  <%-- [2026-10-08 수정] 저장형 XSS 방지를 위한 HTML 출력 이스케이프 --%>
		  <h3><%=product != null ? rentalTextHtml(product.getItemName()) : "" %></h3>
      <div class="ag">
			  <%=agency != null ? rentalTextHtml(agency.getAgencyName()) : ""%>
		</div>
		<dl>
		    <dt>대여료</dt>
		    <dd id="rentFeeText"><%=String.format("%,d", rentFee)%>원</dd>
		
		    <dt>보증금</dt>
		    <dd><%=String.format("%,d", deposit)%>원</dd>
		</dl>
		
		<div class="tot">
		    <span>합계</span>
		    <b id="totalPrice"><%=String.format("%,d", rentFee + deposit)%>원</b>
		</div>
      <p style="font-size:12px;color:#9ba7a4;line-height:1.7;margin:12px 0 0">
        <%= pageTxt.text("share.rentalform.payment.note") %>
      </p>
    </div>
  </div>

  <div class="foot-bar">
    <div class="fi">
      <span class="msg"><%= pageTxt.text("share.rentalform.foot") %></span>
      <a class="btn btn-ghost" href="<%=request.getContextPath()%>/share/search.jsp">취소</a>
      <button type="submit" class="btn btn-primary">신청하기</button>
    </div>
  </div>
</form>
</main>

<script>
/* 대여 기간과 시작일로 반납 예정일을 계산해 보여 준다.
   실제 저장값은 서버에서 다시 계산한다(화면 값을 믿지 않는다). */
function calcEnd(){ 
	  var s = document.querySelector('[name=start_date]').value;
	  var selectedPeriod = document.querySelector('[name=period]:checked');

	  if (!s || !selectedPeriod) {
	    document.querySelector('[name=due_date]').value = '';
	    return;
	  }
	  var days = +selectedPeriod.value;

	  var dateParts = s.split('-').map(Number);
	  var d = new Date(dateParts[0], dateParts[1] - 1, dateParts[2]);
	  d.setDate(d.getDate() + days);

	  document.querySelector('[name=due_date]').value =
	    formatDate(d);
	}

	function formatDate(date) {
	  var month = String(date.getMonth() + 1).padStart(2, '0');
	  var day = String(date.getDate()).padStart(2, '0');
	  return date.getFullYear() + '-' + month + '-' + day;
	}

	function updateVisitDateRange() {
	  var startDate = document.querySelector('[name=start_date]');
	  var visitDate = document.querySelector('[name=visit_date]');
	  var startValue = startDate.value;

	  if (!startValue) {
	    visitDate.removeAttribute('min');
	    visitDate.removeAttribute('max');
	    visitDate.value = '';
	    return;
	  }

	  var dateParts = startValue.split('-').map(Number);
	  var minDate = new Date(dateParts[0], dateParts[1] - 1, dateParts[2]);
	  var maxDate = new Date(dateParts[0], dateParts[1] - 1, dateParts[2] + 6);
	  var minValue = formatDate(minDate);
	  var maxValue = formatDate(maxDate);

	  visitDate.min = minValue;
	  visitDate.max = maxValue;

	  if (visitDate.value && (visitDate.value < minValue || visitDate.value > maxValue)) {
	    visitDate.value = '';
	  }
	}
	
	
document.querySelector('[name=start_date]').addEventListener('change', function(){
    calcEnd();
    var selectedType = document.querySelector('[name=get_type]:checked');
    if (selectedType && selectedType.value == 'VISIT') {
        updateVisitDateRange();
    }
});

document.querySelectorAll('[name=period]').forEach(function(r){
    r.addEventListener('change', function(){
        calcEnd();
        calcPrice();
    });
});

calcPrice();
calcEnd();

document.querySelectorAll('[name=get_type]').forEach(function(r){
	  r.addEventListener('change', changeGetType);
	});
	
changeGetType();
	
	function changeGetType() {
		  var type = document.querySelector('[name=get_type]:checked').value;
		  
		  var userName = document.querySelector('[name=user_name]');
		  var userPhone = document.querySelector('[name=user_phone]');
		  var userRelation = document.querySelector('[name=user_relation]');
		  
		  var visitInfo = document.getElementById('visitInfo');
		  var deliveryInfo = document.getElementById('deliveryInfo');

		  var visitDate = document.querySelector('[name=visit_date]');
		  var visitTime = document.querySelector('[name=visit_time]');

		  if (type == 'VISIT') {
		    visitInfo.style.display = 'block';
		    deliveryInfo.style.display = 'none';
		    updateVisitDateRange();

		    visitDate.required = true;
		    visitTime.required = true;
		    userName.required = true;
		    userPhone.required = true;
		    userRelation.required = true;
		    
		  } else {
		    visitInfo.style.display = 'none';
		    deliveryInfo.style.display = 'block';
		    userName.required = false;
		    userPhone.required = false;

		    visitDate.required = false;
		    visitTime.required = false;
		    userRelation.required = false;
		  }
		}	
	
	/* 주소 찾는 함수 추가(10월 2일 수정) */
	function openZipcode() {
	    window.open(
	        '<%=request.getContextPath()%>/member/zipcode.jsp',
	        'zipcode',
	        'width=600,height=500,scrollbars=yes'
	    );
	}

	function setZip(zipcode, addr) {
	    document.getElementById('recv_zipcode').value = zipcode;
	    document.getElementById('recv_addr').value = addr;
	    document.getElementById('recv_addr2').focus();
	}

	// 개월 수마다 대여 비용 변하는 함수 (10월 2일 추가)
	function calcPrice() {
	    var selectedPeriod = document.querySelector('[name=period]:checked');
	    if (!selectedPeriod) return;

	    var days = parseInt(selectedPeriod.value, 10);

	    var month = days / 30;

	    var rentFee = <%=rentFee%>;
	    var deposit = <%=deposit%>;

	    var rentalPrice = rentFee * month;
	    var totalPrice = rentalPrice + deposit;

	    document.getElementById('rentFeeText').innerText =
	        rentalPrice.toLocaleString() + '원';

	    document.getElementById('totalPrice').innerText =
	        totalPrice.toLocaleString() + '원';
	}

</script>

<%@ include file="/inc/bottom.jsp" %>
