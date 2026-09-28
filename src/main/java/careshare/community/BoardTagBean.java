package careshare.community;

/**
 * board_tag — 게시글 태그
 * 게시글에 붙은 물품 태그와 상황 태그. 각각 최대 3개.
 * DB 설계서 v1.0 의 컬럼 정의를 그대로 옮긴 것이다. 컬럼이 바뀌면 여기도 같이 고친다.
 */
public class BoardTagBean {

	private int boardNo;		// 게시글 번호
	private String tagCode;		// 태그 코드

	public int getBoardNo() { return boardNo; }
	public void setBoardNo(int boardNo) { this.boardNo = boardNo; }
	public String getTagCode() { return tagCode; }
	public void setTagCode(String tagCode) { this.tagCode = tagCode; }
}
