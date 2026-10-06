package careshare.share;

/**
 * rental — 대여
 * 대여 신청부터 반납·점검까지의 한 건.
 * DB 설계서 v1.0 의 컬럼 정의를 그대로 옮긴 것이다. 컬럼이 바뀌면 여기도 같이 고친다.
 */
public class RentalBean {

	private int rentalNo;		// 대여 번호
	private int productNo;      // 신청한 제품. 신청은 제품 단위로 한다 (RNT-01)
	private int itemNo;		// 배정된 실물. 기관이 승인할 때 정해진다 (RNT-02)
	private String memberId;		// 신청한 이용자
	private String startDate;		// 희망 대여 시작일
	private int periodDays;		// 대여 기간(일)
	private String dueDate;		// 반납 예정일. 시작일 + 기간으로 계산해 저장한다
	private String visitDatetime;		// 방문 희망 일시
	private String userName;		// 실제 사용자 성명
	private String userRelation;		// 신청자와의 관계
	private String userPhone;		// 실제 사용자 연락처
	private String gradeAgreeYn;		// 장기요양등급 정보 전달 동의 Y/N
	private String requestMemo;		// 요청사항
	private String status;		// REQUESTED / APPROVED / REJECTED / CANCELED / RENTED / OVERDUE / RETURNED
	private String rejectReason;		// 거절 사유 (RNT-03)
	private String rentDate;		// 수령 처리 일시
	private String returnDate;		// 반납 처리 일시
	private String checkResult;		// 점검 결과 — NORMAL / REPAIR / DISCARD
	private String checkMemo;		// 점검 비고
	private String regDate;		// 신청 일시
	
	/* 대여 연장 */
	private int extDays; 			// 연장 신청 일수
	private String extStatus; 	// REQUESTED / APPROVED / REJECTED
	private String extRejectReason;	// 연장 거절 사유
	
	//(10월 2일 추가)
	private String getType;      // 수령 방식 VISIT / DELIVERY
	private String recvName;     // 배송 수령인 이름
	private String recvPhone;    // 배송 수령인 연락처
	private String recvAddr;     // 배송 주소
	
	/* ── 아래는 rental 테이블의 컬럼이 아니다.
	      마이페이지(화면 22) 대여 내역에서 물품·기관 이름을 함께 보여 주려고
	      item · product · agency 를 같이 읽어 담아 두는 자리다.
	      MyPageMgr.listRental() 로 읽을 때만 값이 들어간다. ── */
	private String itemName;		// 제품 이름
	private int agencyNo;		// 기관 번호
	private String agencyName;		// 기관 이름
	private int rentFee;		// 월 대여료
	private int reviewCount;		// 이 대여 건으로 쓴 후기 수. 0 이면 후기 쓰기 대기 (MYP-03)
	
	private int userAge; // 대여 신청에서 사용자 나이
	private int userWeight; // 대여 신청에서 사용자 몸무게 

	public int getRentalNo() { return rentalNo; }
	public void setRentalNo(int rentalNo) { this.rentalNo = rentalNo; }
	public int getItemNo() { return itemNo; }
	public void setItemNo(int itemNo) { this.itemNo = itemNo; }
	public String getMemberId() { return memberId; }
	public void setMemberId(String memberId) { this.memberId = memberId; }
	public String getStartDate() { return startDate; }
	public void setStartDate(String startDate) { this.startDate = startDate; }
	public int getPeriodDays() { return periodDays; }
	public void setPeriodDays(int periodDays) { this.periodDays = periodDays; }
	public String getDueDate() { return dueDate; }
	public void setDueDate(String dueDate) { this.dueDate = dueDate; }
	public String getVisitDatetime() { return visitDatetime; }
	public void setVisitDatetime(String visitDatetime) { this.visitDatetime = visitDatetime; }
	public String getUserName() { return userName; }
	public void setUserName(String userName) { this.userName = userName; }
	public String getUserRelation() { return userRelation; }
	public void setUserRelation(String userRelation) { this.userRelation = userRelation; }
	public String getUserPhone() { return userPhone; }
	public void setUserPhone(String userPhone) { this.userPhone = userPhone; }
	public String getGradeAgreeYn() { return gradeAgreeYn; }
	public void setGradeAgreeYn(String gradeAgreeYn) { this.gradeAgreeYn = gradeAgreeYn; }
	public String getRequestMemo() { return requestMemo; }
	public void setRequestMemo(String requestMemo) { this.requestMemo = requestMemo; }
	public String getStatus() { return status; }
	public void setStatus(String status) { this.status = status; }
	public String getRejectReason() { return rejectReason; }
	public void setRejectReason(String rejectReason) { this.rejectReason = rejectReason; }
	public String getRentDate() { return rentDate; }
	public void setRentDate(String rentDate) { this.rentDate = rentDate; }
	public String getReturnDate() { return returnDate; }
	public void setReturnDate(String returnDate) { this.returnDate = returnDate; }
	public String getCheckResult() { return checkResult; }
	public void setCheckResult(String checkResult) { this.checkResult = checkResult; }
	public String getCheckMemo() { return checkMemo; }
	public void setCheckMemo(String checkMemo) { this.checkMemo = checkMemo; }
	public String getRegDate() { return regDate; }
	public void setRegDate(String regDate) { this.regDate = regDate; }
	public String getItemName() { return itemName; }
	public void setItemName(String itemName) { this.itemName = itemName; }
	public int getAgencyNo() { return agencyNo; }
	public void setAgencyNo(int agencyNo) { this.agencyNo = agencyNo; }
	public String getAgencyName() { return agencyName; }
	public void setAgencyName(String agencyName) { this.agencyName = agencyName; }
	public int getRentFee() { return rentFee; }
	public void setRentFee(int rentFee) { this.rentFee = rentFee; }
	public int getReviewCount() { return reviewCount; }
	public void setReviewCount(int reviewCount) { this.reviewCount = reviewCount; }
	public int getProductNo() { return productNo; }
	public void setProductNo(int productNo) { this.productNo = productNo; }
	
	// 10월 2일 추가
	public String getGetType() {return getType;}
	public void setGetType(String getType) {this.getType = getType;}
	public String getRecvName() {return recvName;}
	public void setRecvName(String recvName) {this.recvName = recvName;}
	public String getRecvPhone() {return recvPhone;}
	public void setRecvPhone(String recvPhone) {this.recvPhone = recvPhone;}
	public String getRecvAddr() {return recvAddr;}
	public void setRecvAddr(String recvAddr) {this.recvAddr = recvAddr;}
	
	public int getUserAge() {return userAge;}
	public void setUserAge(int userAge) {this.userAge = userAge;}
	public int getUserWeight() {return userWeight;}
	public void setUserWeight(int userWeight) {this.userWeight = userWeight;}
	
	/* 대여 연장 */
	public int getExtDays() {return extDays;}
	public void setExtDays(int extDays) {this.extDays = extDays;}
	public String getExtStatus() {return extStatus;}
	public void setExtStatus(String extStatus) {this.extStatus = extStatus;}
	public String getExtRejectReason() {return extRejectReason;}
	public void setExtRejectReason(String extRejectReason) {this.extRejectReason = extRejectReason;}

}
