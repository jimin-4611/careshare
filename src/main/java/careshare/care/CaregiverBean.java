package careshare.care;

/**
 * caregiver — 돌보미
 * 돌보미 상세 정보. 회원 아이디로 member 와 1:1 이다.
 * DB 설계서 v1.0 의 컬럼 정의를 그대로 옮긴 것이다. 컬럼이 바뀌면 여기도 같이 고친다.
 */
public class CaregiverBean {

	private String memberId;		// 회원 아이디
	private String gender;		// 성별 M/F
	private String ageRange;		// 연령대
	private int careerYear;		// 돌봄 경력 연수
	private String careerText;		// 주요 경력
	private String intro;		// 자기소개
	private String dayBit;		// 가능 요일. 월화수목금토일 순서의 7자리 비트 문자열
	private String startTime;		// 가능 시작 시각. 30분 단위
	private String endTime;		// 가능 종료 시각. 시작보다 이르면 익일로 본다
	private int pay;		// 시간당 희망 금액(원)
	private String payNego;		// 금액 협의 가능 여부 Y/N
	private String approveStatus;		// 승인 상태 — PENDING / APPROVED / REJECTED
	private String rejectReason;		// 반려 사유
	private String activeYn;		// 활동 여부 Y/N. 일시 중지 (CGV-05)
	private double avgRating;		// 평균 평점. 후기 등록 시 갱신
	private int reviewCount;		// 후기 수
	private int matchDoneCount;		// 매칭 완료 수
	private int responseRate;		// 문의 응답률(%). 대화방 첫 답장 시 갱신
	private int answerPickCount;		// 커뮤니티 답변 채택 수
	private String regDate;		// 등록 일시

	public String getMemberId() { return memberId; }
	public void setMemberId(String memberId) { this.memberId = memberId; }
	public String getGender() { return gender; }
	public void setGender(String gender) { this.gender = gender; }
	public String getAgeRange() { return ageRange; }
	public void setAgeRange(String ageRange) { this.ageRange = ageRange; }
	public int getCareerYear() { return careerYear; }
	public void setCareerYear(int careerYear) { this.careerYear = careerYear; }
	public String getCareerText() { return careerText; }
	public void setCareerText(String careerText) { this.careerText = careerText; }
	public String getIntro() { return intro; }
	public void setIntro(String intro) { this.intro = intro; }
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
	public String getApproveStatus() { return approveStatus; }
	public void setApproveStatus(String approveStatus) { this.approveStatus = approveStatus; }
	public String getRejectReason() { return rejectReason; }
	public void setRejectReason(String rejectReason) { this.rejectReason = rejectReason; }
	public String getActiveYn() { return activeYn; }
	public void setActiveYn(String activeYn) { this.activeYn = activeYn; }
	public double getAvgRating() { return avgRating; }
	public void setAvgRating(double avgRating) { this.avgRating = avgRating; }
	public int getReviewCount() { return reviewCount; }
	public void setReviewCount(int reviewCount) { this.reviewCount = reviewCount; }
	public int getMatchDoneCount() { return matchDoneCount; }
	public void setMatchDoneCount(int matchDoneCount) { this.matchDoneCount = matchDoneCount; }
	public int getResponseRate() { return responseRate; }
	public void setResponseRate(int responseRate) { this.responseRate = responseRate; }
	public int getAnswerPickCount() { return answerPickCount; }
	public void setAnswerPickCount(int answerPickCount) { this.answerPickCount = answerPickCount; }
	public String getRegDate() { return regDate; }
	public void setRegDate(String regDate) { this.regDate = regDate; }
}
