package careshare.care;

/**
 * job_post — 구직 공고
 * 돌보미가 보호자를 구하는 공고. 대상·업무·지역·경험 태그는 프로필 값을 그대로 쓴다.
 * DB 설계서 v1.0 의 컬럼 정의를 그대로 옮긴 것이다. 컬럼이 바뀌면 여기도 같이 고친다.
 */
public class JobPostBean {

	private int postNo;		// 공고 번호
	private String memberId;		// 돌보미 아이디
	private String startDate;		// 가능 시작일
	private String endDate;		// 가능 종료일
	private String dayBit;		// 가능 요일 7자리 비트
	private String startTime;		// 가능 시작 시각
	private String endTime;		// 가능 종료 시각
	private String careType;		// 돌봄 형태 — ONEDAY / REGULAR / ETC
	private String careTypeEtc;		// 돌봄 형태 기타 입력
	private int pay;		// 시간당 희망 금액(원)
	private String payNego;		// 금액 협의 가능 여부 Y/N
	private String intro;		// 공고 소개
	private String status;		// OPEN / CLOSED / EXPIRED
	private String regDate;		// 등록 일시

	public int getPostNo() { return postNo; }
	public void setPostNo(int postNo) { this.postNo = postNo; }
	public String getMemberId() { return memberId; }
	public void setMemberId(String memberId) { this.memberId = memberId; }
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
	public String getCareType() { return careType; }
	public void setCareType(String careType) { this.careType = careType; }
	public String getCareTypeEtc() { return careTypeEtc; }
	public void setCareTypeEtc(String careTypeEtc) { this.careTypeEtc = careTypeEtc; }
	public int getPay() { return pay; }
	public void setPay(int pay) { this.pay = pay; }
	public String getPayNego() { return payNego; }
	public void setPayNego(String payNego) { this.payNego = payNego; }
	public String getIntro() { return intro; }
	public void setIntro(String intro) { this.intro = intro; }
	public String getStatus() { return status; }
	public void setStatus(String status) { this.status = status; }
	public String getRegDate() { return regDate; }
	public void setRegDate(String regDate) { this.regDate = regDate; }
}
