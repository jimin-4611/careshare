package careshare.community;

/**
 * helpful — 도움됐어요
 * 게시글과 답변에 남기는 유용성 표시. 회원당 1회.
 * DB 설계서 v1.0 의 컬럼 정의를 그대로 옮긴 것이다. 컬럼이 바뀌면 여기도 같이 고친다.
 */
public class HelpfulBean {

	private String targetKind;		// BOARD / ANSWER
	private int targetNo;		// 대상 번호
	private String memberId;		// 누른 회원
	private String regDate;		// 등록 일시

	public String getTargetKind() { return targetKind; }
	public void setTargetKind(String targetKind) { this.targetKind = targetKind; }
	public int getTargetNo() { return targetNo; }
	public void setTargetNo(int targetNo) { this.targetNo = targetNo; }
	public String getMemberId() { return memberId; }
	public void setMemberId(String memberId) { this.memberId = memberId; }
	public String getRegDate() { return regDate; }
	public void setRegDate(String regDate) { this.regDate = regDate; }
}
