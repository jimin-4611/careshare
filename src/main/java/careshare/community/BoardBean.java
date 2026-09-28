package careshare.community;

/**
 * board — 게시글
 * 네 개 게시판의 글을 담는다. 사용 후기는 대여 건과 연결된 인증 후기이다.
 * DB 설계서 v1.0 의 컬럼 정의를 그대로 옮긴 것이다. 컬럼이 바뀌면 여기도 같이 고친다.
 */
public class BoardBean {

	private int boardNo;		// 게시글 번호
	private String memberId;		// 작성자. 이용자만 작성할 수 있다
	private String category;		// REVIEW(사용 후기) / RECOMMEND(제품 추천) / INFO(돌봄 정보) / QNA(질문과 답변)
	private String title;		// 제목
	private String content;		// 내용
	private String gu;		// 작성 시점의 작성자 구. 우리 동네 필터에 쓴다
	private int rentalNo;		// 인증 후기일 때 연결된 대여 건 (CMU-13)
	private int satisfaction;		// 인증 후기의 만족도 1~5
	private String status;		// NORMAL / OPEN / SOLVED / PINNED / HIDDEN
	private int hit;		// 조회수
	private int pickAnswerNo;		// 채택된 답변 번호 (CMU-08)
	private String regDate;		// 작성 일시

	public int getBoardNo() { return boardNo; }
	public void setBoardNo(int boardNo) { this.boardNo = boardNo; }
	public String getMemberId() { return memberId; }
	public void setMemberId(String memberId) { this.memberId = memberId; }
	public String getCategory() { return category; }
	public void setCategory(String category) { this.category = category; }
	public String getTitle() { return title; }
	public void setTitle(String title) { this.title = title; }
	public String getContent() { return content; }
	public void setContent(String content) { this.content = content; }
	public String getGu() { return gu; }
	public void setGu(String gu) { this.gu = gu; }
	public int getRentalNo() { return rentalNo; }
	public void setRentalNo(int rentalNo) { this.rentalNo = rentalNo; }
	public int getSatisfaction() { return satisfaction; }
	public void setSatisfaction(int satisfaction) { this.satisfaction = satisfaction; }
	public String getStatus() { return status; }
	public void setStatus(String status) { this.status = status; }
	public int getHit() { return hit; }
	public void setHit(int hit) { this.hit = hit; }
	public int getPickAnswerNo() { return pickAnswerNo; }
	public void setPickAnswerNo(int pickAnswerNo) { this.pickAnswerNo = pickAnswerNo; }
	public String getRegDate() { return regDate; }
	public void setRegDate(String regDate) { this.regDate = regDate; }
}
