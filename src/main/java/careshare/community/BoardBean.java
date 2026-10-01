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
	private int agencyNo;		// 기관 질문일 때 연결된 기관 번호

	/* ── 아래는 board 테이블의 컬럼이 아니다.
	      커뮤니티 홈(화면 17)과 마이페이지(화면 22)의 글 목록에서 작성자·태그·숫자를
	      함께 보여 주려고 담아 두는 자리다. BoardMgr 의 목록 메서드로 읽을 때만 값이 들어간다. ── */
	private String writerName;		// 작성자 이름. 가운데를 가린 것 (예 : 김○○)
	private String tagNames;		// 붙은 태그 이름을 쉼표로 이은 것
	private int answerCount;		// 답변 수
	private int commentCount;		// 댓글 수
	private int helpfulCount;		// 도움됐어요 수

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
	public String getWriterName() { return writerName; }
	public void setWriterName(String writerName) { this.writerName = writerName; }
	public String getTagNames() { return tagNames; }
	public void setTagNames(String tagNames) { this.tagNames = tagNames; }
	public int getAnswerCount() { return answerCount; }
	public void setAnswerCount(int answerCount) { this.answerCount = answerCount; }
	public int getCommentCount() { return commentCount; }
	public void setCommentCount(int commentCount) { this.commentCount = commentCount; }
	public int getHelpfulCount() { return helpfulCount; }
	public void setHelpfulCount(int helpfulCount) { this.helpfulCount = helpfulCount; }
	public int getAgencyNo() { return agencyNo; }
	public void setAgencyNo(int agencyNo) { this.agencyNo = agencyNo; }
}
