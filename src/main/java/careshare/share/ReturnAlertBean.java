package careshare.share;

/**
 * return_alert — 반납 알림 신청
 * 대여 중인 제품이 반납되면 알림을 받겠다는 신청 (NTF-01).
 * DB 설계서 v1.0 의 컬럼 정의를 그대로 옮긴 것이다. 컬럼이 바뀌면 여기도 같이 고친다.
 */
public class ReturnAlertBean {

	private int alertNo;		// 신청 번호
	private int productNo;		// 대상 제품
	private String memberId;		// 신청한 이용자
	private String doneYn;		// 처리 완료 여부 Y/N. 중복 발송을 막는다
	private String regDate;		// 신청 일시

	public int getAlertNo() { return alertNo; }
	public void setAlertNo(int alertNo) { this.alertNo = alertNo; }
	public int getProductNo() { return productNo; }
	public void setProductNo(int productNo) { this.productNo = productNo; }
	public String getMemberId() { return memberId; }
	public void setMemberId(String memberId) { this.memberId = memberId; }
	public String getDoneYn() { return doneYn; }
	public void setDoneYn(String doneYn) { this.doneYn = doneYn; }
	public String getRegDate() { return regDate; }
	public void setRegDate(String regDate) { this.regDate = regDate; }
}
