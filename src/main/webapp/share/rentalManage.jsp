<%@ page contentType="text/html; charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%@ page import="careshare.share.*" %>
<%@ page import="careshare.common.*" %>
<%@ page import="java.time.LocalDate" %>
<%@ page import="java.time.temporal.ChronoUnit" %>

<%-- HTML 특수문자를 이스케이프하여 화면에서 태그로 해석되지 않도록 처리 --%>
<%!
private String escapeHtml(String value) {
    if (value == null) return "";
    return value.replace("&", "&amp;")
                .replace("<", "&lt;")
                .replace(">", "&gt;")
                .replace("\"", "&quot;")
                .replace("'", "&#39;");
}
%>

<!-- 신청자명 또는 물품명 검색 메서드 -->
<%!
/* [2026-10-08 수정] 저장형 XSS 방지를 위한 HTML 출력 이스케이프 */
private static String rentalManageTextHtml(String value) {
    if (value == null) return "";
    return value.replace("&", "&amp;").replace("<", "&lt;")
        .replace(">", "&gt;").replace("\"", "&quot;").replace("'", "&#39;");
}

/* [2026-10-08 수정] 저장형 XSS 방지를 위한 HTML 속성 이스케이프 */
private static String rentalManageAttr(String value) {
    return rentalManageTextHtml(value).replace("\r", "&#13;").replace("\n", "&#10;");
}

private boolean matchesKeyword(RentalBean rbean, ProductBean pbean, String keyword) {

    if (keyword == null || keyword.trim().isEmpty()) {
        return true;
    }

    String userName = rbean.getUserName() != null
            ? rbean.getUserName() : "";

    String itemName = pbean != null && pbean.getItemName() != null
            ? pbean.getItemName() : "";

    keyword = keyword.trim();

    return userName.contains(keyword) || itemName.contains(keyword);
}

private String getRentGradeLabel(String rentGrade) {

    if ("EXCELLENT".equals(rentGrade)) return "우수";
    if ("CAUTION".equals(rentGrade)) return "주의";
    if ("LIMITED".equals(rentGrade)) return "제한";
    if ("NORMAL".equals(rentGrade)) return "일반";

    return null;
}

private String getRentGradeBadgeClass(String rentGrade) {

    if ("EXCELLENT".equals(rentGrade)) return "b-mint";
    if ("CAUTION".equals(rentGrade)) return "b-yellow";
    if ("LIMITED".equals(rentGrade)) return "b-danger";

    return "b-gray";
}
%>

<%
/* 화면 16 · 신청·반납 처리   담당 : 쉐어 ②
   기능 : RNT-02 ~ RNT-09, MYP-06 / 테이블 : rental, item, return_alert
   ── 승인할 때 item 1대를 고른다. 이때 item.status 가 ABLE → RENT 로 바뀐다.
   ── 반납 처리하면 RENT → CHECK(점검) 또는 ABLE 로 돌아간다. */
   
request.setAttribute("menu",  "agency");
request.setAttribute("title", "신청·반납 처리");
if (!"AGENCY".equals(session.getAttribute("typeKey"))) { response.sendRedirect(request.getContextPath()+"/index.jsp"); return; }

String st = request.getParameter("st");
if (!"REQUESTED".equals(st)
        && !"APPROVED".equals(st)
        && !"RENTED".equals(st)
        && !"RETURNED".equals(st)
        && !"OVERDUE".equals(st)
        && !"DONE".equals(st)) {
    st = "REQUESTED";
}

String keyword = request.getParameter("keyword");

if(keyword == null) keyword = "";

keyword = keyword.trim();

/* 목록 페이지 번호 */
int nowPage = 1;

try {
    String nowPageParam = request.getParameter("nowPage");

    if (nowPageParam != null && !nowPageParam.trim().isEmpty()) {
        nowPage = Integer.parseInt(nowPageParam);
    }
} catch (NumberFormatException e) {
    nowPage = 1;
}

/* 잘못된 페이지 번호가 들어온 경우 1페이지로 처리 */
if (nowPage < 1) {
    nowPage = 1;
}

RentalMgr rmgr = new RentalMgr();
ProductMgr pmgr = new ProductMgr();
ItemMgr imgr = new ItemMgr();

int agencyNo = pmgr.getAgencyNo((String)session.getAttribute("idKey"));

/* 해당 기관의 연체 상태 갱신 */
rmgr.updateOverdueRental(agencyNo);

/* 연체 회원 신뢰등급 재산정 */
Vector<String> overdueMembers = rmgr.getOverdueMemberList(agencyNo);

/* (참고) 별도의 자동 배치/스케줄러 방식은 사용하지 않음. 
	대여 관리 페이지 접근 시점에 알림 처리를 수행하도록 구현*/
/* 연체 대여 건 알림 생성 */
AlarmMgr alarmMgr = new AlarmMgr();

Vector<RentalBean> overdueRentals = rmgr.getOverdueRentalList(agencyNo);

for (RentalBean overdueRental : overdueRentals) {

    String alarmKind = "RENTAL";

    String alarmContent =
        "'" + overdueRental.getItemName()
        + "'의 반납 예정일이 지났습니다. 물품을 반납해 주세요.";

    String linkUrl =
        "/mypage/index.jsp?tab=rental&rental_no="
        + overdueRental.getRentalNo();

    /* 같은 대여 건의 동일한 연체 알림이 이미 있으면 생성하지 않음 */
    boolean exists = alarmMgr.existsRentalAlarm(
        overdueRental.getMemberId(),
        alarmKind,
        linkUrl,
        alarmContent
    );

    if (!exists) {

        AlarmBean alarm = new AlarmBean();

        alarm.setMemberId(overdueRental.getMemberId());
        alarm.setAlarmKind(alarmKind);
        alarm.setContent(alarmContent);
        alarm.setLinkUrl(linkUrl);

        alarmMgr.insertAlarm(alarm);
    }
}

/* 반납 1일 전 알림 생성 */
Vector<RentalBean> tomorrowRentals =
    rmgr.getTomorrowReturnRentalList(agencyNo);

for (RentalBean tomorrowRental : tomorrowRentals) {

    String alarmKind = "RENTAL";

    String alarmContent =
        "'" + tomorrowRental.getItemName()
        + "'의 반납 예정일이 내일입니다.";

    String linkUrl =
        "/mypage/index.jsp?tab=rental&rental_no="
        + tomorrowRental.getRentalNo();

    boolean exists = alarmMgr.existsRentalAlarm(
        tomorrowRental.getMemberId(),
        alarmKind,
        linkUrl,
        alarmContent
    );

    if (!exists) {

        AlarmBean alarm = new AlarmBean();

        alarm.setMemberId(tomorrowRental.getMemberId());
        alarm.setAlarmKind(alarmKind);
        alarm.setContent(alarmContent);
        alarm.setLinkUrl(linkUrl);

        alarmMgr.insertAlarm(alarm);
    }
}

for(String memberId : overdueMembers){
	rmgr.updateRentGrade(memberId);
}

/* 대여 목록 조회 */
Vector<RentalBean> rlist = rmgr.getRentalList(agencyNo);
HashMap<Integer, String> rentGradeMap = rmgr.getRentalRentGradeMap(agencyNo);

/*
 * 신청·반납 처리 공통 페이지네이션
 * - 현재 선택된 탭(st)에 해당하는 대여 건만 pageList에 저장
 * - 검색어가 있는 경우 기존 검색 조건도 동일하게 적용
 */
Vector<RentalBean> pageList = new Vector<RentalBean>();

for (RentalBean pageRental : rlist) {

    ProductBean pageProduct = pmgr.getProduct(pageRental.getProductNo());

    /* 검색 조건 적용 */
    if (!matchesKeyword(pageRental, pageProduct, keyword)) {
        continue;
    }

    boolean includePage = false;

    if ("REQUESTED".equals(st)) {

        includePage = "REQUESTED".equals(pageRental.getStatus());

    } else if ("APPROVED".equals(st)) {

        includePage = "APPROVED".equals(pageRental.getStatus());

    } else if ("RENTED".equals(st)) {

        includePage = "RENTED".equals(pageRental.getStatus());

    } else if ("RETURNED".equals(st)) {

        /*
         * 점검 대기
         * - 반납 완료
         * - 점검 결과 없음
         * - 실물 상태 CHECKING
         */
        ItemBean pageItem = imgr.getItem(pageRental.getItemNo());

        includePage = "RETURNED".equals(pageRental.getStatus())
                && (pageRental.getCheckResult() == null
                    || pageRental.getCheckResult().trim().isEmpty())
                && pageItem != null
                && "CHECKING".equals(pageItem.getStatus());

    } else if ("OVERDUE".equals(st)) {

        includePage = "OVERDUE".equals(pageRental.getStatus());

    } else if ("DONE".equals(st)) {

        /*
         * 완료
         * - 반납 완료
         * - 점검 결과 저장 완료
         */
        includePage = "RETURNED".equals(pageRental.getStatus())
                && pageRental.getCheckResult() != null
                && !pageRental.getCheckResult().trim().isEmpty();
    }

    if (includePage) {
        pageList.add(pageRental);
    }
}

/* 한 페이지에 표시할 목록 수 */
int numPerPage = 5;

/* 페이지 번호는 최대 5개씩 표시 */
int pagePerBlock = 5;

/* 현재 탭의 검색 결과 전체 건수 */
int totalRecord = pageList.size();

/* 전체 페이지 수 */
int totalPage = (int)Math.ceil((double)totalRecord / numPerPage);

/* 존재하지 않는 페이지가 요청되면 마지막 페이지로 보정 */
if (totalPage > 0 && nowPage > totalPage) {
    nowPage = totalPage;
}

/* 현재 페이지에서 사용할 시작/끝 위치 */
int pageStart = (nowPage - 1) * numPerPage;
int pageEnd = Math.min(pageStart + numPerPage, totalRecord);

/* 탭별 실제 건수 */
int requestedCount = 0;
int approvedCount = 0;
int rentedCount = 0;
int returnedCount = 0;
int overdueCount = 0;
int doneCount = 0;

for (RentalBean rbean : rlist) {

    if ("REQUESTED".equals(rbean.getStatus())) {
        requestedCount++;

    } else if ("APPROVED".equals(rbean.getStatus())) {
        approvedCount++;

    } else if ("RENTED".equals(rbean.getStatus())) {
        rentedCount++;

    } else if ("RETURNED".equals(rbean.getStatus())) {
        ItemBean item = imgr.getItem(rbean.getItemNo());
        
        /* 점검 대기 건수
        	- 반납은 완료되었지만 아직 점검 결과가 없는 대여 건
        	- 현재 실물 상태가 CHECKING인 경우만 점검 대기로 계산
        	- 과거에 점검이 완료된 동일 실물의 대여 건이 다시 집계되지 않도록 checkResult가 없는 경우만 포함*/
        	boolean checkPending = (rbean.getCheckResult() == null || rbean.getCheckResult().trim().isEmpty())
            									&& item != null && "CHECKING".equals(item.getStatus());
        
        if(checkPending) returnedCount++;
        
        /* 점검 결과가 저장된 반납 건은 완료 건수로 계산 */
        if(rbean.getCheckResult() != null && !rbean.getCheckResult().trim().isEmpty()) doneCount++;

    } else if ("OVERDUE".equals(rbean.getStatus())) {
        overdueCount++;
    }
}

PageText pageTxt = new PageText("share/rentalmanage", "ADMIN".equals(session.getAttribute("typeKey")));
%>
<%@ include file="/inc/top.jsp" %>

<script>
	/* 거절 팝업 JS */
	function openReject(rentalNo) {
	    document.getElementById("rejectRentalNo").value = rentalNo;
	    document.getElementById("rejectModal").style.display = "flex";
	}
	
	function closeReject() {
	    document.getElementById("rejectModal").style.display = "none";
	}
	
	/* 점검 팝업 JS */
	function openCheck(rentalNo, itemNo) {
	    document.getElementById("checkRentalNo").value = rentalNo;
	    document.getElementById("checkItemNo").value = itemNo;
	    toggleCleanDate();
	    document.getElementById("checkModal").style.display = "flex";
	}

	function closeCheck() {
	    document.getElementById("checkModal").style.display = "none";
	    document.getElementById("checkForm").reset();
	    toggleCleanDate();
	}
	
	/* 정상 점검일 때만 소독일을 입력한다. */
	function toggleCleanDate() {
	    const result = document.querySelector(
	        'input[name="check_result"]:checked'
	    );
	    const cleanDate = document.getElementById("cleanDate");
	    const cleanDateField = document.getElementById("cleanDateField");

	    if (result && result.value === "NORMAL") {
	        cleanDate.disabled = false;
	        cleanDate.required = true;
	        cleanDateField.style.display = "";
	    } else {
	        cleanDate.disabled = true;
	        cleanDate.required = false;
	        cleanDate.value = "";
	        cleanDateField.style.display = "none";
	    }
	}
	
	/* 버튼의 data 속성에서 배송 정보를 읽어 팝업에 표시 */
	function openDeliveryFromButton(button) {
	    openDelivery(
	        button.dataset.name,
	        button.dataset.phone,
	        button.dataset.addr
	    );
	}

	/* 배송 정보 팝업 JS */
	function openDelivery(name, phone, addr) {
	    document.getElementById("deliveryName").textContent = name || "-";
	    document.getElementById("deliveryPhone").textContent = phone || "-";
	    document.getElementById("deliveryAddr").textContent = addr || "-";

	    document.getElementById("deliveryModal").style.display = "flex";
	}

	function closeDelivery() {
	    document.getElementById("deliveryModal").style.display = "none";
	}
	
	/* 연장 거절 팝업 JS */
	function openExtendReject(rentalNo) {
		document.getElementById("extendRejectRentalNo").value = rentalNo;
		document.getElementById("extendRejectModal").style.display = "flex";
	}

	function closeExtendReject() {
		document.getElementById("extendRejectModal").style.display = "none";
	}

	/* 버튼의 data 속성에서 신청 정보를 읽어 팝업에 표시 */
	function openApplicantFromButton(button) {
	    openApplicant(
	        button.dataset.age,
	        button.dataset.weight,
	        button.dataset.memo
	    );
	}
	
	/* 신청 정보 상세보기 팝업 JS */
	function openApplicant(age, weight, memo) {
	    document.getElementById("applicantAge").textContent = age;
	    document.getElementById("applicantWeight").textContent = weight;
	    document.getElementById("applicantMemo").textContent = memo;

	    document.getElementById("applicantModal").style.display = "flex";
	}

	function closeApplicant() {
	    document.getElementById("applicantModal").style.display = "none";
	}
	
	/* 점검 결과에 따라 소독일 입력 여부를 제어 */
	function toggleCleanDate() {
	    const result = document.querySelector(
	        'input[name="check_result"]:checked'
	    );

	    const cleanDate = document.getElementById("cleanDate");
	    const cleanDateField = document.getElementById("cleanDateField");

	    if (result && result.value === "NORMAL") {
	        cleanDate.disabled = false;
	        cleanDate.required = true;
	        cleanDateField.style.display = "";
	    } else {
	        cleanDate.disabled = true;
	        cleanDate.required = false;
	        cleanDate.value = "";
	        cleanDateField.style.display = "none";
	    }
	}
	
	/* 승인 취소 모달 열기 */
	function openCancelModal(rentalNo) {
	    const modal = document.getElementById("cancelModal");
	    const rentalInput = document.getElementById("cancelRentalNo");

	    if (!modal || !rentalInput) return;

	    rentalInput.value = rentalNo;
	    modal.hidden = false;
	}

	/* 승인 취소 모달 닫기 */
	function closeCancelModal() {
	    const modal = document.getElementById("cancelModal");

	    if (!modal) return;

	    modal.hidden = true;
	    document.getElementById("cancelRentalNo").value = "";
	}
</script>

<style>
main{width:1200px;margin:0 auto;padding:30px 0 80px; min-height: 500px} /* 목록이 적거나 없을 때 footer가 위로 올라오는 현상 방지를 위해 min-height 추가 */
.tb{background:#fff;border:1px solid var(--line);border-radius:var(--r-lg);overflow:hidden;box-shadow:0 5px 18px rgba(35,66,61,.035)}
table.list .nm3{font-weight:700}
table.list .sm{font-size:12px;color:#9ba7a4;display:block;margin-top:3px}
table.list .act2{display:flex;gap:6px;white-space:nowrap}
.sel{height:34px;border:1px solid #dce9e5;border-radius:8px;padding:0 9px;font-size:13px;
  background:#fff;color:var(--text);outline:0}
.late{color:var(--danger);font-weight:700}
.head2{display:flex;align-items:center;margin-bottom:16px}
.head2 .tabs{flex:1}
.head2 .srch{display:flex;gap:8px}
.head2 .srch input{height:40px;width:200px;border:1px solid #dce9e5;border-radius:var(--r-sm);
  padding:0 13px;font-size:14px;outline:0}
  
/* 거절 메시지 팝업 style */
.reject-modal{
  display:none;
  position:fixed;
  inset:0;
  background:rgba(0,0,0,.35);
  align-items:center;
  justify-content:center;
  z-index:1000;
}

.reject-box{
  width:420px;
  background:#fff;
  border-radius:var(--r-lg);
  padding:26px;
}

.reject-box h3{
  margin:0 0 8px;
}

.reject-box p{
  margin:0 0 16px;
  color:var(--sub);
  font-size:14px;
}

.reject-reason{
  width:100%;
  height:100px;
  box-sizing:border-box;
  resize:none;
  border:1px solid var(--line);
  border-radius:var(--r-sm);
  padding:12px;
  font-family:inherit;
  font-size:14px;
  outline:0;
}

.reject-buttons{
  display:flex;
  justify-content:flex-end;
  gap:8px;
  margin-top:16px;
}

/* 점검 처리 팝업 style */
.check-modal {
    display: none;
    position: fixed;
    inset: 0;
    background: rgba(0,0,0,.35);
    align-items: center;
    justify-content: center;
    z-index: 1000;
}

.check-box {
    width: 460px;
    background: #fff;
    border: 1px solid var(--line);
    border-radius: var(--r-lg);
    padding: 24px;
}

.check-box h3 {
    margin: 0 0 6px;
}

.check-desc {
    margin: 0 0 20px;
    color: var(--sub);
    font-size: 13px;
}

.check-box .field {
    margin-bottom: 18px;
}

.check-box textarea {
    width: 100%;
    min-height: 90px;
    box-sizing: border-box;
}

.check-actions {
    display: flex;
    justify-content: flex-end;
    gap: 8px;
    margin-top: 20px;
}

/* 배송 정보 팝업 style */
.delivery-modal{
    display:none;
    position:fixed;
    inset:0;
    background:rgba(0,0,0,.35);
    align-items:center;
    justify-content:center;
    z-index:1000;
}

.delivery-box{
    width:420px;
    background:#fff;
    border:1px solid var(--line);
    border-radius:var(--r-lg);
    padding:24px;
}

.delivery-box h3{
    margin:0 0 6px;
}

.delivery-desc{
    margin:0 0 20px;
    color:var(--sub);
    font-size:13px;
}

.delivery-info{
    border-top:1px solid var(--line);
}

.delivery-row{
    display:flex;
    padding:13px 0;
    border-bottom:1px solid var(--line);
    font-size:14px;
}

.delivery-label{
    width:80px;
    flex-shrink:0;
    font-weight:700;
}

.delivery-value{
    flex:1;
    line-height:1.6;
    word-break:break-all;
}

.delivery-actions{
    display:flex;
    justify-content:flex-end;
    margin-top:20px;
}

.rental-actions{
	display:flex;
	align-items:center;
	justify-content:flex-end;
	gap:18px;
	white-space:nowrap;
}

.extend-actions .act2,
.return-actions{
	display:flex;
	align-items:center;
	gap:8px;
}

.return-actions .act2{
	display:inline-flex;
	margin:0;
}
	
/* 신청 정보 상세보기 style */
.applicant-detail{
    display:block;
    margin-top:5px;
    padding:0;
    border:0;
    background:none;
    color:var(--mint-dark);
    font-family:inherit;
    font-size:12px;
    font-weight:700;
    cursor:pointer;
}

.applicant-detail:hover{
    text-decoration:underline;
}

.applicant-modal{
    display:none;
    position:fixed;
    inset:0;
    background:rgba(0,0,0,.35);
    align-items:center;
    justify-content:center;
    z-index:1000;
}

.applicant-box{
    width:420px;
    background:#fff;
    border:1px solid var(--line);
    border-radius:var(--r-lg);
    padding:24px;
}

.applicant-box h3{
    margin:0 0 6px;
}

.applicant-desc{
    margin:0 0 20px;
    color:var(--sub);
    font-size:13px;
}

.applicant-info{
    border-top:1px solid var(--line);
}

.applicant-row{
    display:flex;
    padding:13px 0;
    border-bottom:1px solid var(--line);
    font-size:14px;
}

.applicant-label{
    width:80px;
    flex-shrink:0;
    font-weight:700;
}

.applicant-value{
    flex:1;
    line-height:1.6;
    word-break:break-word;
}

.applicant-actions{
    display:flex;
    justify-content:flex-end;
    margin-top:20px;
}

/* 승인 취소 모달 */
.cancel-modal-overlay {
    position: fixed;
    inset: 0;
    background: rgba(0, 0, 0, 0.45);
    display: flex;
    align-items: center;
    justify-content: center;
    z-index: 9999;
    padding: 20px;
}

.cancel-modal-overlay[hidden] {
    display: none;
}

.cancel-modal-box {
    width: 100%;
    max-width: 420px;
    background: #fff;
    border-radius: 16px;
    padding: 28px;
    box-shadow: 0 12px 36px rgba(0, 0, 0, 0.15);
}

.cancel-modal-box h3 {
    margin: 0 0 16px;
    font-size: 20px;
    font-weight: 700;
}

.cancel-modal-box p {
    margin: 0 0 12px;
    line-height: 1.6;
}

.cancel-modal-desc {
    color: #666;
    font-size: 14px;
    line-height: 1.6;
}

.cancel-modal-actions {
    display: flex;
    justify-content: flex-end;
    gap: 8px;
    margin-top: 24px;
}
</style>

<section class="page-head">
  <div class="page-head-inner">
    <div class="crumb">복지용구 &nbsp;›&nbsp; <b>신청·반납 처리</b></div>
    <h1><%=pageTxt.text("share.rentalmanage.head.title")%></h1>
    <p><%=pageTxt.text("share.rentalmanage.head.desc")%></p>
  </div>
</section>

<main>
  <div class="head2">
    <div class="tabs">
      <a class="<%= "REQUESTED".equals(st)?"on":"" %>" href="?st=REQUESTED">승인 대기 <b>(<%=requestedCount%>)</b></a>
      <a class="<%= "APPROVED".equals(st)?"on":"" %>" href="?st=APPROVED">수령 대기 <b>(<%=approvedCount%>)</b></a>
      <a class="<%= "RENTED".equals(st)?"on":"" %>"    href="?st=RENTED">대여 중 <b>(<%=rentedCount%>)</b></a>
      <a class="<%= "RETURNED".equals(st)?"on":"" %>"  href="?st=RETURNED">점검 대기 <b>(<%=returnedCount%>)</b></a>
      <a class="<%= "OVERDUE".equals(st)?"on":"" %>" href="?st=OVERDUE">연체 <b>(<%=overdueCount%>)</b></a>
      <a class="<%= "DONE".equals(st)?"on":"" %>"    href="?st=DONE">완료 <b>(<%=doneCount%>)</b></a>
    </div>
    <form class="srch" method="get">
      <input type="hidden" name="st" value="<%=escapeHtml(st)%>">
      <input type="text" name="keyword" value="<%=escapeHtml(keyword)%>" placeholder="신청자 이름 또는 물품">
      <button type="submit" class="btn btn-ghost">찾기</button>
    </form>
  </div>

  <div class="tb">
    <table class="list">
      <thead>
        <tr>
          <th style="width:52px">번호</th>
          <th style="width:180px">물품</th>
          <th style="width:150px">신청자</th>
          <th style="width:200px">기간</th>
          <th style="width:120px">수령</th>
          <th style="width:120px">상태</th>
          <th style="width:300px">처리</th>
        </tr>
      </thead>
      <tbody>
      <!-- 승인 대기 : 실물을 고르고 승인 -->
      <%if("REQUESTED".equals(st)){
	      for(int i = pageStart; i < pageEnd; i++){ 
	    	  RentalBean rbean = pageList.get(i);
	    	  ProductBean pbean = pmgr.getProduct(rbean.getProductNo());
	          String rentGrade = rentGradeMap.get(rbean.getRentalNo());
	          String rentGradeLabel = getRentGradeLabel(rentGrade);
	   %>
	      	<tr>
	      		<td><%=rbean.getRentalNo()%></td>
	      		<td>
	      			<span class="nm3"><%=escapeHtml(pbean != null ? pbean.getItemName() : "-" )%></span>
	      			<span class="sm"><%=escapeHtml(pbean != null ? pbean.getCategory() : "-" ) %></span>
	      		</td>
	      		<td>
	      			<%=escapeHtml(rbean.getUserName())%>
	                  <%if (rentGradeLabel != null) { %>
	                    <span class="badge <%=getRentGradeBadgeClass(rentGrade)%>"><%=rentGradeLabel%></span>
	                  <%} %>
	      			<span class="sm"><%=escapeHtml(rbean.getUserPhone())%></span>
	      			
	      			<%-- 신청 정보를 HTML 속성에 안전하게 저장하여 팝업에 전달 --%>
					<button type="button" class="btn btn-ghost btn-sm"
					        data-age="<%=rbean.getUserAge() > 0 ? rbean.getUserAge() + "세" : "-"%>"
					        data-weight="<%=rbean.getUserWeight() > 0 ? rbean.getUserWeight() + "kg" : "-"%>"
					        data-memo="<%=escapeHtml(
					            rbean.getRequestMemo() != null
					            && !rbean.getRequestMemo().trim().isEmpty()
					                ? rbean.getRequestMemo() : "-"
					        )%>"
        					onclick="openApplicantFromButton(this)">
    					상세보기
					</button>
	      		</td>
	      		<td>
	      			<%=escapeHtml(rbean.getStartDate())%> ~ <%=escapeHtml(rbean.getDueDate())%>
	      			<span class="sm"><%=rbean.getPeriodDays()%>일</span>
	      		</td>
	      		<td>
				    <%if("DELIVERY".equals(rbean.getGetType())){ %>
				        배송
				        <button type="button" class="btn btn-ghost btn-sm"
				            data-name="<%=escapeHtml(rbean.getRecvName())%>"
				            data-phone="<%=escapeHtml(rbean.getRecvPhone())%>"
				            data-addr="<%=escapeHtml(rbean.getRecvAddr())%>"
				            onclick="openDeliveryFromButton(this)">
				            정보
				        </button>
				    <%}else{ %>
				        방문
				    <%} %>
				</td>
	      		<td><span class="badge b-yellow">승인 대기</span></td>
	      		<td>
	      			<%Vector<ItemBean> ilist = imgr.getItemList(rbean.getProductNo());%>
	      			<form class="act2" method="post" action="<%=request.getContextPath()%>/share/rentalProc.jsp">
	      				<input type="hidden" name="act" value="approve">
	      				<input type="hidden" name="rental_no" value="<%=rbean.getRentalNo()%>">
	      				<select class="sel" name="item_no" required>
	      					<option value="">실물 고르기</option>
	      					<%for(ItemBean ibean : ilist){ 
	      							if(!"AVAILABLE".equals(ibean.getStatus())) continue;
	      					%>
	      					<option value="<%=ibean.getItemNo()%>">
	      						<%=escapeHtml(ibean.getMgmtNo())%>(<%=escapeHtml(ibean.getGrade())%>)
	      					</option>
	      					<%}%>
	      				</select>
	      				<button type="submit" class="btn btn-primary btn-sm">승인</button>
	      				<button type="button" class="btn btn-ghost btn-sm" onclick="openReject(<%=rbean.getRentalNo()%>)">
	    					거절
						</button>
	      			</form>
	      		</td>
	      	</tr>
      <%
      		}
      	}
      %>
      
      <!-- 수령 대기 : 승인된 실물을 수령 처리 -->
      <%if("APPROVED".equals(st)){
    	  for (int i = pageStart; i < pageEnd; i++) {

    	        RentalBean rbean = pageList.get(i);

    	        ProductBean pbean = pmgr.getProduct(rbean.getProductNo());

    	        ItemBean ibean = imgr.getItem(rbean.getItemNo());
	          String rentGrade = rentGradeMap.get(rbean.getRentalNo());
	          String rentGradeLabel = getRentGradeLabel(rentGrade);
		  %>
		  	<tr>
		  		<td><%=rbean.getRentalNo()%></td>
		  		<td>
		  			<span class="nm3"><%=escapeHtml(pbean != null ? pbean.getItemName() : "-" )%></span>
		  			<span class="sm"><%=escapeHtml(pbean != null ? pbean.getCategory() : "-" )%></span>
		  		</td>
		  		<td>
		  			<%=escapeHtml(rbean.getUserName())%>
	                  <%if ("REQUESTED".equals(rbean.getExtStatus()) && rentGradeLabel != null) { %>
	                    <span class="badge <%=getRentGradeBadgeClass(rentGrade)%>"><%=rentGradeLabel%></span>
	                  <%} %>
		  			<span class="sm"><%=escapeHtml(rbean.getUserPhone())%></span>
		  		</td>
		  		<td>
		  			<%=escapeHtml(rbean.getStartDate())%> ~ <%=escapeHtml(rbean.getDueDate())%>
	        		<span class="sm"><%=rbean.getPeriodDays()%>일</span>
		  		</td>
		  		<td>
		  			<%if("DELIVERY".equals(rbean.getGetType())){ %>
		  					배송
		  					<button type="button" class="btn btn-ghost btn-sm"
							    data-name="<%=escapeHtml(rbean.getRecvName())%>"
							    data-phone="<%=escapeHtml(rbean.getRecvPhone())%>"
							    data-addr="<%=escapeHtml(rbean.getRecvAddr())%>"
							    onclick="openDeliveryFromButton(this)">
						    	정보
							</button>
		  			<%}else{ %>
		  					방문
		  			<%} %>
				</td>
		  		<td><span class="badge b-mint">수령 대기</span></td>
		  		<td>
    				<div style="display:flex; align-items:center; gap:8px; flex-wrap:wrap;">
				        <!-- 수령 처리 -->
				        <form method="post" action="<%=request.getContextPath()%>/share/rentalProc.jsp" style="margin:0;">
				            <input type="hidden" name="act" value="receive">
				            <input type="hidden" name="rental_no" value="<%=rbean.getRentalNo()%>">
				            <input type="hidden" name="item_no" value="<%=rbean.getItemNo()%>">
				            <button type="submit" class="btn btn-primary btn-sm">수령 처리</button>
				        </form>

				        <!-- 승인 취소 -->
				        <button type="button" class="btn btn-ghost btn-sm" onclick="openCancelModal(<%=rbean.getRentalNo()%>)">
				            승인 취소
				        </button>
    				</div>

				    <%if(ibean != null){%>
				        <span class="sm"><%=escapeHtml(ibean.getMgmtNo())%>(<%=escapeHtml(ibean.getGrade())%>)</span>
				    <%}%>
				</td>
		  	</tr>
	  <%
	  		}
      	}
	  %>
	  
      <!-- 대여 중 : 반납 처리 -->
      <%if("RENTED".equals(st)){
    	  for (int i = pageStart; i < pageEnd; i++) {

    	        RentalBean rbean = pageList.get(i);
    	        /* 10월 7일 */
    	        String rentGrade = rentGradeMap.get(rbean.getRentalNo());
    	        
    	        ProductBean pbean = pmgr.getProduct(rbean.getProductNo());

    	        ItemBean ibean = imgr.getItem(rbean.getItemNo());
      %>
      		<tr>
      			<td><%=rbean.getRentalNo()%></td>
      			<td>
      				<span class="nm3"><%=escapeHtml(pbean != null ? pbean.getItemName() : "-" )%></span>
      				<span class="sm"><%=escapeHtml(pbean != null ? pbean.getCategory() : "-" )%></span>
      			</td>
      			<td>
      				<%=escapeHtml(rbean.getUserName())%>
      				<span class="sm"><%=escapeHtml(rbean.getUserPhone())%></span>
      			</td>
      			<td>
      				<%=escapeHtml(rbean.getStartDate())%> ~ <%=escapeHtml(rbean.getDueDate())%>
      				<span class="sm"><%=rbean.getPeriodDays()%>일</span>
      			</td>
      			<td>
      				<%if("DELIVERY".equals(rbean.getGetType())){ %>
		  					배송
		  					<%-- 배송 정보를 HTML 속성에 안전하게 저장하여 팝업에 전달 --%>
							<button type="button" class="btn btn-ghost btn-sm"
							        data-name="<%=escapeHtml(rbean.getRecvName())%>"
							        data-phone="<%=escapeHtml(rbean.getRecvPhone())%>"
							        data-addr="<%=escapeHtml(rbean.getRecvAddr())%>"
							        onclick="openDeliveryFromButton(this)">
							    정보
							</button>
		  			<%}else{ %>
		  					방문
		  			<%} %>
      			</td>
      			<td>

	      		<%
	      			LocalDate today = LocalDate.now();
	      			LocalDate dueDate = LocalDate.parse(rbean.getDueDate());
	      			long dDay = ChronoUnit.DAYS.between(today, dueDate);
	      		%>
	      		<% if (dDay > 7) { %>
	      			<span class="badge b-yellow">대여 중</span>
	      		<% } else if (dDay > 0) { %>
	      			<span class="badge b-yellow">D-<%=dDay%></span>
	      		<% } else { %>
	      			<span class="badge b-yellow">오늘</span>
	      		<% } %>
       			<%if("REQUESTED".equals(rbean.getExtStatus())){ %>
       				<span class="sm">연장 신청 <%=rbean.getExtDays()%>일</span>

	                    <%if ("EXCELLENT".equals(rentGrade)) { %>
	                      <span class="badge b-mint">우선</span>
	                    <%} %>
      				<%} %>
      			</td>
      			<td>
      				<div class="rental-actions">
	      				<%if("REQUESTED".equals(rbean.getExtStatus())){ %>
	      					<div class="extend-actions">
		      					<form class="act2" method="post" action="<%=request.getContextPath()%>/share/rentalProc.jsp">
		      						<input type="hidden" name="act" value="extendApprove">
			      					<input type="hidden" name="rental_no" value="<%=rbean.getRentalNo()%>">
			      					<button type="submit" class="btn btn-primary btn-sm">연장 승인</button>
			      					<button type="button" class="btn btn-ghost btn-sm" onclick="openExtendReject(<%=rbean.getRentalNo()%>)">
			      						연장 거절
			      					</button>
		      					</form>
	      					</div>
      				<%} %>
      				<%if(ibean != null){ %>
      					<div class="return-actions">
      						<span><%=escapeHtml(ibean.getMgmtNo())%>(<%=escapeHtml(ibean.getGrade())%>)</span>
      						<form class="act2" method="post" action="<%=request.getContextPath()%>/share/rentalProc.jsp">
	      						<input type="hidden" name="act" value="return">
	      						<input type="hidden" name="rental_no" value="<%=rbean.getRentalNo()%>">
	      						<input type="hidden" name="item_no" value="<%=rbean.getItemNo()%>">
	      						<button type="submit" class="btn btn-primary btn-sm">반납 처리</button>
      						</form>
      					</div>
      				<%}%>
      			</div>
      		</td>
      	</tr>
      <%
      		}
      	}
      %>
      
      <!-- 점검 대기: 반납된 실물의 상태 점검 -->
      <%if("RETURNED".equals(st)){ 
    	  for (int i = pageStart; i < pageEnd; i++) {

    	        RentalBean rbean = pageList.get(i);
			
    	        ProductBean pbean = pmgr.getProduct(rbean.getProductNo());

    	        ItemBean ibean = imgr.getItem(rbean.getItemNo());
      %>
      		<tr>
      			<td><%=rbean.getRentalNo()%></td>
      			<td>
      				<span class="nm3"><%=escapeHtml(pbean != null ? pbean.getItemName() : "-" )%></span>
      				<span class="sm"><%=escapeHtml(pbean != null ? pbean.getCategory() : "-" ) %></span>
      			</td>
      			<td><%=escapeHtml(rbean.getUserName())%></td>
      			<td>
      				<%=escapeHtml(rbean.getStartDate())%> ~ <%=escapeHtml(rbean.getDueDate())%>
      				<span class="sm"><%=rbean.getPeriodDays()%>일</span>
      			</td>
      			<td>
      				<%if("DELIVERY".equals(rbean.getGetType())){ %>
		  					배송
		  					<%-- 배송 정보를 HTML 속성에 안전하게 저장하여 팝업에 전달 --%>
							<button type="button" class="btn btn-ghost btn-sm"
							        data-name="<%=escapeHtml(rbean.getRecvName())%>"
							        data-phone="<%=escapeHtml(rbean.getRecvPhone())%>"
							        data-addr="<%=escapeHtml(rbean.getRecvAddr())%>"
							        onclick="openDeliveryFromButton(this)">
							    정보
							</button>
		  			<%}else{ %>
		  					방문
		  			<%} %>
      			</td>
      			<td><span class="badge b-yellow">점검 대기</span></td>
      			<td>
      				<span><%=escapeHtml(ibean.getMgmtNo())%>(<%=escapeHtml(ibean.getGrade())%>)</span>
      				<button type="button" class="btn btn-primary btn-sm" onclick="openCheck(<%=rbean.getRentalNo()%>, <%=rbean.getItemNo()%>)">점검 처리</button>
      			</td>
      		</tr>
      <%
      		}
      	}
      %>

      <!-- 연체: 반납 예정일이 지난 대여 건 -->
	  <%if("OVERDUE".equals(st)){
		  for (int i = pageStart; i < pageEnd; i++) {

		        RentalBean rbean = pageList.get(i);

		        ProductBean pbean = pmgr.getProduct(rbean.getProductNo());

		        ItemBean ibean = imgr.getItem(rbean.getItemNo());
      %>
      			<tr>
      				<td><%=rbean.getRentalNo()%></td>
      				<td>
	        			<span class="nm3">
	        				<%=escapeHtml(pbean != null ? pbean.getItemName() : "-" )%>
	        			</span>
	        			<span class="sm">
	                		<%=escapeHtml(pbean != null ? pbean.getCategory() : "-" )%>
	            		</span>
	            	</td>
	            	<td>
	            		<%=escapeHtml(rbean.getUserName())%>
	            		<span class="sm"><%=escapeHtml(rbean.getUserPhone())%></span>
	            	</td>
	            	<td>
	            		<%=escapeHtml(rbean.getStartDate())%> ~ <%=escapeHtml(rbean.getDueDate())%>
	            		<span class="sm late">반납 예정일 경과</span>
	            	</td>
	            	<td>
            			<% if ("DELIVERY".equals(rbean.getGetType())) { %>
                				배송	
                				<%-- 배송 정보를 HTML 속성에 안전하게 저장하여 팝업에 전달 --%>
								<button type="button" class="btn btn-ghost btn-sm"
								        data-name="<%=escapeHtml(rbean.getRecvName())%>"
								        data-phone="<%=escapeHtml(rbean.getRecvPhone())%>"
								        data-addr="<%=escapeHtml(rbean.getRecvAddr())%>"
								        onclick="openDeliveryFromButton(this)">
								    정보
								</button>
			            <% } else { %>
			                방문
			            <% } %>
        			</td>
        			<td>
        				<span class="badge b-danger">연체</span>
        			</td>
        			<td>
        				<%if(ibean != null) { %>
        					<form class="act2" method="post" action="<%=request.getContextPath()%>/share/rentalProc.jsp">
        						<input type="hidden" name="act" value="return">
        						<input type="hidden" name="rental_no" value="<%=rbean.getRentalNo()%>">
        						<input type="hidden" name="item_no" value="<%=rbean.getItemNo()%>">	
        						<span><%=escapeHtml(ibean.getMgmtNo())%>(<%=escapeHtml(ibean.getGrade())%>)</span>	
        						<button type="submit" class="btn btn-primary btn-sm">반납 처리</button>			
        					</form>
        				<%} %>
        			</td>
      			</tr>
      <%
    	  	}
      	} 
      %>
      
	<!-- 완료 : 반납 후 점검까지 완료된 대여 건 -->
	<%if ("DONE".equals(st)) {
    		for (int i = pageStart; i < pageEnd; i++) {

        	RentalBean rbean = pageList.get(i);
			ProductBean pbean = pmgr.getProduct(rbean.getProductNo());
        	ItemBean ibean = imgr.getItem(rbean.getItemNo());

	        String checkText = "";
	
	        if ("NORMAL".equals(rbean.getCheckResult())) {
	            checkText = "정상";
	        } else if ("REPAIR".equals(rbean.getCheckResult())) {
	            checkText = "수리 필요";
	        } else if ("DISCARD".equals(rbean.getCheckResult())) {
	            checkText = "폐기";
	        }
	%>
				<tr>
					<td><%=rbean.getRentalNo()%></td>
					<td>
						<span class="nm3"> <%=escapeHtml(pbean != null ? pbean.getItemName() : "-" )%></span> 
						<span class="sm"> <%=escapeHtml(pbean != null ? pbean.getCategory() : "-" )%></span>
					</td>
					<td>
						<%=escapeHtml(rbean.getUserName())%> 
						<span class="sm"><%=escapeHtml(rbean.getUserPhone())%></span>
					</td>
					<td>
						<%=escapeHtml(rbean.getStartDate())%> ~ <%=escapeHtml(rbean.getDueDate())%> 
						<span class="sm"> 반납 <%=rbean.getReturnDate() != null ? escapeHtml(rbean.getReturnDate()) : "-"%></span>
					</td>
					<td>
						<%if ("DELIVERY".equals(rbean.getGetType())) {%> 
								배송
								<%-- 배송 정보를 HTML 속성에 안전하게 저장하여 팝업에 전달 --%>
								<button type="button" class="btn btn-ghost btn-sm"
								        data-name="<%=escapeHtml(rbean.getRecvName())%>"
								        data-phone="<%=escapeHtml(rbean.getRecvPhone())%>"
								        data-addr="<%=escapeHtml(rbean.getRecvAddr())%>"
								        onclick="openDeliveryFromButton(this)">
								    정보
								</button>
						 <%} else {%> 
						 		방문 
						 <%}%>
					</td>
					<td>
						<span class="badge b-mint">완료</span>
					</td>
					<td>
						<%if (ibean != null) {%> 
							<span><%=escapeHtml(ibean.getMgmtNo())%>(<%=escapeHtml(ibean.getGrade())%>)</span>
						<%}%>
						<span class="sm">점검 결과: <%=escapeHtml(checkText)%></span> 
						<%if (rbean.getCheckMemo() != null && !rbean.getCheckMemo().trim().isEmpty()) {%> 
							<span class="sm"> <%=escapeHtml(rbean.getCheckMemo())%></span> 
						<%}%>
					</td>
				</tr>
			<%
					}
				}
			%>
		</tbody>
    </table>
  </div>

<%
/*
 * 신청·반납 처리 공통 페이지네이션
 * - 현재 선택된 탭(st)을 유지
 * - 검색어(keyword)를 유지
 * - 페이지 번호는 최대 5개씩 표시
 */
if (totalPage > 0) {

    int nowBlock =
            (int)Math.ceil((double)nowPage / pagePerBlock);

    int blockStart =
            (nowBlock - 1) * pagePerBlock + 1;

    int blockEnd =
            Math.min(blockStart + pagePerBlock - 1, totalPage);

    String encodedKeyword =
            java.net.URLEncoder.encode(keyword, "UTF-8");
    String encodedStatus =
            java.net.URLEncoder.encode(st, "UTF-8");
%>

<div class="pager">
    <% if (nowPage > 1) { %>
        <a href="<%=request.getContextPath()%>/share/rentalManage.jsp?st=<%=escapeHtml(encodedStatus)%>&nowPage=<%=nowPage - 1%>&keyword=<%=escapeHtml(encodedKeyword)%>">
            이전
        </a>
    <% } %>
    <%for (int pageNo = blockStart;
             pageNo <= blockEnd;
             pageNo++) {
    %>
        <a class="<%=pageNo == nowPage ? "on" : ""%>"
           href="<%=request.getContextPath()%>/share/rentalManage.jsp?st=<%=escapeHtml(encodedStatus)%>&nowPage=<%=pageNo%>&keyword=<%=escapeHtml(encodedKeyword)%>">
            <%=pageNo%>
        </a>
    <% } %>
    <% if (nowPage < totalPage) { %>
        <a href="<%=request.getContextPath()%>/share/rentalManage.jsp?st=<%=escapeHtml(encodedStatus)%>&nowPage=<%=nowPage + 1%>&keyword=<%=escapeHtml(encodedKeyword)%>">
            다음
        </a>
    <% } %>
</div>
<%}%>

  <p style="font-size:13px;color:var(--sub);margin-top:18px;line-height:1.8">
    <%=pageTxt.text("share.rentalmanage.return.notice")%>
  </p>
  
<!-- 거절 팝업 -->
<div id="rejectModal" class="reject-modal">
    <div class="reject-box">
        <h3><%=pageTxt.text("share.rentalmanage.reject.title")%></h3>
        <p><%=pageTxt.text("share.rentalmanage.reject.desc")%></p>
        <form method="post" action="<%=request.getContextPath()%>/share/rentalProc.jsp">
            <input type="hidden" name="act" value="reject">
            <input type="hidden" name="rental_no" id="rejectRentalNo">
            <textarea name="reason" class="reject-reason" maxlength="200" placeholder="거절 사유를 입력해주세요." required></textarea>
            <div class="reject-buttons">
                <button type="button" class="btn btn-ghost" onclick="closeReject()">취소</button>
                <button type="submit" class="btn btn-primary">거절</button>
            </div>
        </form>
    </div>
</div>

<!-- 점검 처리 팝업 -->
<div id="checkModal" class="check-modal">
    <div class="check-box">
        <h3><%=pageTxt.text("share.rentalmanage.check.title")%></h3>
        <p class="check-desc"><%=pageTxt.text("share.rentalmanage.check.desc")%></p>
        <form id="checkForm" method="post" action="<%=request.getContextPath()%>/share/rentalProc.jsp">
            <input type="hidden" name="act" value="check">
            <input type="hidden" name="rental_no" id="checkRentalNo">
            <input type="hidden" name="item_no" id="checkItemNo">
            <div class="field">
                <%-- 대여 점검 결과 입력 영역 (10월2일21시수정) --%>
                <label>점검 결과</label>
                <label>
                    <input type="radio" name="check_result" value="NORMAL" onchange="toggleCleanDate()" required>
                    <span>정상</span>
                </label>
                <label>
                    <input type="radio" name="check_result" value="REPAIR" onchange="toggleCleanDate()">
                    <span>수리 필요</span>
                </label>
                <label>
                    <input type="radio" name="check_result" value="DISCARD" onchange="toggleCleanDate()">
                    <span>폐기</span>
                </label>
            </div>
            <div class="field">
                <label for="checkMemo">점검 비고</label>
                <textarea id="checkMemo" name="check_memo" maxlength="200" placeholder="점검 내용을 입력해주세요."></textarea>
            </div>

	        <div class="field" id="cleanDateField" style="display:none;">
	            <label for="cleanDate">소독일</label>
	            <input type="date" name="clean_date" id="cleanDate"
	                   value="<%=java.time.LocalDate.now()%>"
	                   max="<%=java.time.LocalDate.now()%>" disabled>
	            <div class="hint">정상 점검 시에만 소독일을 입력합니다.</div>
	        </div>
            
            <div class="check-actions">
                <button type="button" class="btn btn-ghost" onclick="closeCheck()">취소</button>
                <button type="submit" class="btn btn-primary">점검 완료</button>
            </div>
        </form>
    </div>
</div>

<!-- 배송 정보 팝업 -->
<div id="deliveryModal" class="delivery-modal">
    <div class="delivery-box">
        <h3><%=pageTxt.text("share.rentalmanage.delivery.title")%></h3>
        <p class="delivery-desc">
            <%=pageTxt.text("share.rentalmanage.delivery.desc")%>
        </p>

        <div class="delivery-info">
            <div class="delivery-row">
                <span class="delivery-label">받는 분</span>
                <span class="delivery-value" id="deliveryName">-</span>
            </div>

            <div class="delivery-row">
                <span class="delivery-label">연락처</span>
                <span class="delivery-value" id="deliveryPhone">-</span>
            </div>

            <div class="delivery-row">
                <span class="delivery-label">주소</span>
                <span class="delivery-value" id="deliveryAddr">-</span>
            </div>
        </div>

        <div class="delivery-actions">
            <button type="button"
                    class="btn btn-primary"
                    onclick="closeDelivery()">
                확인
            </button>
        </div>
    </div>
</div>

<!-- 대여 연장 거절 팝업 -->
<div id="extendRejectModal" class="reject-modal">
	<div class="reject-box">
		<h3><%=pageTxt.text("share.rentalmanage.extend.reject.title")%></h3>
		<p><%=pageTxt.text("share.rentalmanage.extend.reject.desc")%></p>
		<form method="post" action="<%=request.getContextPath()%>/share/rentalProc.jsp">
			<input type="hidden" name="act" value="extendReject">
			<input type="hidden" name="rental_no" id="extendRejectRentalNo">
			<!-- 최대 200자까지만 입력 가능 -->
			<textarea name="reason" class="reject-reason"  maxlength="200"
				placeholder="연장 거절 사유를 입력해주세요." required></textarea>
			<div class="reject-buttons">
				<button type="button" class="btn btn-ghost" onclick="closeExtendReject()">취소</button>
				<button type="submit" class="btn btn-primary">거절</button>
			</div>
		</form>
	</div>
</div>

<!-- 신청 정보 팝업 -->
<div id="applicantModal" class="applicant-modal">
    <div class="applicant-box">
        <h3><%=pageTxt.text("share.rentalmanage.applicant.title")%></h3>
        <p class="applicant-desc">
             <%=pageTxt.text("share.rentalmanage.applicant.desc")%>
        </p>
        <div class="applicant-info">
            <div class="applicant-row">
                <span class="applicant-label">연세</span>
                <span class="applicant-value" id="applicantAge">-</span>
            </div>
            <div class="applicant-row">
                <span class="applicant-label">몸무게</span>
                <span class="applicant-value" id="applicantWeight">-</span>
            </div>
            <div class="applicant-row">
                <span class="applicant-label">요청사항</span>
                <span class="applicant-value" id="applicantMemo">-</span>
            </div>
        </div>
        <div class="applicant-actions">
            <button type="button" class="btn btn-primary" onclick="closeApplicant()">확인</button>
        </div>
    </div>
</div>

<!-- 대여 승인 취소 확인 팝업 -->
<div id="cancelModal" class="cancel-modal-overlay" hidden>
    <div class="cancel-modal-box"
         role="dialog"
         aria-modal="true"
         aria-labelledby="cancelModalTitle">

        <h3 id="cancelModalTitle"><%=pageTxt.text("share.rentalmanage.cancel.title")%></h3>

        <p><%=pageTxt.text("share.rentalmanage.cancel.confirm")%></p>

        <p class="cancel-modal-desc">
            <%=pageTxt.text("share.rentalmanage.cancel.desc")%>
        </p>

        <form method="post" action="<%=request.getContextPath()%>/share/rentalProc.jsp">
            <input type="hidden" name="act" value="cancelApproved">
            <input type="hidden" name="rental_no" id="cancelRentalNo">
            <div class="cancel-modal-actions">
                <button type="button"
                        class="btn btn-ghost"
                        onclick="closeCancelModal()">
                    닫기
                </button>
                <button type="submit" class="btn btn-primary">
                    승인 취소
                </button>
            </div>
        </form>
    </div>
</div>
</main>

<%@ include file="/inc/bottom.jsp" %>
