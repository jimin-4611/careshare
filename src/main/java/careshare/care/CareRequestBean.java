package careshare.care;

/**
 * care_request — 돌봄 요청서
 * 보호자가 작성하는 요청서. 매칭 결과와 돌보미 후기까지 이 테이블의 컬럼으로 담는다.
 * DB 설계서 v1.0 의 컬럼 정의를 그대로 옮긴 것이다. 컬럼이 바뀌면 여기도 같이 고친다.
 */
public class CareRequestBean {

	private int requestNo;		// 요청서 번호
	private String memberId;		// 보호자 아이디
	private String writerName;		// 후기를 쓴 보호자 이름. care_request 에는 없고 member 에서 조인해 온다
	private String writerStatus;		// 후기를 쓴 보호자의 이용 상태 (member.status). WITHDRAWN 이면 "탈퇴한 회원" 으로 보인다 (MEM-07)
	private String targetType;		// 돌봄 대상 — SENIOR / DISABLED / INFANT / ETC
	private String targetEtc;		// 돌봄 대상 기타 입력
	private String ageRange;		// 대상 연령대
	private String targetGender;		// 대상 성별 M/F
	private String mobility;		// 거동 상태 — ALONE / HELP / WHEEL / BED / ETC
	private String mobilityEtc;		// 거동 상태 기타 입력
	private String gu;		// 돌봄 지역 구
	private String dong;		// 돌봄 지역 동
	private String careType;		// 돌봄 형태 — ONEDAY / REGULAR / ETC
	private String careTypeEtc;		// 돌봄 형태 기타 입력
	private String startDate;		// 돌봄 시작일
	private String endDate;		// 돌봄 종료일. 하루 형태이면 비워 둔다
	private String dayBit;		// 요일 7자리 비트
	private String startTime;		// 돌봄 시작 시각. 30분 단위
	private String endTime;		// 돌봄 종료 시각. 시작보다 이르면 익일
	private int pay;		// 시간당 희망 금액(원)
	private String payNego;		// 금액 협의 가능 여부 Y/N
	private String prefGender;		// 돌보미 선호 성별
	private String prefCert;		// 우대 자격
	private String etcCondition;		// 기타 조건
	private String situation;		// 상황 설명. 태그 자동 제안의 입력이 된다
	private String offerYn;		// 돌보미의 먼저 제안을 받을지 여부 (MAT-14)
	private String status;		// RECRUIT / MATCHED / DONE / CANCELED / EXPIRED
	private String caregiverId;		// 확정된 돌보미
	private String matchedDate;		// 매칭 확정 일시
	private String doneDate;		// 돌봄 완료 확인 일시
	private String cancelReason;		// 취소 사유 (MAT-11)
	private int rating;		// 돌보미 평점 1~5 (MAT-13)
	private String review;		// 돌보미 후기 내용
	private String reviewDate;		// 후기 작성 일시
	private String regDate;		// 작성 일시

	public int getRequestNo() { return requestNo; }
	public void setRequestNo(int requestNo) { this.requestNo = requestNo; }
	public String getWriterName() { return writerName; }
	public void setWriterName(String writerName) { this.writerName = writerName; }
	public String getWriterStatus() { return writerStatus; }
	public void setWriterStatus(String writerStatus) { this.writerStatus = writerStatus; }
	public String getMemberId() { return memberId; }
	public void setMemberId(String memberId) { this.memberId = memberId; }
	public String getTargetType() { return targetType; }
	public void setTargetType(String targetType) { this.targetType = targetType; }
	public String getTargetEtc() { return targetEtc; }
	public void setTargetEtc(String targetEtc) { this.targetEtc = targetEtc; }
	public String getAgeRange() { return ageRange; }
	public void setAgeRange(String ageRange) { this.ageRange = ageRange; }
	public String getTargetGender() { return targetGender; }
	public void setTargetGender(String targetGender) { this.targetGender = targetGender; }
	public String getMobility() { return mobility; }
	public void setMobility(String mobility) { this.mobility = mobility; }
	public String getMobilityEtc() { return mobilityEtc; }
	public void setMobilityEtc(String mobilityEtc) { this.mobilityEtc = mobilityEtc; }
	public String getGu() { return gu; }
	public void setGu(String gu) { this.gu = gu; }
	public String getDong() { return dong; }
	public void setDong(String dong) { this.dong = dong; }
	public String getCareType() { return careType; }
	public void setCareType(String careType) { this.careType = careType; }
	public String getCareTypeEtc() { return careTypeEtc; }
	public void setCareTypeEtc(String careTypeEtc) { this.careTypeEtc = careTypeEtc; }
	public String getStartDate() { return startDate; }
	public void setStartDate(String startDate) { this.startDate = startDate; }
	public String getEndDate() { return endDate; }
	public void setEndDate(String endDate) { this.endDate = endDate; }
	public String getDayBit() { return dayBit; }
	public void setDayBit(String dayBit) { this.dayBit = dayBit; }
	public String getStartTime() { return startTime; }
	public void setStartTime(String startTime) { this.startTime = startTime; }
	public String getEndTime() { return endTime; }
	public void setEndTime(String endTime) { this.endTime = endTime; }
	public int getPay() { return pay; }
	public void setPay(int pay) { this.pay = pay; }
	public String getPayNego() { return payNego; }
	public void setPayNego(String payNego) { this.payNego = payNego; }
	public String getPrefGender() { return prefGender; }
	public void setPrefGender(String prefGender) { this.prefGender = prefGender; }
	public String getPrefCert() { return prefCert; }
	public void setPrefCert(String prefCert) { this.prefCert = prefCert; }
	public String getEtcCondition() { return etcCondition; }
	public void setEtcCondition(String etcCondition) { this.etcCondition = etcCondition; }
	public String getSituation() { return situation; }
	public void setSituation(String situation) { this.situation = situation; }
	public String getOfferYn() { return offerYn; }
	public void setOfferYn(String offerYn) { this.offerYn = offerYn; }
	public String getStatus() { return status; }
	public void setStatus(String status) { this.status = status; }
	public String getCaregiverId() { return caregiverId; }
	public void setCaregiverId(String caregiverId) { this.caregiverId = caregiverId; }
	public String getMatchedDate() { return matchedDate; }
	public void setMatchedDate(String matchedDate) { this.matchedDate = matchedDate; }
	public String getDoneDate() { return doneDate; }
	public void setDoneDate(String doneDate) { this.doneDate = doneDate; }
	public String getCancelReason() { return cancelReason; }
	public void setCancelReason(String cancelReason) { this.cancelReason = cancelReason; }
	public int getRating() { return rating; }
	public void setRating(int rating) { this.rating = rating; }
	public String getReview() { return review; }
	public void setReview(String review) { this.review = review; }
	public String getReviewDate() { return reviewDate; }
	public void setReviewDate(String reviewDate) { this.reviewDate = reviewDate; }
	public String getRegDate() { return regDate; }
	public void setRegDate(String regDate) { this.regDate = regDate; }
}
