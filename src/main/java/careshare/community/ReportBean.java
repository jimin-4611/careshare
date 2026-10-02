package careshare.community;

/**
 * report — 신고
 * 게시글 · 기관 · 매칭 상대를 신고한다 (CMU-15, ADM-05).
 * 대상이 세 표로 갈려서 외래키를 걸 수 없으므로 comment · helpful 과 같이
 * target_kind + target_no 로 가리킨다.
 * DB 설계서 v1.0 의 컬럼 정의를 그대로 옮긴 것이다. 컬럼이 바뀌면 여기도 같이 고친다.
 */
public class ReportBean {

	private int reportNo;		// 신고 번호
	private String targetKind;		// BOARD(게시글) / AGENCY(기관) / LINK(매칭 상대)
	private int targetNo;		// 대상 번호. target_kind 에 따라 board_no · agency_no · link_no 를 가리킨다
	private String memberId;		// 신고한 회원
	private String reason;		// 신고 사유
	private String processResult;		// WAIT(미처리) / HIDE(숨김) / WARN(경고) / PASS(문제없음)
	private String processDate;		// 관리자가 처리한 일시. 미처리면 비어 있다
	private String regDate;		// 신고 일시

	/* ── 아래는 report 테이블의 컬럼이 아니다.
	      관리자 화면(화면 24) 신고 목록에서 무엇을 신고한 것인지 보여 주려고
	      board · agency · care_link 에서 이름을 같이 읽어 담아 두는 자리다.
	      AdminMgr.listReport() · getReport() 로 읽을 때만 값이 들어간다. ── */
	private String targetName;		// 게시글 제목 · 기관 이름 · "○○○ 돌보미"

	public int getReportNo() { return reportNo; }
	public void setReportNo(int reportNo) { this.reportNo = reportNo; }
	public String getTargetKind() { return targetKind; }
	public void setTargetKind(String targetKind) { this.targetKind = targetKind; }
	public int getTargetNo() { return targetNo; }
	public void setTargetNo(int targetNo) { this.targetNo = targetNo; }
	public String getMemberId() { return memberId; }
	public void setMemberId(String memberId) { this.memberId = memberId; }
	public String getReason() { return reason; }
	public void setReason(String reason) { this.reason = reason; }
	public String getProcessResult() { return processResult; }
	public void setProcessResult(String processResult) { this.processResult = processResult; }
	public String getProcessDate() { return processDate; }
	public void setProcessDate(String processDate) { this.processDate = processDate; }
	public String getRegDate() { return regDate; }
	public void setRegDate(String regDate) { this.regDate = regDate; }
	public String getTargetName() { return targetName; }
	public void setTargetName(String targetName) { this.targetName = targetName; }
}
