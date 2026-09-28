package careshare.community;

/**
 * report — 신고
 * 부적절한 게시글 신고 (CMU-15).
 * DB 설계서 v1.0 의 컬럼 정의를 그대로 옮긴 것이다. 컬럼이 바뀌면 여기도 같이 고친다.
 */
public class ReportBean {

	private int reportNo;		// 신고 번호
	private int boardNo;		// 신고된 게시글
	private String memberId;		// 신고한 회원
	private String reason;		// 신고 사유
	private String processYn;		// 처리 여부 Y/N
	private String regDate;		// 신고 일시

	public int getReportNo() { return reportNo; }
	public void setReportNo(int reportNo) { this.reportNo = reportNo; }
	public int getBoardNo() { return boardNo; }
	public void setBoardNo(int boardNo) { this.boardNo = boardNo; }
	public String getMemberId() { return memberId; }
	public void setMemberId(String memberId) { this.memberId = memberId; }
	public String getReason() { return reason; }
	public void setReason(String reason) { this.reason = reason; }
	public String getProcessYn() { return processYn; }
	public void setProcessYn(String processYn) { this.processYn = processYn; }
	public String getRegDate() { return regDate; }
	public void setRegDate(String regDate) { this.regDate = regDate; }
}
