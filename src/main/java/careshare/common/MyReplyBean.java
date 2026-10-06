package careshare.common;

/**
 * 마이페이지 "내 활동" 의 답변·댓글 한 줄 (MYP-05)   담당 : 케어 ① (팀장)
 *
 * 테이블 하나를 옮긴 Bean 이 아니다. answer 나 comment 한 줄에
 * 그 글이 달린 게시글의 제목·상태를 붙여 읽은 것이다.
 * AnswerBean · CommentBean 에 칸을 더하지 않고 따로 만든 까닭은,
 * 그 두 Bean 은 커뮤니티 화면들이 같이 쓰는 파일이라 고치면 합칠 때 부딪치기 때문이다.
 * MyPageMgr.listMyAnswer · listMyComment 가 채운다.
 */
public class MyReplyBean {

	private int no;		// 답변 번호 또는 댓글 번호
	private String content;		// 답변·댓글 내용
	private String pickYn;		// 채택 여부 Y/N. 답변일 때만 쓴다
	private String targetKind;		// 댓글이 달린 곳 BOARD(게시글) / ANSWER(답변). 댓글일 때만 쓴다
	private String regDate;		// 쓴 일시
	private int boardNo;		// 달린 게시글 번호. 답변에 단 댓글이면 그 답변의 게시글
	private String boardTitle;		// 그 게시글 제목
	private String boardStatus;		// 그 게시글 상태. HIDDEN · DELETED 면 화면에서 링크를 걸지 않는다

	public int getNo() { return no; }
	public void setNo(int no) { this.no = no; }
	public String getContent() { return content; }
	public void setContent(String content) { this.content = content; }
	public String getPickYn() { return pickYn; }
	public void setPickYn(String pickYn) { this.pickYn = pickYn; }
	public String getTargetKind() { return targetKind; }
	public void setTargetKind(String targetKind) { this.targetKind = targetKind; }
	public String getRegDate() { return regDate; }
	public void setRegDate(String regDate) { this.regDate = regDate; }
	public int getBoardNo() { return boardNo; }
	public void setBoardNo(int boardNo) { this.boardNo = boardNo; }
	public String getBoardTitle() { return boardTitle; }
	public void setBoardTitle(String boardTitle) { this.boardTitle = boardTitle; }
	public String getBoardStatus() { return boardStatus; }
	public void setBoardStatus(String boardStatus) { this.boardStatus = boardStatus; }
}
