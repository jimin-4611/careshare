package careshare.community;

/**
 * comment — 댓글
 * 게시글과 답변 양쪽에 달린다.
 * DB 설계서 v1.0 의 컬럼 정의를 그대로 옮긴 것이다. 컬럼이 바뀌면 여기도 같이 고친다.
 */
public class CommentBean {

	private int commentNo;		// 댓글 번호
	private String targetKind;		// BOARD(게시글) / ANSWER(답변)
	private int targetNo;		// 대상 번호
	private String memberId;		// 작성자
	private String content;		// 댓글 내용
	private String regDate;		// 작성 일시

	public int getCommentNo() { return commentNo; }
	public void setCommentNo(int commentNo) { this.commentNo = commentNo; }
	public String getTargetKind() { return targetKind; }
	public void setTargetKind(String targetKind) { this.targetKind = targetKind; }
	public int getTargetNo() { return targetNo; }
	public void setTargetNo(int targetNo) { this.targetNo = targetNo; }
	public String getMemberId() { return memberId; }
	public void setMemberId(String memberId) { this.memberId = memberId; }
	public String getContent() { return content; }
	public void setContent(String content) { this.content = content; }
	public String getRegDate() { return regDate; }
	public void setRegDate(String regDate) { this.regDate = regDate; }
}
